import Foundation

/// Source GpuSolarShadow720.UpdateSolarDepthMatrix720 / OrbitWorld50.View.
/// Returns Metal's world clip matrix in column-major order. Only depth is
/// remapped to [0,1]; the same 2048 map and sun eye position are retained.
enum NP1160SolarShadowLayout {
    static func dot(_ a:SIMD3<Float>,_ b:SIMD3<Float>)->Float{a.x*b.x+a.y*b.y+a.z*b.z}
    static func cross(_ a:SIMD3<Float>,_ b:SIMD3<Float>)->SIMD3<Float>{
        SIMD3(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x)
    }
    static func length(_ p:SIMD3<Float>)->Float{sqrt(dot(p,p))}
    static func unit(_ p:SIMD3<Float>)->SIMD3<Float>{
        let l=length(p)
        return p*(1/max(0.00001,l))
    }
    static func matrix(sun:SIMD3<Float>,outerRadius:Float)->[Float]{
        let eye=sun*480
        let f=unit(-eye)
        var s=unit(cross(f,SIMD3(0,1,0)))
        if length(s)<0.1 {s=unit(cross(f,abs(f.y)<0.9 ? SIMD3(0,1,0):SIMD3(1,0,0)))}
        let u=cross(s,f)
        let inv:Float=1/max(140,outerRadius*1.6)
        let z:Float = -1/960
        return [s.x*inv,u.x*inv,-f.x*z,0,
                s.y*inv,u.y*inv,-f.y*z,0,
                s.z*inv,u.z*inv,-f.z*z,0,
                -dot(s,eye)*inv,-dot(u,eye)*inv,dot(f,eye)*z-1/960,1]
    }
}
