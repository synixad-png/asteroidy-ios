import Foundation

/// Source binary layout validators for non-GLB mesh banks. Return byte ranges
/// into a borrowed asset, so the renderer uploads once without cloning meshes.
enum NP1160PackedGeometry {
    enum Failure:Error {case malformed}
    struct Mesh {let byteRange:Range<Int>;let vertices,stride:Int}
    struct Panel {let normal:SIMD3<Float>;let distance:Float;let triangleRange:Range<Int>;let vertices:Int}
    private struct Reader {
        let bytes:UnsafeRawBufferPointer
        var offset=0
        mutating func int()throws->Int{
            guard offset<=bytes.count-4 else{throw Failure.malformed}
            let x=Int(Int32(littleEndian:bytes.loadUnaligned(fromByteOffset:offset,as:Int32.self)))
            offset+=4;return x
        }
        mutating func float()throws->Float {
            let f=Float(bitPattern:UInt32(bitPattern:Int32(try int())))
            guard f.isFinite else{throw Failure.malformed};return f
        }
        mutating func magic(_ value:[UInt8])throws{
            guard bytes.count>=value.count && value.indices.allSatisfy({bytes[$0]==value[$0]}) else{throw Failure.malformed}
            offset=value.count
        }
        mutating func mesh(vertices n:Int,stride:Int,step:Int)throws->Mesh{
            guard n>0,n<=100000,n%step==0,stride>0,stride<=14,
                  n*stride*4<=bytes.count-offset else{throw Failure.malformed}
            let from=offset
            for _ in 0..<n*stride{_ = try float()}
            return Mesh(byteRange:from..<offset,vertices:n,stride:stride)
        }
    }
    static func mirrorRocks(_ bytes:UnsafeRawBufferPointer)throws->[Mesh]{
        var r=Reader(bytes:bytes)
        try r.magic(Array("MR847".utf8)+[0,0,0]);guard try r.int()==5 else{throw Failure.malformed}
        var m=[Mesh]();for _ in 0..<5{let n=try r.int();m.append(try r.mesh(vertices:n,stride:10,step:3))}
        guard r.offset==bytes.count else{throw Failure.malformed};return m
    }
    static func triangleRocks(_ bytes:UnsafeRawBufferPointer)throws->[Mesh]{
        var r=Reader(bytes:bytes)
        try r.magic(Array("TRO774".utf8)+[0,0]);guard try r.int()==1,try r.int()==15 else{throw Failure.malformed}
        var m=[Mesh]()
        for i in 0..<15{
            let shape=try r.int(),lod=try r.int(),n=try r.int(),stride=try r.int()
            guard shape*3+lod==i,stride==14,n>=500,n<=50000 else{throw Failure.malformed}
            m.append(try r.mesh(vertices:n,stride:stride,step:3))
        }
        guard r.offset==bytes.count else{throw Failure.malformed};return m
    }
    static func triangleOverlay(_ bytes:UnsafeRawBufferPointer,contour:Bool)throws->[Mesh]{
        var r=Reader(bytes:bytes)
        let magic:[UInt8]=contour ? Array("CTR776".utf8)+[0,0]:Array("WIRE777".utf8)+[0]
        try r.magic(magic);guard try r.int()==1,try r.int()==5 else{throw Failure.malformed}
        var m=[Mesh]()
        for i in 0..<5{
            let id=try r.int(),n=try r.int(),stride=try r.int()
            guard id==i,stride==14,n>=(contour ? 120:100),n<=(contour ? 12000:500) else{throw Failure.malformed}
            m.append(try r.mesh(vertices:n,stride:stride,step:contour ? 3:2))
        }
        guard r.offset==bytes.count else{throw Failure.malformed};return m
    }
    static func mirrorPanels(_ bytes:UnsafeRawBufferPointer)throws->[Panel]{
        var r=Reader(bytes:bytes)
        let count=try r.int();guard count>0,count<=255 else{throw Failure.malformed}
        var panels=[Panel]();panels.reserveCapacity(count)
        for _ in 0..<count{
            let normal=try SIMD3<Float>(r.float(),r.float(),r.float()),d=try r.float(),n=try r.int(),from=r.offset
            guard n>0,n%3==0,n<100000 else{throw Failure.malformed}
            for _ in 0..<n*3{_ = try r.float()}
            panels.append(Panel(normal:normal,distance:d,triangleRange:from..<r.offset,vertices:n))
        }
        guard r.offset==bytes.count else{throw Failure.malformed};return panels
    }
}
