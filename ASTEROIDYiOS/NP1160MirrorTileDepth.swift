#if NP1160_NATIVE_CORE
import MetalKit

/// Full-coverage depth reset without terminating the tile render pass. It
/// preserves the pane stencil IDs and color exactly, then reflection geometry
/// sees the same depth=1 as the original second render pass's clear.
final class NP1160MirrorTileDepth{
    enum Failure:Error{case metal}
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    init(device:MTLDevice,library:MTLLibrary)throws{
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=library.makeFunction(name:"np1160MirrorResetVertex")
        d.fragmentFunction=library.makeFunction(name:"np1160MirrorMaskFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.colorAttachments[0].writeMask=[]
        d.depthAttachmentPixelFormat = .depth32Float_stencil8;d.stencilAttachmentPixelFormat = .depth32Float_stencil8
        pipeline=try device.makeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .always;ds.isDepthWriteEnabled=true
        let stencil=MTLStencilDescriptor();stencil.stencilCompareFunction = .always
        stencil.stencilFailureOperation = .keep;stencil.depthFailureOperation = .keep
        stencil.depthStencilPassOperation = .keep;stencil.writeMask=0
        ds.frontFaceStencil=stencil;ds.backFaceStencil=stencil
        guard let state=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};depth=state
    }
    func reset(_ e:MTLRenderCommandEncoder,width:Int,height:Int){
        e.setRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setScissorRect(MTLScissorRect(x:0,y:0,width:width,height:height))
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
    }
}
#endif
