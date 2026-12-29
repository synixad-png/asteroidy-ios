#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// H55 source flattened 20-part, unlit Astral serpent. One immutable VBO.
final class NP1160AstralSerpentMetal {
    enum Failure:Error{case metal,geometry}
    private let mesh:MTLBuffer,ranges:[Range<Int>]
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    init(device:MTLDevice)throws{
        let bank=try NP1160NativeAssets.withBytes(.astralSerpentGeometry){raw -> (MTLBuffer,[Range<Int>]) in
            guard raw.count>=84,let base=raw.baseAddress else{throw Failure.geometry}
            func word(_ i:Int)->Int{Int(UInt32(littleEndian:raw.loadUnaligned(fromByteOffset:i*4,as:UInt32.self)))}
            guard word(0)==20 else{throw Failure.geometry}
            var count=0,ranges=[Range<Int>]()
            for i in 1...20{
                let n=word(i);guard n>0,n%3==0,n<100000 else{throw Failure.geometry}
                ranges.append(count..<(count+n));count+=n
            }
            guard raw.count==84+count*28,
                  let m=device.makeBuffer(bytes:base.advanced(by:84),length:raw.count-84,options:[]) else{throw Failure.geometry}
            return(m,ranges)
        }
        mesh=bank.0;ranges=bank.1
        let l=try device.makeDefaultLibrary(bundle:.main),d=MTLRenderPipelineDescriptor()
        d.vertexFunction=l.makeFunction(name:"np1160ProjectileVertex")
        d.fragmentFunction=l.makeFunction(name:"np1160AstralSerpentFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.depthAttachmentPixelFormat = .depth32Float;d.colorAttachments[0].pixelFormat = .bgra8Unorm
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=state
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,root:simd_float4x4,nodes:ArraySlice<Float>){
        guard nodes.count==20*17 else{return}
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBuffer(mesh,offset:0,index:0)
        let vp=matrices.projection*matrices.view*root
        for (i,range) in ranges.enumerated(){
            let k=nodes.startIndex+i*17
            guard nodes[k+16]>0 else{continue}
            let m=simd_float4x4(columns:(SIMD4(nodes[k],nodes[k+1],nodes[k+2],nodes[k+3]),
                SIMD4(nodes[k+4],nodes[k+5],nodes[k+6],nodes[k+7]),
                SIMD4(nodes[k+8],nodes[k+9],nodes[k+10],nodes[k+11]),
                SIMD4(nodes[k+12],nodes[k+13],nodes[k+14],nodes[k+15])))
            var transform=vp*m
            e.setVertexBytes(&transform,length:64,index:1)
            e.drawPrimitives(type:.triangle,vertexStart:range.lowerBound,vertexCount:range.count)
        }
    }
}
#endif
