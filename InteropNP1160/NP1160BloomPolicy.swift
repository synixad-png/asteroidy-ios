import Foundation

/// Native plan for PC AllocatePostTargets103 / EndHubPost103.
/// Low and Medium share the source two-pass path; High uses two extra wider passes.
struct NP1160BloomPolicy {
    let width:Int,height:Int,wide:Bool
    init(width:Int,height:Int,quality:Int32){
        wide=quality==2
        let divisor=wide ? 2:4
        self.width=max(1,width/divisor);self.height=max(1,height/divisor)
    }
    var horizontal:SIMD2<Float>{SIMD2(1/Float(width),0)}
    var vertical:SIMD2<Float>{SIMD2(0,1/Float(height))}
    var wideHorizontal:SIMD2<Float>{SIMD2(2.25/Float(width),0)}
    var wideVertical:SIMD2<Float>{SIMD2(0,2.25/Float(height))}
    var postDraws:Int{wide ? 6:4}
}
