#if NP1160_NATIVE_CORE
import MetalKit
import simd

/// Actual native source Combat69 geometry, already premultiplied.
/// The original stream is depth tested and additive, with no depth writes.
/// Uses the existing streamed buffer arena; no synthetic shot positions.
final class NP1160ProjectileMetal {
    enum Failure:Error {case metal}
    let pipeline:MTLRenderPipelineState
    let depth:MTLDepthStencilState
    init(device:MTLDevice,format:MTLPixelFormat = .bgra8Unorm)throws{
        let library=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=library.makeFunction(name:"np1160ProjectileVertex")
        d.fragmentFunction=library.makeFunction(name:"np1160ProjectileFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.depthAttachmentPixelFormat = .depth32Float
        d.colorAttachments[0].pixelFormat = format
        d.colorAttachments[0].isBlendingEnabled=true
        d.colorAttachments[0].sourceRGBBlendFactor = .one
        d.colorAttachments[0].destinationRGBBlendFactor = .one
        d.colorAttachments[0].sourceAlphaBlendFactor = .one
        d.colorAttachments[0].destinationAlphaBlendFactor = .one
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let stencil=MTLDepthStencilDescriptor()
        stencil.depthCompareFunction = .lessEqual;stencil.isDepthWriteEnabled=false
        guard let state=device.makeDepthStencilState(descriptor:stencil) else{throw Failure.metal}
        depth=state
    }
    func encode(_ e:MTLRenderCommandEncoder,core:NP1160NativeSession,
                matrices:NP1160FrameMatrices,arena:CarbonisFXStreamingBuffers568)throws->Int{
        try core.withProjectileMesh{floats in
            if floats.isEmpty{return 0}
            guard let stream=arena.upload(floats,as:.projectileVertices) else{throw Failure.metal}
            var vp=matrices.projection*matrices.view
            e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
            e.setVertexBuffer(stream,offset:0,index:0)
            e.setVertexBytes(&vp,length:MemoryLayout<simd_float4x4>.stride,index:1)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:floats.count/7)
            return floats.count/7
        }
    }
    func encodeParticles(_ e:MTLRenderCommandEncoder,core:NP1160NativeSession,
                         matrices:NP1160FrameMatrices,arena:CarbonisFXStreamingBuffers568)throws->Int{
        let stride:Int32=try core.settings(.choice,id:4)>0 ? 3:1
        return try core.withParticleMesh(stride:stride){floats in
            if floats.isEmpty{return 0}
            guard let stream=arena.upload(floats,as:.particleLines) else{throw Failure.metal}
            var vp=matrices.projection*matrices.view
            e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
            e.setVertexBuffer(stream,offset:0,index:0)
            e.setVertexBytes(&vp,length:MemoryLayout<simd_float4x4>.stride,index:1)
            e.drawPrimitives(type:.line,vertexStart:0,vertexCount:floats.count/7)
            return floats.count/7
        }
    }
}
#endif
