import Foundation
@main struct NP1160ConservativeBoundsTests{
    static func main(){
        var rng:UInt64=1234567
        func rand()->Float{rng=rng &* 6364136223846793005 &+ 1;return Float((rng>>40)&0xffffff)/Float(0xffffff)}
        func v(_ span:Float)->SIMD3<Float>{SIMD3((rand()*2-1)*span,(rand()*2-1)*span,(rand()*2-1)*span)}
        var checked=0,culled=0
        for _ in 0..<12000{
            let a=v(4),b=v(4),c=v(4),center=v(60),local=Float(0.2)+rand()*5
            let focal=SIMD2<Float>(0.6+rand()*2,0.6+rand()*2)
            let radius=NP1160ConservativeBounds.radius(local,a,b,c)
            let visible=NP1160ConservativeBounds.visible(eye:center,radius:radius,focal:focal)
            if !visible{culled+=1}
            for _ in 0..<32{
                let p=v(1),len=sqrt(NP1160ConservativeBounds.dot(p,p))
                guard len>0.00001 else{continue}
                let u=p*(local/max(1,len)),q=a*u.x+b*u.y+c*u.z
                precondition(sqrt(NP1160ConservativeBounds.dot(q,q))<=radius)
                let e=center+q,z = -e.z
                if !visible{precondition(z<=0 || abs(e.x*focal.x)>z || abs(e.y*focal.y)>z,"visible point rejected")}
                checked+=1
            }
        }
        precondition(culled>0)
        precondition(NP1160ConservativeBounds.visible(eye:SIMD3(100,100,10),radius:0,focal:SIMD2(1,1)))
        // Source-independent deterministic stress scene: count actual matrix
        // submissions to a camera and 25 pane clip frusta before/after.
        for n in [180,1000,5000,10000]{
            var objects=[SIMD3<Float>]();for _ in 0..<n{objects.append(v(100))}
            let start=ProcessInfo.processInfo.systemUptime
            var visible=0
            for i in 0..<25{
                let offset=Float(i%5-2)*0.12,oy=Float(i/5-2)*0.12
                for p in objects{if NP1160MirrorMath.visibleSphere(eyeCenter:p,radius:1,slopes:SIMD4(offset-0.18,offset+0.18,oy-0.18,oy+0.18)){visible+=1}}
            }
            print("NP1160_PICKUP_STRESS count=\(n) panes=25 old=\(n*25) new=\(visible) cull_ms=\((ProcessInfo.processInfo.systemUptime-start)*1000)")
        }
        print("NP1160_PICKUP_BOUNDS_PASS sampled_vertices=\(checked) culled=\(culled)")
    }
}
