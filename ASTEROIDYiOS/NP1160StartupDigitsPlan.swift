import Foundation
enum NP1160StartupDigitsPlan{
    static func vertices(text:String,left:Float,width:Float,outputWidth:Int,outputHeight:Int,W:Float,H:Float,cell:Float,raster:Float,advances:[Float])->[SIMD4<Float>]{
        let number=Array("0123456789.%");let chars=text.compactMap{number.firstIndex(of:$0)}
        let length=chars.reduce(Float(0)){$0+advances[$1]},sx=max(0.01,Float(outputWidth)/1280),sy=max(0.01,Float(outputHeight)/720),native=abs(raster-sy)<0.0001
        let rx=native ? sx:raster,ry=native ? sy:raster,originY=(672*sy).rounded(.toNearestOrEven)/sy
        var cursor=left+(width-length)/2,vertices=[SIMD4<Float>]();vertices.reserveCapacity(chars.count*6)
        for i in chars{
            let px=((cursor-4)*sx).rounded(.toNearestOrEven)/sx,py=originY
            let l=max(px,left),r=min(px+cell/rx,left+width),t=max(py,676),b=min(py+H/ry,776)
            if r>l && b>t{
                let u0=(Float(i)*cell+(l-px)*rx)/W,u1=(Float(i)*cell+(r-px)*rx)/W,v0=(t-py)*ry/H,v1=(b-py)*ry/H
                let a=SIMD4(l,t,u0,v0),z=SIMD4(r,t,u1,v0),c=SIMD4(r,b,u1,v1),d=SIMD4(l,b,u0,v1)
                vertices += [a,z,c,a,c,d]
            };cursor+=advances[i]
        }
        return vertices
    }
}
