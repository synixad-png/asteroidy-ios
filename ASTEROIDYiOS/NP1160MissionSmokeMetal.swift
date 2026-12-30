#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core
/// The source 16 New Home clouds, projected 24-point wake and swept plume.
/// Shared 640×360 gas target and the same exact depth-bilateral compositor.
/// Height texture read bilinearly in MSL so RG32F filtering is not a GPU feature requirement.
final class NP1160MissionSmokeMetal{
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{var inverseView:simd_float4x4;var eyeRadius,sun,settings,lens:SIMD4<Float>}
    private let volume,resolve:MTLRenderPipelineState
    private let ash,relief,target:MTLTexture
    init(device:MTLDevice,target:MTLTexture,sharedResolve:MTLRenderPipelineState)throws{
        guard target.width==640,target.height==360 else{throw Failure.malformed}
        self.target=target
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ fragment:String,blend:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:"np1160SolarQuad");d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat = .bgra8Unorm
            if blend{d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .one
                d.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha;d.colorAttachments[0].sourceAlphaBlendFactor = .one;d.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha}
            return try device.makeRenderPipelineState(descriptor:d)
        }
        volume=try pipeline("np1160SmokeVolume",blend:false);resolve=sharedResolve
        let ad=MTLTextureDescriptor();ad.textureType = .type3D;ad.pixelFormat = .r8Unorm;ad.width=160;ad.height=160;ad.depth=160;ad.storageMode = .shared;ad.usage = .shaderRead
        guard let a=device.makeTexture(descriptor:ad)else{throw Failure.metal};ash=a
        try NP1160NativeAssets.withBytes(.smokeCinder){raw in
            guard raw.count==160*160*160 else{throw Failure.malformed}
            a.replace(region:MTLRegionMake3D(0,0,0,160,160,160),mipmapLevel:0,slice:0,withBytes:raw.baseAddress!,bytesPerRow:160,bytesPerImage:160*160)
        }
        let rd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rg32Float,width:512,height:256,mipmapped:false);rd.storageMode = .shared;rd.usage = .shaderRead
        guard let r=device.makeTexture(descriptor:rd)else{throw Failure.metal};relief=r
        try NP1160NativeAssets.withBytes(.smokeRelief){raw in
            guard raw.count==512*256*8 else{throw Failure.malformed}
            r.replace(region:MTLRegionMake2D(0,0,512,256),mipmapLevel:0,withBytes:raw.baseAddress!,bytesPerRow:512*8)
        }
    }
    func encode(_ command:MTLCommandBuffer,scene:MTLTexture,depth:MTLTexture,frame:NPRenderFrame,matrices:NP1160FrameMatrices,core:NP1160NativeSession)throws{
        try core.withSmokeFrame{rows in
            guard rows.count==156 else{return}
            let inv=simd_inverse(matrices.view),eye=inv.columns.3
            var u=Uniforms(inverseView:inv,eyeRadius:SIMD4(eye.x,eye.y,eye.z,rows[2]),sun:SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0),
                settings:SIMD4(rows[0],rows[1],rows[3],0),lens:SIMD4(1/matrices.projection.columns.0.x,1/matrices.projection.columns.1.y,matrices.near,0))
            func encoder(_ texture:MTLTexture,_ load:MTLLoadAction)throws->MTLRenderCommandEncoder{
                let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=texture
                pass.colorAttachments[0].loadAction=load;pass.colorAttachments[0].storeAction = .store
                NP1160RenderPassProfiler.attach(pass,texture === target ? "smoke_volume":"smoke_composite")
            guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal};e.setCullMode(.none);return e
            }
            let e=try encoder(target,.dontCare);e.setRenderPipelineState(volume)
            e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
            e.setFragmentBytes(rows.baseAddress!.advanced(by:4),length:152*4,index:2)
            e.setFragmentTexture(depth,index:0);e.setFragmentTexture(ash,index:1);e.setFragmentTexture(relief,index:2)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
            let r=try encoder(scene,.load);r.setRenderPipelineState(resolve)
            var near=matrices.near;r.setFragmentBytes(&near,length:4,index:1)
            r.setFragmentTexture(target,index:0);r.setFragmentTexture(depth,index:1);r.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);r.endEncoding()
        }
    }
}
#endif

