import Foundation
/// Source boss geometry is the already loaded combat asset. Root and fit
/// are native source chamber transforms; body is that same family's real row
/// layout, with separate presentation-only Game and spring state.
struct NP1160TrophyBossFrame{
    enum Failure:Error{case source}
    let root:[SIMD4<Float>],fit:SIMD4<Float>,body:[Float],style:Int32
    init(_ a:[Float],style:Int32)throws{
        guard (0...5).contains(style),a.count>=124,a.count<=4172,a.allSatisfy({$0.isFinite}),
              a[3]==0,a[7]==0,a[11]==0,a[15]==1,a[19]>0 else{throw Failure.source}
        let counts=[77,10,94,4,25]
        if style<5{
            let n=counts[Int(style)]
            guard a.count==20+16+n*44,a[23]==Float(n)else{throw Failure.source}
        }else{guard a.count==124,a[21]==1,a[22]==10,a[29]==0,a[34]==1 else{throw Failure.source}}
        root=(0..<4).map{j in let i=4*j;return SIMD4(a[i],a[i+1],a[i+2],a[i+3])}
        fit=SIMD4(a[16],a[17],a[18],a[19]);body=Array(a.dropFirst(20));self.style=style
    }
}

/// Three source route lights transformed to the original trophy camera.
struct NP1160TrophyBossLights {
    var enabled=SIMD4<Float>.zero
    var p0=SIMD4<Float>.zero,p1=SIMD4<Float>.zero,p2=SIMD4<Float>.zero
    var c0=SIMD4<Float>.zero,c1=SIMD4<Float>.zero,c2=SIMD4<Float>.zero
    init(){}
    init(sequence s:NP1160TrophySequenceFrame){
        enabled.x=1
        func light(_ k:Int)->SIMD4<Float>{
            let v=SIMD3(s.route[k],s.route[k+1],s.route[k+2])-s.eye
            func dot(_ a:SIMD3<Float>)->Float{a.x*v.x+a.y*v.y+a.z*v.z}
            return SIMD4(dot(s.right),dot(s.up),-dot(s.forward),s.route[k+3])
        }
        func color(_ k:Int)->SIMD4<Float>{SIMD4(s.route[k],s.route[k+1],s.route[k+2],s.route[k+3])}
        p0=light(12);p1=light(20);p2=light(28)
        c0=color(16);c1=color(24);c2=color(32)
    }
}
