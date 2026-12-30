import Foundation
import NP1160Core

/// Native H55 pose lease; actual source animation rules only.
/// One reusable row buffer per loaded planet or animated rock family.
final class NP1160NativePlanetPose {
    enum Failure:Error {case source,read(Int32)}
    private let handle:UnsafeMutableRawPointer
    let bounds:SIMD4<Float>
    private var rows:[NPPlanetNodePose]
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
        lastTime=seconds;lastAnimated=animated;lastClip=nil
    }
    func updateClip(seconds:Float,clip:Int32)throws{
        if lastTime==seconds && lastClip==clip{return}
        let n=rows.withUnsafeMutableBufferPointer{np_planet_pose_read_clip(handle,seconds,clip,$0.baseAddress,Int32($0.count))}
        guard n==rows.count else{throw Failure.read(n)}
        lastTime=seconds;lastClip=clip;lastAnimated=true
    }
    subscript(index:Int)->NPPlanetNodePose{return rows[index]}
}
