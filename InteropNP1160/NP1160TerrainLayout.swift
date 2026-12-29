import Foundation

/// Binary layout for the exact SolarCompactAssets.BuildMissionTerrain output.
/// Borrowed byte ranges are uploaded directly to Metal, with no second mesh
/// file, vertex conversion or geometry approximations.
struct NP1160TerrainLayout {
    enum Failure: Error { case invalidLayout, invalidVertex, invalidIndex }
    static let vertexStride=48
    let vertexCount:Int
    let indexCount:Int
    let vertices:Range<Int>
    let indices:Range<Int>
    init(bytes:UnsafeRawBufferPointer, validateEveryElement:Bool=false) throws {
        guard bytes.count>=16 else {throw Failure.invalidLayout}
        func u32(_ i:Int)->UInt32 {
            UInt32(littleEndian:bytes.loadUnaligned(fromByteOffset:i,as:UInt32.self))
        }
        guard u32(0)==0x3130504e,u32(8)==12 else {throw Failure.invalidLayout}
        let vc=Int(u32(4)),ic=Int(u32(12))
        guard vc>0,vc<=1_000_000,ic>0,ic%3==0,ic<=6_000_000,
              16+vc*Self.vertexStride+ic*4==bytes.count else {throw Failure.invalidLayout}
        vertexCount=vc;indexCount=ic
        vertices=16..<(16+vc*Self.vertexStride)
        indices=vertices.upperBound..<bytes.count
        if validateEveryElement {
            for i in stride(from:vertices.lowerBound,to:vertices.upperBound,by:4) {
                guard Float(bitPattern:u32(i)).isFinite else {throw Failure.invalidVertex}
            }
            for i in stride(from:indices.lowerBound,to:indices.upperBound,by:4) {
                guard Int(u32(i))<vc else {throw Failure.invalidIndex}
            }
        }
    }
}
