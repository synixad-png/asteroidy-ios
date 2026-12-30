#if NP1160_NATIVE_CORE
import Foundation
import OSLog

/// Completion-thread accumulator, no main-thread dispatch per submitted frame.
final class NP1160CombatPerformanceMeter {
    // Bounded game-only diagnostic history survives a route transition into DEV.
    private static let historyLock=NSLock()
    private static var history=[String]()
    static func remember(_ row:String){
        historyLock.lock();defer{historyLock.unlock()}
        if history.count>=160{history.removeFirst(history.count-159)}
        history.append(row)
    }
    static func report()->String{
        historyLock.lock();defer{historyLock.unlock()}
        return history.joined(separator:"\n")
    }
    private let lock=NSLock()
    private var start=ProcessInfo.processInfo.systemUptime
    private var frames=0,skips=0,validGPU=0,bytes=0,buffers=0
    private var pickBefore=0,pickAfter=0,mirrorBefore=0,mirrorAfter=0
    private var cpuSum=0.0,waitSum=0.0,gpuSum=0.0,gpuMax=0.0
    func skipped(){lock.lock();skips+=1;lock.unlock()}
    func record(mission:Int32,cpu:Double,drawableWait:Double,gpu:Double,uploaded:Int,allocations:Int,pickupBefore:Int,pickupAfter:Int,mirrorBefore:Int,mirrorAfter:Int,width:Int,height:Int){
        lock.lock()
        frames+=1;cpuSum+=cpu;waitSum+=drawableWait;bytes+=uploaded;buffers+=allocations
        pickBefore+=pickupBefore;pickAfter+=pickupAfter;self.mirrorBefore+=mirrorBefore;self.mirrorAfter+=mirrorAfter
        if gpu.isFinite && gpu>0{validGPU+=1;gpuSum+=gpu;gpuMax=max(gpuMax,gpu)}
        let now=ProcessInfo.processInfo.systemUptime,elapsed=now-start
        guard elapsed>=2 else{lock.unlock();return}
        let report=String(format:"NP1160_PERF mission=%d frames=%d skipped=%d elapsed=%.3f encode_ms=%.3f drawable_ms=%.3f gpu_samples=%d gpu_ms=%.3f gpu_max_ms=%.3f upload_bytes=%d allocations=%d pickup_before=%d pickup_after=%d mirror_pickup_before=%d mirror_pickup_after=%d render=%dx%d",
            mission,frames,skips,elapsed,cpuSum*1000/Double(frames),waitSum*1000/Double(frames),validGPU,
            validGPU>0 ? gpuSum*1000/Double(validGPU):-1,gpuMax*1000,bytes,buffers,pickBefore,pickAfter,self.mirrorBefore,self.mirrorAfter,width,height)
        start=now;frames=0;skips=0;validGPU=0;bytes=0;buffers=0;cpuSum=0;waitSum=0;gpuSum=0;gpuMax=0;pickBefore=0;pickAfter=0;self.mirrorBefore=0;self.mirrorAfter=0
        lock.unlock()
        Self.remember(report)
        Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("\(report,privacy:.public)")
    }
}
#endif

