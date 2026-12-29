import Foundation
/// Source DrawStartupSpaceCore970 uniforms. Keep doubles until GPU upload.
struct NP1160StartupSkyState {
    private var start:Double?,previous:Double?
    private(set) var exposureValid=false
    private(set) var sourceTime:Double=0
    struct Frame {
        var vp:[SIMD4<Float>]
        var eye,forward,right,up,sun,lens,coarseA,coarseB,viewport,exposure,motion:SIMD4<Float>
        var starEye:SIMD4<Float>,cloudPhase:Float
    }
    static func wrap(_ x:Double,_ n:Double)->Double{
        (x.truncatingRemainder(dividingBy:n)+n).truncatingRemainder(dividingBy:n)
    }
    static func clamp(_ x:Double,_ lo:Double,_ hi:Double)->Double{max(lo,min(hi,x))}
    static func dot(_ a:SIMD3<Double>,_ b:SIMD3<Double>)->Double{a.x*b.x+a.y*b.y+a.z*b.z}
    mutating func sample(sky:[Double],elapsed:Double,fov:Double,width:Int,height:Int)->Frame{
        precondition(sky.count==18 && width>0 && height>0)
        if start==nil{start=elapsed;previous=elapsed}
        let dt=Self.clamp(elapsed-(previous ?? elapsed),0,0.15);previous=elapsed
        let time=elapsed-(start ?? elapsed);sourceTime=time
        return build(sky:sky,time:time,dt:dt,actual:265,autoExposure:1,fov:fov,width:width,height:height)
    }
    mutating func build(sky:[Double],time:Double,dt:Double,actual:Double,autoExposure:Double,fov:Double,width:Int,height:Int)->Frame{
        precondition(sky.count==18 && width>0 && height>0)
        func v(_ i:Int)->SIMD3<Double>{SIMD3(sky[i],sky[i+1],sky[i+2])}
        func p(_ x:SIMD3<Double>,_ w:Float=0)->SIMD4<Float>{SIMD4(Float(x.x),Float(x.y),Float(x.z),w)}
        let e=v(0),f=v(3),r=v(6),u=v(9),course=v(12),sun=v(15)
        let aspect=Double(width)/Double(height),lens=tan(fov*Double.pi/360)
        let w=SIMD3(Self.wrap(e.x,512),Self.wrap(e.y,512),Self.wrap(e.z,512)),tile=e-w
        let star=SIMD3(Self.wrap(e.x,64),Self.wrap(e.y,64),Self.wrap(e.z,64))
        func coarse(_ scale:Double)->SIMD3<Double>{SIMD3(Self.wrap(tile.x*scale,512),Self.wrap(tile.y*scale,512),Self.wrap(tile.z*scale,512))}
        let near=0.035,far=350.0,A=(far+near)/(far-near),B=2*far*near/(far-near)
        let vp=(0..<3).map{i in SIMD4<Float>(Float(r[i]/(lens*aspect)),Float(u[i]/lens),Float(f[i]*A),Float(f[i]))}+[SIMD4<Float>(0,0,Float(-B),0)]
        let motionDepth=max(0.12,Self.dot(course,f)),sd=Self.dot(sun,f)
        let motion=SIMD4<Float>(Float(Self.clamp(0.5+Self.dot(course,r)/(2*motionDepth*lens*aspect),-3,4)),
            Float(Self.clamp(0.5+Self.dot(course,u)/(2*motionDepth*lens),-3,4)),
            Float(0.5+Self.dot(sun,r)/max(0.0001,sd)/(2*lens*aspect)),Float(0.5+Self.dot(sun,u)/max(0.0001,sd)/(2*lens)))
        let phase=Self.wrap(tile.x*0.0012+tile.y*0.0008+tile.z*0.0010,1)
        let cloud=Self.wrap(tile.x*0.0011+tile.y*0.0007+tile.z*0.0009,1)
        let result=Frame(vp:vp,eye:p(w),forward:p(f),right:p(r),up:p(u),sun:p(sun),lens:SIMD4(Float(aspect),Float(lens),Float(time),Float(phase)),
          coarseA:p(coarse(0.55)),coarseB:p(coarse(0.24)),viewport:SIMD4(Float(width),Float(height),Float(tan(52*Double.pi/360)/lens),sd>0 ? 1:0),
          exposure:SIMD4(Float(1-exp(-2*dt)),exposureValid ? 0:1,Float(autoExposure),Float(Self.clamp((actual-100)/250.0,0,0.85))),motion:motion,starEye:p(star),cloudPhase:Float(cloud))
        exposureValid=true;return result
    }
}
