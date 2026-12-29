import Foundation

/// Source MirrorReflectedView + MirrorObliqueProjection. Output uses the
/// caller's real optical focals and Metal's depth [0,1] instead of GL [-1,1].
enum NP1160MirrorMath {
    enum Failure:Error{case clipping}
    static func dot(_ a:SIMD3<Float>,_ b:SIMD3<Float>)->Float{a.x*b.x+a.y*b.y+a.z*b.z}
    static func reflected(view:[Float],eye:SIMD3<Float>,normal n:SIMD3<Float>,distance d:Float)->(view:[Float],eye:SIMD3<Float>){
        precondition(view.count==16)
        var r=[Float](repeating:0,count:16)
        for row in 0..<3{
            let k=view[row]*n.x+view[row+4]*n.y+view[row+8]*n.z
            r[row]=view[row]-2*k*n.x;r[row+4]=view[row+4]-2*k*n.y;r[row+8]=view[row+8]-2*k*n.z
            r[row+12]=view[row+12]+2*k*d
        }
        r[15]=1
        return(r,eye+n*(2*(d-dot(n,eye))))
    }
    static func projection(view v:[Float],eye:SIMD3<Float>,normal n:SIMD3<Float>,distance d:Float,focal:SIMD2<Float>)throws->[Float]{
        let near:Float=0.4,far:Float=1600
        let a=v[0]*n.x+v[4]*n.y+v[8]*n.z,b=v[1]*n.x+v[5]*n.y+v[9]*n.z,c=v[2]*n.x+v[6]*n.y+v[10]*n.z,e=dot(n,eye)-d
        let qx:Float=(a>=0 ? 1:-1)/focal.x,qy:Float=(b>=0 ? 1:-1)/focal.y
        let gl10=Float(-(Double(far)+Double(near))/(Double(far)-Double(near)))
        let gl14=Float(-2*Double(far)*Double(near)/(Double(far)-Double(near)))
        let qw=(1+gl10)/gl14,denominator=a*qx+b*qy-c+e*qw
        guard denominator>0.000001 else{throw Failure.clipping}
        let k=2/denominator
        // Exact GL oblique matrix, followed by zMetal=(zGL+wGL)/2.
        return [focal.x,0,(a*k)*0.5,0,0,focal.y,(b*k)*0.5,0,0,0,(c*k+1)*0.5-0.5,-1,0,0,e*k*0.5,0]
    }
    static func visibleSphere(eyeCenter:SIMD3<Float>,radius raw:Float,
                              slopes:SIMD4<Float>)->Bool{
        // Source MirrorFaceVisibleCore's 2-unit conservative slack.
        let radius=raw+2,x=eyeCenter.x,y=eyeCenter.y,z = -eyeCenter.z
        if z+radius<=0{return false}
        let l=slopes.x,r=slopes.y,b=slopes.z,t=slopes.w
        return x-l*z >= -radius*sqrt(1+l*l) && r*z-x >= -radius*sqrt(1+r*r)
          && y-b*z >= -radius*sqrt(1+b*b) && t*z-y >= -radius*sqrt(1+t*t)
    }
}
