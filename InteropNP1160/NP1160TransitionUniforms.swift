import Foundation
/// Exact v909 MSL layout: 28 float4s, including all route lights and laser heads.
/// Retina viewport affects projection only; source route/physics remain unchanged.
struct NP1160TransitionUniforms {
    var eye,right,up,forward,lensViewport,settings0,settings1,settings2,hallOrigin,hallAxis,hallRight,hallUp,route,routeShape,mirrorInfo,mirrorExtra:SIMD4<Float>
    var fly0,fly1,fly2,color0,color1,color2,head0,head1,head2,head3,boreasPos,boreasRGB:SIMD4<Float>
    static func lens(fov:Double,width:Int,height:Int)->SIMD2<Double>{
        let aspect=Double(width)/Double(height)
        let y=1/tan(fov*Double.pi/360)*min(1,aspect/(1280.0/720.0))
        return SIMD2(y/aspect,y)
    }
    init(frame:NP1160TransitionFrame,hall:[Float],mirror:[Int32],width:Int,height:Int,lens:SIMD2<Double>){
        precondition(hall.count==12 && mirror.count==5 && width>0 && height>0)
        let a=frame.rows
        func v(_ i:Int,_ w:Float=0)->SIMD4<Float>{SIMD4(a[i],a[i+1],a[i+2],w)}
        func h(_ i:Int)->SIMD4<Float>{SIMD4(hall[i],hall[i+1],hall[i+2],0)}
        eye=v(16);right=v(19);up=v(22);forward=v(25)
        lensViewport=SIMD4(Float(lens.x),Float(lens.y),Float(width),Float(height))
        settings0=SIMD4(a[2],Float(frame.style),0.85,0)
        settings1=SIMD4(a[2],0,-1,0);settings2=SIMD4(1,1,0.75,1)
        hallOrigin=h(0);hallAxis=h(3);hallRight=h(6);hallUp=h(9)
        route=SIMD4(a[120],a[121],0,mirror[0]>0 && mirror[1]>0 ? 1:0)
        routeShape=v(122,a[125])
        mirrorInfo=SIMD4(Float(max(1,mirror[0])),Float(max(1,mirror[1])),Float(mirror[2]),Float(mirror[3]))
        mirrorExtra=SIMD4(Float(mirror[4]),0,0,0)
        fly0=v(64,a[67]);fly1=v(68,a[71]);fly2=v(72,a[75])
        color0=v(76,a[79]);color1=v(80,a[83]);color2=v(84,a[87])
        boreasPos=v(88,a[91]);boreasRGB=v(92,a[95])
        head0=v(96,a[99]);head1=v(100,a[103]);head2=v(104,a[107]);head3=v(108,a[111])
    }
    mutating func setHistory(clock:Double,pass:Int){
        if pass==0{settings1=SIMD4(Float(clock),0,-1,0)}
        else{let past=max(0,clock-Double(pass)*0.14);settings1=SIMD4(Float(past),8.25,Float(0.14*exp(-Double(pass)*0.25)),0)}
    }
    mutating func setLayout(width:Int){route.z=width==13 ? 1:0}
}
