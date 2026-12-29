#if NP1160_NATIVE_CORE
import Foundation

/// Counts actual CAMetalDrawable presentation timestamps, not the simulation
/// clock, draw submissions, command completion, or an assumed 60 Hz.
struct NP1160PresentationMeter {
    private var start:Double=0,last:Double=0,intervals=0
    mutating func reset(){start=0;last=0;intervals=0}
    mutating func record(_ time:Double)->String?{
        guard time.isFinite,time>0 else{return nil}
        if start==0 || time-last>2{reset();start=time;last=time;return nil}
        guard time>last else{return nil}
        last=time;intervals+=1
        let elapsed=time-start
        guard elapsed>=0.5 else{return nil}
        let result=String(format:"%.0f FPS  |  %.1f ms",Double(intervals)/elapsed,1000*elapsed/Double(intervals))
        start=time;intervals=0
        return result
    }
}
#endif
