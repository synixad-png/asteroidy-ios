#if NP1160_NATIVE_CORE
import Foundation
import MetalKit
import OSLog

/// Bounded, opt-in phase sampling. Timestamp counters are attached at render
/// stage boundaries only on a supporting GPU. One outstanding sample every
/// two seconds; no synchronization/wait on the render thread.
final class NP1160RenderPassProfiler{
    static var enabled=false // set only by DEV on main
    private static let simulatorRequested=ProcessInfo.processInfo.environment["NP1160_TEST_GPU_PROFILE"]=="1"
    private static var current:Sample?
    private let lock=NSLock()
    private var busy=false,last=0.0
    private var counterBuffer:MTLCounterSampleBuffer?
    private var counterAttempted=false
    private let capacity=256

    final class Sample{
        let mission:Int32,device:MTLDevice,buffer:MTLCounterSampleBuffer?
        let baseline:(cpu:MTLTimestamp,gpu:MTLTimestamp)?
        private(set) var names=[String]()
        private(set) var cpu=[(String,Double)]()
        private var stamp=ProcessInfo.processInfo.systemUptime
        private(set) var truncated=false
        init(mission:Int32,device:MTLDevice,buffer:MTLCounterSampleBuffer?){
            self.mission=mission;self.device=device;self.buffer=buffer
            baseline=buffer != nil ? device.sampleTimestamps():nil
        }
        func mark(_ phase:String){
            let t=ProcessInfo.processInfo.systemUptime
            cpu.append((phase,(t-stamp)*1000));stamp=t
        }
        func attach(_ pass:MTLRenderPassDescriptor,_ name:String){
            guard let buffer else{return}
            let i=names.count*4
            guard i+3<buffer.sampleCount else{truncated=true;return}
            guard let attachment=pass.sampleBufferAttachments[0],attachment.sampleBuffer==nil else{return}
            attachment.sampleBuffer=buffer
            attachment.startOfVertexSampleIndex=i;attachment.endOfVertexSampleIndex=i+1
            attachment.startOfFragmentSampleIndex=i+2;attachment.endOfFragmentSampleIndex=i+3
            names.append(name)
        }
        func report()->String{
            let cpuString=cpu.map{String(format:"%@=%.3f",$0.0,$0.1)}.joined(separator:",")
            var head="NP1160_PHASE mission=\(mission) cpu_ms{\(cpuString)}"
            guard let buffer,let baseline,!names.isEmpty else{return head+" gpu_stage=unavailable"}
            let end=device.sampleTimestamps()
            guard end.gpu>baseline.gpu,end.cpu>baseline.cpu else{return head+" gpu_stage=invalid_calibration"}
            let multiplier=Double(end.cpu-baseline.cpu)/Double(end.gpu-baseline.gpu)/1e6
            do{
                guard let data=try buffer.resolveCounterRange(0..<(names.count*4)),data.count==names.count*4*MemoryLayout<MTLCounterResultTimestamp>.stride else{return head+" gpu_stage=invalid_resolve"}
                var stages=[String]()
                data.withUnsafeBytes{(raw:UnsafeRawBufferPointer) in
                    for (n,name) in names.enumerated(){
                        func time(_ i:Int)->UInt64{
                            raw.loadUnaligned(fromByteOffset:(n*4+i)*MemoryLayout<MTLCounterResultTimestamp>.stride,as:MTLCounterResultTimestamp.self).timestamp
                        }
                        let v0=time(0),v1=time(1),f0=time(2),f1=time(3)
                        func duration(_ a:UInt64,_ b:UInt64)->String{
                            guard a>0,b>=a,a != UInt64.max,b != UInt64.max else{return "NA"}
                            return String(format:"%.3f",Double(b-a)*multiplier)
                        }
                        stages.append(name+"="+duration(v0,v1)+"/"+duration(f0,f1))
                    }
                }
                head+=" gpu_vertex_fragment_ms{"+stages.joined(separator:",")+"}"+(truncated ? " truncated=1":"")
                return head
            }catch{return head+" gpu_stage=resolve_error"}
        }
    }

    func begin(device:MTLDevice,mission:Int32,at time:Double)->Sample?{
        guard Thread.isMainThread,Self.enabled || Self.simulatorRequested,time-last>=2 else{return nil}
        lock.lock();guard !busy else{lock.unlock();return nil};busy=true;lock.unlock();last=time
        if !counterAttempted{
            counterAttempted=true
            if device.supportsCounterSampling(.atStageBoundary),
               let set=device.counterSets?.first(where:{$0.name==MTLCommonCounterSet.timestamp.rawValue}){
                let descriptor=MTLCounterSampleBufferDescriptor()
                descriptor.counterSet=set;descriptor.storageMode = .shared;descriptor.sampleCount=capacity
                do{counterBuffer=try device.makeCounterSampleBuffer(descriptor:descriptor)}
                catch{Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("GPU timestamp counters unavailable: \(String(describing:error),privacy:.public)")}
            }
        }
        let sample=Sample(mission:mission,device:device,buffer:counterBuffer)
        Self.current=sample;return sample
    }
    static func attach(_ pass:MTLRenderPassDescriptor,_ label:String){current?.attach(pass,label)}
    func clearScope(){Self.current=nil}
    func abort(){clearScope();unlock()}
    private func unlock(){lock.lock();busy=false;lock.unlock()}
    func committed(_ sample:Sample,command:MTLCommandBuffer){
        clearScope()
        command.addCompletedHandler{[self] completed in
            if completed.status == .completed{
                let line=sample.report()
                NP1160CombatPerformanceMeter.remember(line)
                Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("\(line,privacy:.public)")
            }
            unlock()
        }
    }
}
#endif
