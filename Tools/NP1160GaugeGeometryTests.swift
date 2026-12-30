import Foundation
@main struct NP1160GaugeGeometryTests{
    static let radius:[Float]=[9.1,6.9,4.1,2.35,0.78],jitter:[Float]=[2.6,2.35,1.65,0.88,0.36]
    // Independent copy of build73 equations, retained only in regression test.
    static func old(_ length:Float,_ time:Double,_ style:Int,_ steps:Int)->[Float]{
        var r=[Float]();r.reserveCapacity((steps+1)*15)
        for layer in 0..<5{for i in 0...steps{
            let local=length*Float(i)/Float(steps),coord=local/146,px=192+local
            let flow=Float(0.42*sin(Double(coord)*8.1-time*2.1+Double(style)*0.73))
            let topNoise=NP1160GaugeGeometry.energyWave(coord,time,Float(style)*0.91+1.2),bottomNoise=NP1160GaugeGeometry.energyWave(coord,time,Float(style)*0.67+3.8)
            let cap=min(1,max(0.16,min((local+3)/6,(length-local+2)/7))),half=radius[layer]*cap
            let y=Float(565+48*style)
            r.append(px);r.append(y+4.5+flow-half+topNoise*jitter[layer]*cap);r.append(y+4.5+flow+half+bottomNoise*jitter[layer]*cap)
        }}
        return r
    }
    static func new(_ length:Float,_ time:Double,_ style:Int,_ steps:Int)->[Float]{
        let samples=NP1160GaugeGeometry.samples(length:length,width:148,left:192,time:time,style:style,steps:steps)
        var r=[Float]();r.reserveCapacity((steps+1)*15)
        for layer in 0..<5{for s in samples{
            let e=s.edges(y:Float(565+48*style),radius:radius[layer],jitter:jitter[layer])
            r.append(s.x);r.append(e.0);r.append(e.1)
        }}
        return r
    }
    static func main(){
        var n=0
        for style in 0..<3{for i in 1...100{for t in 0..<20{
            let length=Float(i)*1.46,steps=max(4,min(34,Int(ceil(length/5))))
            let a=old(length,Double(t)*0.057,style,steps),b=new(length,Double(t)*0.057,style,steps)
            precondition(a.map{$0.bitPattern}==b.map{$0.bitPattern});n+=a.count
        }}}
        func bench(_ f:(Float,Double,Int,Int)->[Float])->(Double,Float){
            let start=ProcessInfo.processInfo.systemUptime
            var checksum:Float=0
            for i in 0..<30000{let x=f(Float(1+i%100)*1.46,Double(i)*0.01,i%3,30);checksum += x[i%x.count]}
            return ((ProcessInfo.processInfo.systemUptime-start)*1000,checksum)
        }
        let a=bench(old),b=bench(new)
        precondition(a.1==b.1)
        print("NP1160_GAUGE_EXACT values=\(n) old_ms=\(a.0) new_ms=\(b.0) checksum=\(b.1)")
    }
}
