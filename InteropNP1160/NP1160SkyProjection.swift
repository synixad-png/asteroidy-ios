import Foundation
/// Original four distant object trajectories and slot sizing. Independent of
/// gameplay camera timing, viewport fit is applied only after source culling.
enum NP1160SkyProjection{
    struct Stamp{let rect:SIMD4<Float>;let sourceScreen:SIMD2<Float>;let depth,scale:Float}
    private struct Profile{let base:SIMD3<Float>;let ax,ay,speed,phase,halfHeight,maxScale:Float}
    private static let profiles=[
        Profile(base:SIMD3(0.94,0.02,-0.34),ax:0.006,ay:0.005,speed:0.10,phase:0.2,halfHeight:96,maxScale:2.05),
        Profile(base:SIMD3(0.18,-0.62,-0.76),ax:0.007,ay:0.006,speed:0.08,phase:1.6,halfHeight:116,maxScale:2.25),
        Profile(base:SIMD3(-0.78,0.42,-0.46),ax:0.006,ay:0.006,speed:0.06,phase:3.1,halfHeight:108,maxScale:2.18),
        Profile(base:SIMD3(-0.46,-0.70,-0.55),ax:0.005,ay:0.006,speed:0.05,phase:2.4,halfHeight:258,maxScale:3.10)]
    private static func dot(_ a:SIMD3<Float>,_ b:SIMD3<Float>)->Float{a.x*b.x+a.y*b.y+a.z*b.z}
    private static func unit(_ p:SIMD3<Float>)->SIMD3<Float>{let length=Float(sqrt(Double(dot(p,p))));return p*(1/max(0.00001,length))}
    static func direction(_ style:Int,time:Float)->SIMD3<Float>{
        let p=profiles[style],t=time*p.speed+p.phase
        return unit(SIMD3(p.base.x+Float(sin(Double(t)))*p.ax,
            p.base.y+Float(cos(Double(t*0.83+p.phase*0.6)))*p.ay,
            p.base.z+Float(sin(Double(t*0.57+p.phase*0.3)))*p.ax*0.4))
    }
    static func rotation(_ style:Int,time:Float)->Float{(Float(style)*73+time*(style==0 ? 2.7:style==1 ? -3.4:2.1)).truncatingRemainder(dividingBy:360)}
    static func stamp(_ style:Int,time:Float,right:SIMD3<Float>,up:SIMD3<Float>,back:SIMD3<Float>,focal:SIMD2<Float>,cube:Bool=false)->Stamp?{
        let d=unit(direction(style,time:time))*900,p=profiles[style]
        let x=dot(right,d),y=dot(up,d),z = -dot(back,d);guard z>0.4 else{return nil}
        let scale0:Float=cube ? 0.5:1
        let sx=640+x*720/max(0.01,z)*scale0,sy=360-y*720/max(0.01,z)*scale0
        guard sx>=(-260),sx<=1540,sy >= (style==3 ? -180:-170),sy <= (style==3 ? 920:900) else{return nil}
        let scale=min(p.maxScale,900/z)*scale0,r=p.halfHeight*scale*(style==3 ? 1:0.8*1.12)
        // The source cube is a crop of a 16:9 viewport. Both scale and result
        // radius contain the original .5; final pixel mapping is square.
        let correction:Float=cube ? 2:1
        let cx=x*focal.x/z,cy=y*focal.y/z
        let dx=r*focal.x/(720)*correction,dy=r*focal.y/(720)*correction
        return Stamp(rect:SIMD4(cx,cy,dx,abs(dy)),sourceScreen:SIMD2(sx,sy),depth:z,scale:scale)
    }
}
