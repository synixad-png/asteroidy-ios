#if NP1160_NATIVE_CORE
import Foundation

/// A proven upper bound on the largest singular value of the linear transform.
/// Gershgorin on M^T M includes nonuniform scaling and shear, unlike max-axis.
enum NP1160ConservativeBounds{
    static func dot(_ a:SIMD3<Float>,_ b:SIMD3<Float>)->Float{a.x*b.x+a.y*b.y+a.z*b.z}
    static func upperStretch(_ a:SIMD3<Float>,_ b:SIMD3<Float>,_ c:SIMD3<Float>)->Float{
        let ab=abs(dot(a,b)),ac=abs(dot(a,c)),bc=abs(dot(b,c))
        return sqrt(max(0,max(dot(a,a)+ab+ac,max(dot(b,b)+ab+bc,dot(c,c)+ac+bc))))
    }
    static func radius(_ local:Float,_ a:SIMD3<Float>,_ b:SIMD3<Float>,_ c:SIMD3<Float>)->Float{
        let r=local*upperStretch(a,b,c)
        return r.isFinite && r>0 ? r+max(0.01,r*0.0001):0
    }
    static func visible(eye:SIMD3<Float>,radius:Float,focal:SIMD2<Float>)->Bool{
        // Fail open for invalid bounds or unsupported projections.
        guard radius.isFinite,radius>0,focal.x.isFinite,focal.y.isFinite,focal.x>0,focal.y>0,
              eye.x.isFinite,eye.y.isFinite,eye.z.isFinite else{return true}
        return NP1160MirrorMath.visibleSphere(eyeCenter:eye,radius:radius,
               slopes:SIMD4(-1/focal.x,1/focal.x,-1/focal.y,1/focal.y))
    }
}
#endif
