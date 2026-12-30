#if NP1160_NATIVE_CORE
import Foundation

/// A single owner advances simulation. Active Metal draws drive the clock;
/// a timer maintains menu/loading/input if the renderer ceases drawing.
struct NP1160RenderClock {
    private var lastRender:Double?
    mutating func reset(){lastRender=nil}
    mutating func recordRender(_ now:Double){lastRender=now}
    func shouldUseTimer(at now:Double,renderActive:Bool)->Bool{
        guard renderActive,let lastRender else{return true}
        return now-lastRender>=0.1
    }
}

/// Actual drawable presentation intervals, including long frames.
/// Display average and longest interval rather than hiding frame pacing.
struct NP1160PresentationMeter {
    private var start:Double=0,last:Double=0,intervals=0,worst:Double=0
    mutating func reset(){start=0;last=0;intervals=0;worst=0}
    func isStale(at now:Double)->Bool{last>0 && now-last>=0.5}
    mutating func record(_ time:Double)->String?{
        guard time.isFinite,time>0 else{return nil}
        if start==0{start=time;last=time;return nil}
        guard time>last else{return nil}
        worst=max(worst,time-last);last=time;intervals+=1
        let elapsed=time-start
        guard elapsed>=0.5 else{return nil}
        let result=String(format:"%.0f FPS | %.1f ms | MAX %.1f",Double(intervals)/elapsed,1000*elapsed/Double(intervals),1000*worst)
        start=time;intervals=0;worst=0
        return result
    }
}
#endif
