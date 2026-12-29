import Foundation
/// Typed view of the native source portal flight packet. World positions and
/// basis already come from the original C# camera, not an iOS animation.
struct NP1160PortalFlightFrame {
    enum Failure:Error{case source}
    struct Pose{
        let eye,right,up,forward:SIMD3<Float>
        let lens:SIMD2<Float>
        init(_ rows:[Float],_ i:Int){
            func v(_ j:Int)->SIMD3<Float>{SIMD3(rows[j],rows[j+1],rows[j+2])}
            eye=v(i);right=v(i+3);up=v(i+6);forward=v(i+9);lens=SIMD2(rows[i+12],rows[i+13])
        }
        private func dot(_ a:SIMD3<Float>,_ b:SIMD3<Float>)->Float{a.x*b.x+a.y*b.y+a.z*b.z}
        // Column-major linked source route view (TrophyWorldCamera891).
        // Orbital view must use sourceOrbitView, not these pose basis vectors.
        var viewColumns:[SIMD4<Float>]{
            [SIMD4(right.x,up.x,-forward.x,0),SIMD4(right.y,up.y,-forward.y,0),
             SIMD4(right.z,up.z,-forward.z,0),SIMD4(-dot(right,eye),-dot(up,eye),dot(forward,eye),1)]
        }
        func hullColumns(scale:Float)->[SIMD4<Float>]{
            [SIMD4(right*scale,0),SIMD4(forward*scale,0),SIMD4(up*scale,0),SIMD4(eye,1)]
        }
    }
    let side:Int,showOrbitalHull:Bool,near,scale:Float
    let orbitCamera,orbitalHull,linkedHull:Pose
    let linkedRoute:[Float]
    let sourceOrbitView:[SIMD4<Float>]
    let chase,linkedScale,time:Float,hullInside:Bool
    static func adaptedLens(_ source:SIMD2<Float>,aspect:Float)->SIMD2<Float>{
        let a=max(0.35,aspect),base:Float=16/9
        return SIMD2(source.x*min(1,base/a),source.y*min(1,a/base))
    }
    init(_ rows:[Float])throws{
        guard rows.count==104,rows.allSatisfy({$0.isFinite}),
              [Float(0),1,2].contains(rows[0]),rows[2]>0,rows[3]>0,
              rows[86]>=0,rows[86]<5.6 else{throw Failure.source}
        side=Int(rows[0]);showOrbitalHull=rows[1]>0;near=rows[2];scale=rows[3]
        orbitCamera=Pose(rows,4);orbitalHull=Pose(rows,18)
        linkedRoute=Array(rows[32..<70]);linkedHull=Pose(rows,70)
        sourceOrbitView=(0..<4).map{j in let o=88+j*4;return SIMD4(rows[o],rows[o+1],rows[o+2],rows[o+3])}
        chase=rows[84];linkedScale=rows[85];time=rows[86];hullInside=rows[87]>0
    }
}
