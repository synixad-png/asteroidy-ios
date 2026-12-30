import Foundation
import simd
import NP1160Core

/// Native H55 pose lease; actual source animation rules only.
/// One reusable row buffer per loaded planet or animated rock family.
final class NP1160NativePlanetPose {
    enum Failure:Error {case source,read(Int32)}
    private let handle:UnsafeMutableRawPointer
    let bounds:SIMD4<Float>
    private var rows:[NPPlanetNodePose]
    private var matrices=NP1160PoseMatrixCache()
    private var lastTime:Float?,lastAnimated=false,lastClip:Int32?=nil
    var nodeCount:Int{rows.count}
    init(source:Int32)throws{
        var count:Int32=0
        var b=[Float](repeating:0,count:4)
        guard let h=b.withUnsafeMutableBufferPointer({np_planet_pose_open(source,&count,$0.baseAddress)}),
              count>0,b.allSatisfy({$0.isFinite}),b[3]>0 else{throw Failure.source}
        handle=h;bounds=SIMD4(b[0],b[1],b[2],b[3])
        rows=Array(repeating:NPPlanetNodePose(),count:Int(count))
    }
    deinit{np_planet_pose_close(handle)}
    func update(seconds:Float,animated:Bool=true)throws{
        if lastTime==seconds && lastAnimated==animated && lastClip==nil{return}
        let n=rows.withUnsafeMutableBufferPointer{np_planet_pose_read(handle,seconds,animated ? 1:0,$0.baseAddress,Int32($0.count))}
        guard n==rows.count else{throw Failure.read(n)}
        lastTime=seconds;lastAnimated=animated;lastClip=nil;matrices.clear()
    }
    func updateClip(seconds:Float,clip:Int32)throws{
        if lastTime==seconds && lastClip==clip{return}
        let n=rows.withUnsafeMutableBufferPointer{np_planet_pose_read_clip(handle,seconds,clip,$0.baseAddress,Int32($0.count))}
        guard n==rows.count else{throw Failure.read(n)}
        lastTime=seconds;lastClip=clip;lastAnimated=true;matrices.clear()
    }
    func matrixAndNormal(_ index:Int)->NP1160PoseMatrixCache.Pair?{
        let r=rows[index]
        guard r.active != 0 else{return nil}
        return matrices.resolve(index:index){
            simd_float4x4(columns:(SIMD4(r.m0,r.m1,r.m2,r.m3),SIMD4(r.m4,r.m5,r.m6,r.m7),
                                  SIMD4(r.m8,r.m9,r.m10,r.m11),SIMD4(r.m12,r.m13,r.m14,r.m15)))
        }
    }
    subscript(index:Int)->NPPlanetNodePose{return rows[index]}
}

