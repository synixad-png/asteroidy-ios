#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Depth-tested source radial hit, light and NPC muzzle sprites. A shared
/// 64×64 R8 mask, no image file and no synthetic effect positions.
final class NP1160DepthSpritesMetal{
    enum Failure:Error{case metal,malformed}
    private let texture:MTLTexture,pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    init(device:MTLDevice,format:MTLPixelFormat = .bgra8Unorm)throws{
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r8Unorm,width:64,height:64,mipmapped:false)
        d.storageMode = .shared;d.usage = .shaderRead
        guard let t=device.makeTexture(descriptor:d) else{throw Failure.metal}
        try NP1160NativeAssets.withBytes(.radialSprite){a in
            guard a.count==4096 else{throw Failure.malformed}
            t.replace(region:MTLRegionMake2D(0,0,64,64),mipmapLevel:0,withBytes:a.baseAddress!,bytesPerRow:64)
        }
        texture=t
        let lib=try device.makeDefaultLibrary(bundle:.main)
        let rp=MTLRenderPipelineDescriptor()
        rp.vertexFunction=lib.makeFunction(name:"np1160DepthSpriteVertex");rp.fragmentFunction=lib.makeFunction(name:"np1160DepthSpriteFragment")
        guard rp.vertexFunction != nil,rp.fragmentFunction != nil else{throw Failure.metal}
        rp.depthAttachmentPixelFormat = .depth32Float;rp.colorAttachments[0].pixelFormat = format
        rp.colorAttachments[0].isBlendingEnabled=true;rp.colorAttachments[0].sourceRGBBlendFactor = .one
        rp.colorAttachments[0].destinationRGBBlendFactor = .one
        pipeline=try device.npMakeRenderPipelineState(descriptor:rp)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=false
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=state
    }
    func encode(_ e:MTLRenderCommandEncoder,core:NP1160NativeSession,matrices:NP1160FrameMatrices,arena:CarbonisFXStreamingBuffers568)throws{
        try core.withDepthSprites{a in
            if a.isEmpty{return}
            guard a.allSatisfy({$0.isFinite}),let stream=arena.upload(a,as:.depthSpriteRows) else{throw Failure.malformed}
            var vp=matrices.projection*matrices.view
            e.setCullMode(.none);e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setFragmentTexture(texture,index:0)
            e.setVertexBuffer(stream,offset:0,index:0);e.setVertexBytes(&vp,length:64,index:1)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:a.count/9)
        }
    }
}
#endif
