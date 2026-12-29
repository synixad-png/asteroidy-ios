import Foundation

/// Source TrophyFrustum896 / TrophyVisible896 / TrophyRanges896. Pure host
/// math, exercised on Linux against actual untouched PC OpenGL draw counts.
enum NP1160TrophyCulling{
    struct Chunk{let center,extent:SIMD3<Float>;let first,count:Int}
    static func parse(_ a:UnsafeBufferPointer<Float>)->[Chunk]{
        stride(from:0,to:a.count,by:8).map{k in
            Chunk(center:SIMD3(a[k],a[k+1],a[k+2]),extent:SIMD3(a[k+3],a[k+4],a[k+5]),first:Int(a[k+6]),count:Int(a[k+7]))
        }
    }
    static func ranges(chunks:[Chunk],total:Int,eye:SIMD3<Float>,forward f:SIMD3<Float>,right r:SIMD3<Float>,up:SIMD3<Float>,lens:SIMD2<Float>,viewport:SIMD2<Float>,extra:Float,_ draw:(Int,Int)->Void){
        if chunks.isEmpty{draw(0,total);return}
        let wx=1+48/max(1,viewport.x),wy=1+48/max(1,viewport.y)
        let p0=wx*f+r*lens.x,p1=wx*f-r*lens.x,p2=wy*f+up*lens.y,p3=wy*f-up*lens.y
        func inside(_ p:SIMD3<Float>,_ d:Float,_ c:Chunk)->Bool{
            let q=SIMD3(abs(p.x),abs(p.y),abs(p.z))
            let k=d-p.x*eye.x-p.y*eye.y-p.z*eye.z
            return p.x*c.center.x+p.y*c.center.y+p.z*c.center.z+k+q.x*c.extent.x+q.y*c.extent.y+q.z*c.extent.z+extra*(q.x+q.y+q.z)>=(-0.005)
        }
        func visible(_ c:Chunk)->Bool{
            inside(p0,0,c)&&inside(p1,0,c)&&inside(p2,0,c)&&inside(p3,0,c)&&inside(f,-0.089,c)&&inside(-f,750.01,c)
        }
        var first=0,count=0
        for c in chunks{
            if visible(c){if count==0{first=c.first};count+=c.count}
            else if count>0{draw(first,count);count=0}
        }
        if count>0{draw(first,count)}
    }
}
