#if NP1160_NATIVE_CORE
import Foundation
import OSLog

/// Completion-thread accumulator, no main-thread dispatch per submitted frame.
final class NP1160CombatPerformanceMeter {
    private let lock=NSLock()
    private var start=ProcessInfo.processInfo.systemUptime
    private var frames=0,skips=0,validGPU=0,bytes=0,buffers=0
    private var cpuSum=0.0,waitSum=0.0,gpuSum=0.0,gpuMax=0.0
    func skipped(){lock.lock();skips+=1;lock.unlock()}
    func record(mission:Int32,cpu:Double,drawableWait:Double,gpu:Double,uploaded:Int,allocations:Int){
        lock.lock()
        frames+=1;cpuSum+=cpu;waitSum+=drawableWait;bytes+=uploaded;buffers+=allocations
        if gpu.isFinite && gpu>0{validGPU+=1;gpuSum+=gpu;gpuMax=max(gpuMax,gpu)}
        let now=ProcessInfo.processInfo.systemUptime,elapsed=now-start
        guard elapsed>=2 else{lock.unlock();return}
        let report=String(format:"NP1160_PERF mission=%d frames=%d skipped=%d elapsed=%.3f encode_ms=%.3f drawable_ms=%.3f gpu_samples=%d gpu_ms=%.3f gpu_max_ms=%.3f upload_bytes=%d allocations=%d",
            mission,frames,skips,elapsed,cpuSum*1000/Double(frames),waitSum*1000/Double(frames),validGPU,
            validGPU>0 ? gpuSum*1000/Double(validGPU):-1,gpuMax*1000,bytes,buffers)
        start=now;frames=0;skips=0;validGPU=0;bytes=0;buffers=0;cpuSum=0;waitSum=0;gpuSum=0;gpuMax=0
        lock.unlock()
        Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("\(report,privacy:.public)")
    }
}
#endif
