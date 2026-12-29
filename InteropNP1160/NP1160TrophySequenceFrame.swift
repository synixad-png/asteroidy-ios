import Foundation
struct NP1160TrophySequenceFrame{
    enum Failure:Error{case source}
    static let maxFloats=64+(620+1152)*7
    let route:[Float],chase,time,worldTime:Float
    let hall,summary,legacy,mask,showHull,showBoss,portal,gameHall:Bool
    let backdrop:Float
    let points,triangles:Int
    let fallback:[Float]
    let eye,right,up,forward,hullPosition,hullRight,hullUp,hullForward:SIMD3<Float>
    private static func dot(_ a:SIMD3<Float>,_ b:SIMD3<Float>)->Float{a.x*b.x+a.y*b.y+a.z*b.z}
    var viewColumns:[SIMD4<Float>]{
        [SIMD4(right.x,up.x,-forward.x,0),SIMD4(right.y,up.y,-forward.y,0),
         SIMD4(right.z,up.z,-forward.z,0),SIMD4(-Self.dot(right,eye),-Self.dot(up,eye),Self.dot(forward,eye),1)]
    }
    var hullColumns:[SIMD4<Float>]{
        [SIMD4(hullRight*0.8,0),SIMD4(hullForward*0.8,0),SIMD4(hullUp*0.8,0),SIMD4(hullPosition,1)]
    }
    init(_ a:[Float])throws{
        guard a.count>=64,a.count<=Self.maxFloats,a.allSatisfy({$0.isFinite}),
              a[61]==0 || a[61]==620,a[62]==0 || a[62]==1152 else{throw Failure.source}
        points=Int(a[61]);triangles=Int(a[62])
        guard a.count==64+7*(points+triangles),
              a[38]>=0,a[38]<=1,a[39]>=0,a[40]>=0,a[45]>=0,a[45]<=1,
              [41,42,43,44,46,47,60,63].allSatisfy({a[$0]==0||a[$0]==1}) else{throw Failure.source}
        route=Array(a.prefix(38));chase=a[38];time=a[39];worldTime=a[40]
        hall=a[41]>0;summary=a[42]>0;legacy=a[43]>0;mask=a[44]>0;backdrop=a[45]
        showHull=a[46]>0;showBoss=a[47]>0;portal=a[60]>0;gameHall=a[63]>0
        guard showHull == (!hall && chase>0.0001),showBoss == (!portal && hall),
              legacy == (triangles==1152),(!legacy ? points==0:true) else{throw Failure.source}
        fallback=Array(a.dropFirst(64))
        func v(_ i:Int)->SIMD3<Float>{SIMD3(a[i],a[i+1],a[i+2])}
        eye=v(0);right=v(3);up=v(6);forward=v(9);hullPosition=v(48);hullRight=v(51);hullUp=v(54);hullForward=v(57)
    }
}
