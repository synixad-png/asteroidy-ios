import Foundation
@main struct NP1160SummaryTouchTests{
    static func main(){
        var s=NP1160SummaryTouch()
        s.request(active:false,blocked:false);precondition(!s.wantsFire(active:true,blocked:false))
        s.request(active:true,blocked:true);precondition(!s.wantsFire(active:true,blocked:false))
        s.request(active:true,blocked:false)
        s.consume(ticks:0);precondition(s.wantsFire(active:true,blocked:false))
        s.consume(ticks:1);precondition(!s.wantsFire(active:true,blocked:false))
        s.request(active:true,blocked:false);precondition(!s.wantsFire(active:false,blocked:false))
        precondition(!s.wantsFire(active:true,blocked:false))
        s.request(active:true,blocked:false);precondition(!s.wantsFire(active:true,blocked:true))
        s.request(active:true,blocked:false);s.cancel();precondition(!s.pending)
        precondition(Set((0..<4).map{NP1160SummaryTouch.title(language:Int32($0))}).count==4)
        print("NP1160_SUMMARY_TOUCH one-shot retained across zero-tick frame, no leak, all four languages PASS")
    }
}
