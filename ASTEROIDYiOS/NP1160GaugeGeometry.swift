#if NP1160_NATIVE_CORE
import Foundation

enum NP1160GaugeGeometry{
    struct Sample{
        let x,flow,topNoise,bottomNoise,cap:Float
        func edges(y:Float,radius:Float,jitter:Float)->(Float,Float){
            let half=radius*cap
            return (y+4.5+flow-half+topNoise*jitter*cap,y+4.5+flow+half+bottomNoise*jitter*cap)
        }
    }
    static func energyWave(_ x:Float,_ time:Double,_ seed:Float)->Float{
        let a=Double(x)*17.3-time*2.9+Double(seed),b=Double(x)*41.7+time*4.3+Double(seed)*1.73,d=Double(x)*82.9-time*5.8+Double(seed)*0.57
        return Float(0.53*sin(a)+0.30*sin(b)+0.17*sin(d))
    }
    static func samples(length:Float,width:Float,left:Float,time:Double,style:Int,steps:Int)->[Sample]{
        var result=[Sample]();result.reserveCapacity(steps+1)
        for i in 0...steps{
            let local=length*Float(i)/Float(steps),coord=local/(width-2),px=left+local
            let flow=Float(0.42*sin(Double(coord)*8.1-time*2.1+Double(style)*0.73))
            let topNoise=energyWave(coord,time,Float(style)*0.91+1.2),bottomNoise=energyWave(coord,time,Float(style)*0.67+3.8)
            let cap=min(1,max(0.16,min((local+3)/6,(length-local+2)/7)))
            result.append(Sample(x:px,flow:flow,topNoise:topNoise,bottomNoise:bottomNoise,cap:cap))
        }
        return result
    }
}
#endif
