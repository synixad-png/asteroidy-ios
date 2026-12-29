import Foundation
import NP1160Core

/// Source H55Renderer CapturePlanetShellPose772 / RenderPlanetMotionBlur771.
/// History belongs only to one loaded combat MORPH model, never to the
/// display framebuffer, camera, physics, or portal preview.
final class NP1160MorphTrailHistory {
    struct Sample {
        var world=[Float](repeating:0,count:80)
        var gameTime:Float=0,wall:Double=0
    }
    private var samples=(0..<24).map{_ in Sample()}
    private var count=0,head=0
    private var mission:Int32?
    private var lastTime:Float?,lastSample:Float?,renderTime:Float=0
    private var current=[Float](repeating:0,count:80),trail=[Float](repeating:0,count:16)
    private(set) var drawnSamples=0,drawnShells=0
    private(set) var alphaSum:Float=0,lastAge:Float=0
    var historyCount:Int{count}
    private func clear(){count=0;head=0;lastSample=nil}
    func reset(){clear();lastTime=nil;renderTime=0;mission=nil}
    func capture(time:Float,wall:Double,percent:Int,animated:Bool,mission:Int32=17,pose:(Int)->NPPlanetNodePose){
        if self.mission != mission{reset();self.mission=mission}
        renderTime=time
        if percent==0{clear();lastTime=time;return}
        if let lastTime{
            let d=time-lastTime
            if d < -0.0001 || d > 0.8{clear()}
        }
        lastTime=time
        // Actual current source node matrices, no historical re-simulation.
        for shell in 0..<5{
            let r=pose(shell*2),o=shell*16
            current[o]=r.m0;current[o+1]=r.m1;current[o+2]=r.m2;current[o+3]=r.m3
            current[o+4]=r.m4;current[o+5]=r.m5;current[o+6]=r.m6;current[o+7]=r.m7
            current[o+8]=r.m8;current[o+9]=r.m9;current[o+10]=r.m10;current[o+11]=r.m11
            current[o+12]=r.m12;current[o+13]=r.m13;current[o+14]=r.m14;current[o+15]=r.m15
        }
        guard animated else{return}
        if let lastSample,time-lastSample<0.080{return}
        for i in 0..<80{samples[head].world[i]=current[i]}
        samples[head].gameTime=time;samples[head].wall=wall
        head=(head+1)%24;count=min(24,count+1);lastSample=time
    }
    func encode(wall:Double,percent:Int,body:(Int,[Float],Float)->Int){
        drawnSamples=0;drawnShells=0;alphaSum=0;lastAge=0
        guard count>1,percent>0 else{return}
        let strength=sqrtf(Float(min(100,percent))*0.01)
        let lifetime:Float=0.35+2.25*strength,fadeTime:Float=0.16+1.15*strength,extrapolate:Float=1+7.25*strength
        let limit=percent<=40 ? 4:percent<=75 ? 6:8
        for k in 0..<count{
            if drawnSamples>=limit{break}
            let sample=samples[(head-1-k+24)%24]
            let age=max(renderTime-sample.gameTime,Float(wall-sample.wall))
            if age<0.075 || age>lifetime{continue}
            // Original C# Math.Exp uses double precision before the float cast.
            let alpha=strength*0.21*Float(exp(Double(-age/fadeTime)))
            if alpha<0.004{continue}
            var moved=false
            for shell in 0..<5{
                var motion:Float=0
                let o=shell*16
                for m in 0..<16{
                    let delta=sample.world[o+m]-current[o+m]
                    trail[m]=current[o+m]+delta*extrapolate
                    motion+=delta*delta
                }
                if motion<0.000000002{continue}
                let draws=body(shell*2,trail,alpha)
                if draws>0{drawnShells+=draws;moved=true}
            }
            if moved{drawnSamples+=1;alphaSum+=alpha;lastAge=age}
        }
    }
}
