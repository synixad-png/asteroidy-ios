import Foundation
/// Original v909 conservative per-chunk planes; use exact source chunk bounds.
/// Float camera is the GPU camera; a small fail-open tolerance accounts for
/// conversion from the native double route, never dropping a crossing chunk.
enum NP1160TransitionCulling {
    static func dot(_ a:SIMD3<Double>,_ b:SIMD3<Double>)->Double{a.x*b.x+a.y*b.y+a.z*b.z}
    static func plane(center:SIMD3<Double>,extent:SIMD3<Double>,normal:SIMD3<Double>,eye:SIMD3<Double>,pad:Double,bias:Double)->Bool{
        return dot(normal,center-eye)+abs(normal.x)*(extent.x+pad)+abs(normal.y)*(extent.y+pad)+abs(normal.z)*(extent.z+pad)+bias >= -0.001
    }
    static func morphTrailBound(wide:Double,age:Double)->Double{
        let radius=4.8+3.5*abs(wide)+0.88+2.14
        let offset=2*sin(0.38*0.5)*radius+4.52*0.38+0.195+0.28
        let speed=0.462*(radius+4.52)+0.14*1.6+0.055*2.1+0.28*0.94
        return offset+8.25*max(0,age)*speed+2
    }
    static func visible(bounds:[Double],style:Int32,wide:Double,eye:SIMD3<Double>,right:SIMD3<Double>,up:SIMD3<Double>,forward:SIMD3<Double>,lens:SIMD2<Double>,trail:Bool=false,age:Double=0)->Bool{
        guard bounds.count==6 else{return true}
        let center=SIMD3(bounds[0],bounds[1],bounds[2]),extent=SIMD3(bounds[3],bounds[4],bounds[5])
        let pad:Double=style==4 ? (trail ? 62:5):style==1 ? 1.5:style==5 ? 3:0.6
        let far:Double=trail ? 78:style==5 ? 360:750
        func p(_ n:SIMD3<Double>,_ bias:Double=0,_ d:Double?=nil)->Bool{plane(center:center,extent:extent,normal:n,eye:eye,pad:d ?? pad,bias:bias)}
        return p(forward,-0.09) && p(-forward,far) && p(forward*1.08+right*lens.x) && p(forward*1.08-right*lens.x) && p(forward*1.08+up*lens.y) && p(forward*1.08-up*lens.y) && (!trail || style != 4 || p(-forward,78+morphTrailBound(wide:wide,age:age),0))
    }
}
