import Foundation
/// Native robot packet layout. Stores one frame, no per-robot mesh copies.
struct NP1160RobotBatch {
    enum Failure:Error{case malformed}
    struct Entry {
        let root:Int,nodes:Range<Int>,curve:Range<Int>,fill:Float
    }
    private(set) var asset:Int32 = -1
    private(set) var data=[Float](),entries=[Entry]()
    mutating func update(_ raw:UnsafeBufferPointer<Float>)throws{
        data.removeAll(keepingCapacity:true);entries.removeAll(keepingCapacity:true);asset = -1
        guard !raw.isEmpty else{return}
        guard raw.count>=4,raw.allSatisfy({$0.isFinite}),
              raw[0]>=1,raw[0]<=Float(raw.count/20),
              raw[1]>=64,raw[1]<=68 else{throw Failure.malformed}
        let n=Int(raw[0]);asset=Int32(raw[1]);let expected=asset==64 ? 22:asset==65 ? 14:asset==66 ? 11:asset==67 ? 20:32
        var k=4
        for _ in 0..<n {
            guard k+20<=raw.count,raw[k+16]==Float(expected),raw[k+17]>=0,
                  abs(raw[k+15]-1)<0.0001 else{throw Failure.malformed}
            let end=k+20+expected*17,curveCount=asset==68 ? 63:0,finish=end+curveCount
            guard raw[k+18]==Float(curveCount),finish<=raw.count else{throw Failure.malformed}
            for p in stride(from:k+20,to:end,by:17){
                guard raw[p+16]==0||raw[p+16]==1||(asset==68 && raw[p+16]==2) else{throw Failure.malformed}
            }
            entries.append(Entry(root:k,nodes:(k+20)..<end,curve:end..<finish,fill:raw[k+17]));k=finish
        }
        guard k==raw.count else{throw Failure.malformed}
        data.append(contentsOf:raw)
    }
}
