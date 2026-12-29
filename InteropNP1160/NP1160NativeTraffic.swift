import Foundation
import NP1160Core

/// Native orbit pose values for Cargo714, Carrier758, Station1087.
final class NP1160NativeTraffic {
    enum Failure:Error {case malformed,result(Int32)}
    private(set) var rows=[Float](repeating:0,count:20)
    let sockets:[SIMD3<Float>]
    let canonical:Bool
    let engineBound:Float
    init()throws{
        let values=try NP1160NativeAssets.withBytes(.cargoSockets){bytes->[Float] in
            guard bytes.count>=4,(bytes.count-4)%12==0 else{throw Failure.malformed}
            return stride(from:0,to:bytes.count,by:4).map{bytes.loadUnaligned(fromByteOffset:$0,as:Float.self)}
        }
        guard values.allSatisfy({$0.isFinite}),values[0]==0 || values[0]==1 else{throw Failure.malformed}
        canonical=values[0]==1
        sockets=stride(from:1,to:values.count,by:3).map{SIMD3(values[$0],values[$0+1],values[$0+2])}
        engineBound=sockets.map{sqrt($0.x*$0.x+$0.y*$0.y+$0.z*$0.z)+0.4}.max() ?? 0
    }
    func update(time:Float,mission:Int32,surface:Float,cargoBound:Float)throws{
        let bound=max(cargoBound,engineBound)
        let n=rows.withUnsafeMutableBufferPointer{np_orbit_traffic_read(time,mission,surface,bound,$0.baseAddress,Int32($0.count))}
        guard n==20 else{throw Failure.result(n)}
    }
}
