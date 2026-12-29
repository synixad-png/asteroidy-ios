import Foundation
/// Pure source PortalMembrane954 and SetPortalCut897 numeric parameters.
/// No graphics imports: verified on Linux against actual NP1160 OpenGL uniforms.
enum NP1160PortalOptics{
    static let sideCounts=[80,256,18,72,48,32]
    static func ease(_ x:Float)->Float{let t=max(0,min(1,x));return t*t*(3-2*t)}
    static func membrane(_ rows:[Float],approach:Bool=false)->SIMD2<Float>{
        guard rows.count==24 else{return SIMD2(0.016,0.196)}
        let shift:Float=approach ? ease((rows[19]-3)/(4.2-3)):0
        return SIMD2(0.016*(1-shift)-rows[7]*0.0345*shift,0.196*(1-shift)+0.177*shift)
    }
    static func cut(_ rows:[Float])->SIMD2<Float>{
        guard rows.count==24,rows[15]>0 else{return .zero}
        let style=Int(rows[17]);guard (0..<6).contains(style)else{return .zero}
        let scale=rows[3]/0.0345
        let radius:Float=0.0345*4.8*Float(cos(Double.pi/Double(sideCounts[style])))
        return SIMD2(radius*scale*rows[15],(style==4 ? max(0.25,-rows[16]):0.70)*scale)
    }
    static func warp(_ rows:[Float],approach:Bool=false,inside:Bool=false,shaftDrawn:Bool)->SIMD4<Float>{
        guard rows.count==24,rows[11]>=0 else{return .zero}
        let outsideAmount:Float=approach ? ease((5.3-rows[19])/0.22):1
        let transit=inside ? ease((rows[19]-5.3)/0.18)*ease(1-(rows[19]-5.3)/0.8):0
        let birth = !inside && rows[11]<3.18
        guard inside ? transit>0 : outsideAmount>0 else{return .zero}
        guard birth || (rows[15]>0 && (inside || shaftDrawn))else{return .zero}
        return SIMD4(inside ? transit:outsideAmount,inside ? 1:0,birth ? rows[11]:-1,inside ? 0:1)
    }
}
