#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core
/// The original source victory-flight frame with the same physical viewport,
/// same sky resources and authored hull, and original 2x GPU source overlay.
final class NP1160FinaleMetal{
    enum Failure:Error{case source,metal}
    private let device:MTLDevice,sky:NP1160StartupSkyMetal,flight:NP1160NativeStartupFlight
    private let overlay,present:MTLRenderPipelineState
    private var color,depth,atlas:MTLTexture?
    private var atlasId:Int32 = -1
    private var previous:Double?
    private(set) var selection:UInt32=1
    init(device:MTLDevice,previousSky:NP1160StartupSkyMetal?)throws{
        self.device=device
        let native=try NP1160NativeStartupFlight(finale:true,seed:previousSky?.lastSeed ?? [0,0,0,0])
        flight=native
        sky=try previousSky ?? NP1160StartupSkyMetal(device:device,flight:native)
        guard let library=device.makeDefaultLibrary(),let v=library.makeFunction(name:"np1160FinaleScreen")else{throw Failure.metal}
        func pipeline(_ name:String,_ blend:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=v;d.fragmentFunction=library.makeFunction(name:name);d.colorAttachments[0].pixelFormat = .bgra8Unorm
            if blend{let a=d.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .one;a.destinationRGBBlendFactor = .oneMinusSourceAlpha;a.sourceAlphaBlendFactor = .one;a.destinationAlphaBlendFactor = .oneMinusSourceAlpha}
            return try device.makeRenderPipelineState(descriptor:d)
        }
        overlay=try pipeline("np1160FinaleOverlay",true);present=try pipeline("np1160FinalePresent",false)
    }
    func select(_ id:Int32){if id==0||id==1{selection=UInt32(id)}}
    private func prepare(_ fit:NP1160FinaleLayout,language:Int32)throws{
        if color?.width != fit.width || color?.height != fit.height{
            func make(_ format:MTLPixelFormat)throws->MTLTexture{let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:fit.width,height:fit.height,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget];guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal};return t}
            color=try make(.bgra8Unorm);depth=try make(.depth32Float)
        }
        let id=NP1160FinaleLayout.atlasLanguage(language)
        if atlasId != id{
            guard let source=NP1160NativeAssets.Source(rawValue:id)else{throw Failure.source}
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:2560,height:512,mipmapped:false);d.storageMode = .shared;d.usage = .shaderRead
            guard let tex=device.makeTexture(descriptor:d)else{throw Failure.metal}
            try NP1160NativeAssets.withBytes(source){raw in
                guard raw.count==2560*512*4,let p=raw.baseAddress else{throw Failure.source}
                tex.replace(region:MTLRegionMake2D(0,0,2560,512),mipmapLevel:0,withBytes:p,bytesPerRow:2560*4)
            }
            atlas=tex;atlasId=id
        }
    }
    func render(_ command:MTLCommandBuffer,drawable:MTLTexture,craft:SourceHomeVanguard431,
                state:NPRenderFrame,secondOffset:Float,language:Int32,black:Float,now:Double)throws{
        let fit=NP1160FinaleLayout(width:drawable.width,height:drawable.height);try prepare(fit,language:language)
        guard let color,let depth,let atlas,Int(state.ship_type)==craft.shipType else{throw Failure.source}
        let dt=previous.map{max(0,now-$0)} ?? 0;previous=now
        let aspect=Double(fit.width)/Double(fit.height),f=try flight.frame(dt:dt,aspect:aspect)
        try sky.render(command,flight:f,target:color)
        let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=color;pass.colorAttachments[0].loadAction = .load;pass.colorAttachments[0].storeAction = .store
        pass.depthAttachment.texture=depth;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.storeAction = .dontCare;pass.depthAttachment.clearDepth=1
        guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
        let c=f.columns,pose=simd_float4x4(columns:(c[0],c[1],c[2],c[3]))
        let scale=simd_float4x4(diagonal:SIMD4<Float>(1.62,1.62,1.62,1)),tanF=tan(f.fov*Double.pi/360)
        let projection=NP1160FrameMatrices.projection(lens:SIMD2(Float(1/(tanF*aspect)),Float(1/tanF)),near:1,far:40)
        do{try craft.encodeStartupCraft(e,projection:projection,model:pose*scale,light:f.light,time:Float(f.time),power:f.power)
            if secondOffset>0{
                var local=matrix_identity_float4x4;local.columns.3.x=secondOffset
                try craft.encodeStartupCraft(e,projection:projection,model:pose*scale*local,light:f.light,time:Float(f.time),power:f.power)
            }
        }catch{e.endEncoding();throw error}
        e.endEncoding()
        let ui=MTLRenderPassDescriptor();ui.colorAttachments[0].texture=color;ui.colorAttachments[0].loadAction = .load;ui.colorAttachments[0].storeAction = .store
        guard let u=command.makeRenderCommandEncoder(descriptor:ui)else{throw Failure.metal}
        var selected=selection;u.setRenderPipelineState(overlay);u.setFragmentBytes(&selected,length:4,index:0);u.setFragmentTexture(atlas,index:0);u.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);u.endEncoding()
        let display=MTLRenderPassDescriptor();display.colorAttachments[0].texture=drawable;display.colorAttachments[0].loadAction = .clear;display.colorAttachments[0].clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:1);display.colorAttachments[0].storeAction = .store
        guard let out=command.makeRenderCommandEncoder(descriptor:display)else{throw Failure.metal}
        var fade=(max(0,min(1,black))*255).rounded(.toNearestOrEven)/255
        out.setViewport(MTLViewport(originX:Double(fit.x),originY:Double(fit.y),width:Double(fit.width),height:Double(fit.height),znear:0,zfar:1));out.setRenderPipelineState(present);out.setFragmentTexture(color,index:0);out.setFragmentBytes(&fade,length:4,index:0);out.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);out.endEncoding()
    }
}
#endif
