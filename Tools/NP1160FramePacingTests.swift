import Foundation
@main struct NP1160FramePacingTests{
    static func main(){
        var c=NP1160RenderClock()
        precondition(c.shouldUseTimer(at:1,renderActive:true))
        c.recordRender(1)
        precondition(!c.shouldUseTimer(at:1.016,renderActive:true))
        precondition(!c.shouldUseTimer(at:1.099,renderActive:true))
        precondition(c.shouldUseTimer(at:1.101,renderActive:true))
        precondition(c.shouldUseTimer(at:1.016,renderActive:false))
        c.reset();precondition(c.shouldUseTimer(at:2,renderActive:true))
        for hz in [20,30,60,90,120,144]{
            var meter=NP1160PresentationMeter(),sample:String?
            for i in 0...hz{if let reading=meter.record(10+Double(i)/Double(hz)){sample=reading}}
            precondition(sample?.hasPrefix("\(hz) FPS") == true,"\(hz): \(sample ?? "nil")")
        }
        var meter=NP1160PresentationMeter()
        _=meter.record(10);_ = meter.record(10.0166667)
        precondition(meter.isStale(at:11))
        precondition(meter.record(11)?.contains("MAX 983.3") == true)
        meter.reset();precondition(!meter.isStale(at:11))
        print("NP1160 frame clock and actual presentation intervals PASS 20/30/60/90/120/144 Hz and stalls")
    }
}
