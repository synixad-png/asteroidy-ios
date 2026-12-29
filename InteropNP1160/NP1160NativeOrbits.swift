import Foundation
import NP1160Core

/// Source CPU orbital paths: the fixed 66 decorative asteroids in a normal
/// mission, unrelated to combat asteroid physics. Buffers reused every frame.
final class NP1160NativeOrbits {
    enum Failure:Error{case result(Int32)}
    static let count=66
    // Actual legacy PC outer model radius, measured in reference Mono:
    // NEW HOME uses four distinct legacy model scales for orbit scenery.
    static func sourceRadius(_ mission:Int32)->Float {
        switch mission{
        case 1:return 1.09483719
        case 2:return 1.28161287
        case 3:return 1.12704122
        case 4:return 1.10969043
        case 21...24:return 1.066
        case 25:return 1.00200009
        default:return 1
        }
    }
    private(set) var matrix=[Float](repeating:0,count:66*16)
    private(set) var variant=[Int32](repeating:0,count:66)
    func update(time:Float,scale:Float)throws{
        let n=matrix.withUnsafeMutableBufferPointer{m in
            variant.withUnsafeMutableBufferPointer{v in
                np_orbit_rocks_read(time,scale,m.baseAddress,v.baseAddress,Int32(Self.count))
            }
        }
        guard n==Int32(Self.count) else{throw Failure.result(n)}
    }
}
