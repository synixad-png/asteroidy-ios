#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Real shared depth atlas (not blob decals) from the current frame's
/// interpolated mesh transforms. Uses same depth-only command buffer as
/// the scene; no synchronization wait or per-frame texture allocation.
final class NP1160SolarShadowMetal {
    enum Failure:Error {case metal}
    let map:MTLTexture
    let staticPipeline,hullPipeline:MTLRenderPipelineState
    let depth:MTLDepthStencilState
    init(device:MTLDevice)throws{
        let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:2048,height:2048,mipmapped:false)
        desc.storageMode = .private;desc.usage=[.shaderRead,.renderTarget]
        guard let texture=device.makeTexture(descriptor:desc) else{throw Failure.metal}
        map=texture
        let library=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ function:String)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=library.makeFunction(name:function)
            guard d.vertexFunction != nil else{throw Failure.metal}
            d.depthAttachmentPixelFormat = .depth32Float
            return try device.makeRenderPipelineState(descriptor:d)
        }
        staticPipeline=try pipeline("np1160StaticShadowVertex")
        hullPipeline=try pipeline("np1160HullShadowVertex")
        let stencil=MTLDepthStencilDescriptor()
        stencil.depthCompareFunction = .lessEqual;stencil.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:stencil) else{throw Failure.metal}
        depth=state
    }
    func begin(_ command:MTLCommandBuffer,frame:NPRenderFrame)throws->(MTLRenderCommandEncoder,simd_float4x4){
        let m=NP1160SolarShadowLayout.matrix(sun:SIMD3(frame.sun_x,frame.sun_y,frame.sun_z),outerRadius:frame.shell_radius-15)
        let vp=simd_float4x4(columns:(SIMD4(m[0],m[1],m[2],m[3]),SIMD4(m[4],m[5],m[6],m[7]),
                                     SIMD4(m[8],m[9],m[10],m[11]),SIMD4(m[12],m[13],m[14],m[15])))
        let pass=MTLRenderPassDescriptor()
        pass.depthAttachment.texture=map
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.clearDepth=1
        pass.depthAttachment.storeAction = .store
        NP1160RenderPassProfiler.attach(pass,"shadow")
        guard let e=command.makeRenderCommandEncoder(descriptor:pass) else{throw Failure.metal}
        e.setDepthStencilState(depth);e.setCullMode(.none)
        return(e,vp)
    }
}
#endif

