#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core
/// Source 48s periodic gas with exact 3D noise and seven original palettes.
/// Reuses current depth, existing scene target and scratch for prewarm.
final class NP1160MissionGasMetal{
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{var inverseView:simd_float4x4;var eyeRadius,sunTime,shipPresence,settings,lens:SIMD4<Float>}
    private let volume,resolveWarm:MTLRenderPipelineState
    let resolvePipeline:MTLRenderPipelineState
    private let noise,target:MTLTexture
    var volumeTarget:MTLTexture{target}
    private let compact:Bool
    private var warmed=false,lastWidth=0,lastHeight=0
    init(device:MTLDevice,mission:Int32)throws{
        compact=(9...12).contains(mission)
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ fragment:String,blend:Bool,format:MTLPixelFormat = .bgra8Unorm)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:"np1160SolarQuad");d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat = format
            if blend{d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .one
                d.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha;d.colorAttachments[0].sourceAlphaBlendFactor = .one;d.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha}
            return try device.makeRenderPipelineState(descriptor:d)
        }
        volume=try pipeline("np1160GasVolume",blend:false)
        let main=NP1160SceneFormat.main(mission)
        let activeResolve=try pipeline("np1160GasResolve",blend:true,format:main);resolvePipeline=activeResolve
        resolveWarm=main == .bgra8Unorm ? activeResolve:try pipeline("np1160GasResolve",blend:true)
        let d=MTLTextureDescriptor();d.textureType = .type3D;d.pixelFormat = .rgba8Unorm;d.width=64;d.height=64;d.depth=64;d.storageMode = .shared;d.usage = .shaderRead
        guard let n=device.makeTexture(descriptor:d)else{throw Failure.metal};noise=n
        try NP1160NativeAssets.withBytes(.gasNoise){raw in
            guard raw.count==64*64*64*4 else{throw Failure.malformed}
            n.replace(region:MTLRegionMake3D(0,0,0,64,64,64),mipmapLevel:0,slice:0,withBytes:raw.baseAddress!,bytesPerRow:64*4,bytesPerImage:64*64*4)
        }
        let gd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:compact ? 480:640,height:compact ? 270:360,mipmapped:false)
        gd.storageMode = .private;gd.usage=[.shaderRead,.renderTarget]
        guard let t=device.makeTexture(descriptor:gd)else{throw Failure.metal};target=t
    }
    func encode(_ command:MTLCommandBuffer,scene:MTLTexture,depth:MTLTexture,scratch:MTLTexture,frame:NPRenderFrame,matrices:NP1160FrameMatrices,motion:Bool=true)throws{
        let p=NP1160GasTiming.presence(frame.clock)
        let warm=(!warmed || lastWidth != scene.width || lastHeight != scene.height) && p<=0
        guard p>0 || warm else{return}
        if warm{warmed=true;lastWidth=scene.width;lastHeight=scene.height}
        let inv=simd_inverse(matrices.view),eye=inv.columns.3,center=SIMD4(frame.pilot12,frame.pilot13,frame.pilot14,1)
        let outer=frame.shell_radius-15,ship=simd_normalize(SIMD3(center.x,center.y,center.z))*(frame.shell_radius/144.19674)
        var u=Uniforms(inverseView:inv,eyeRadius:SIMD4(eye.x,eye.y,eye.z,outer),
            sunTime:SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,NP1160GasTiming.shaderClock(frame.clock,motion:motion,warm:warm)),
            shipPresence:SIMD4(ship.x,ship.y,ship.z,warm ? 0.125:p),
            settings:SIMD4(NP1160GasTiming.shaderTravel(frame.clock,motion:motion,warm:warm),Float(min(6,(frame.level-1)/4)),compact ? 1:0,0),
            lens:SIMD4(1/matrices.projection.columns.0.x,1/matrices.projection.columns.1.y,matrices.near,0))
        func encoder(_ texture:MTLTexture,_ load:MTLLoadAction)throws->MTLRenderCommandEncoder{
            let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=texture
            pass.colorAttachments[0].loadAction=load;pass.colorAttachments[0].storeAction = .store
            NP1160RenderPassProfiler.attach(pass,texture === target ? "gas_volume":"gas_composite")
            guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal};e.setCullMode(.none);return e
        }
        let e=try encoder(target,.dontCare);e.setRenderPipelineState(volume)
        e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentTexture(depth,index:0);e.setFragmentTexture(noise,index:1)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
        let r=try encoder(warm ? scratch:scene,warm ? .clear:.load);r.setRenderPipelineState(warm ? resolveWarm:resolvePipeline)
        r.setFragmentTexture(target,index:0);r.setFragmentTexture(depth,index:1)
        r.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);r.endEncoding()
    }
}
#endif

