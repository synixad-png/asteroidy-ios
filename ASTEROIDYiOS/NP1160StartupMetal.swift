#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Original current SPACE LAB, not the old W3 static splash. Owns only the
/// shared sky, one actual Vanguard hull, original logo and glyph atlas.
final class NP1160StartupMetal{
    enum Failure:Error{case source,metal}
    let sequence:NP1160NativeStartupSequence
    private let device:MTLDevice,sky:NP1160StartupSkyMetal,craft:SourceHomeVanguard431
    private let logo,prompt:MTLTexture,burn,promptPipe:MTLRenderPipelineState,digits:NP1160StartupDigitsMetal
    private var previousClock:Double?
    private var depth:MTLTexture?
    init(device:MTLDevice,queue:MTLCommandQueue,legacy:Bool=false)throws{
        self.device=device
        let seq=try NP1160NativeStartupSequence(legacy:legacy);sequence=seq
        sky=try NP1160StartupSkyMetal(device:device,sequence:seq)
        craft=try SourceHomeVanguard431(device:device,shipType:1,nativeSource:true,nativeQueue:queue,cinematicOnly:true)
        guard let library=device.makeDefaultLibrary(),let v=library.makeFunction(name:"np1160StartupBurnScreen"),let f=library.makeFunction(name:"np1160StartupFire")else{throw Failure.metal}
        let d=MTLRenderPipelineDescriptor();d.vertexFunction=v;d.fragmentFunction=f
        let a=d.colorAttachments[0]!;a.pixelFormat = .bgra8Unorm;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .sourceAlpha;a.destinationRGBBlendFactor = .oneMinusSourceAlpha;a.sourceAlphaBlendFactor = .sourceAlpha;a.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        burn=try device.makeRenderPipelineState(descriptor:d)
        d.fragmentFunction=library.makeFunction(name:"np1160StartupPromptFragment")
        a.sourceRGBBlendFactor = .one;a.sourceAlphaBlendFactor = .one
        promptPipe=try device.makeRenderPipelineState(descriptor:d)
        let ld=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:476,height:138,mipmapped:false);ld.storageMode = .shared;ld.usage = .shaderRead
        guard let l=device.makeTexture(descriptor:ld)else{throw Failure.metal}
        try NP1160NativeAssets.withBytes(.startupLogo){raw in
            guard raw.count==476*138*4,let p=raw.baseAddress else{throw Failure.source}
            l.replace(region:MTLRegionMake2D(0,0,476,138),mipmapLevel:0,withBytes:p,bytesPerRow:476*4)
        };logo=l
        let pd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:512,height:128,mipmapped:false);pd.storageMode = .shared;pd.usage = .shaderRead
        guard let p=device.makeTexture(descriptor:pd)else{throw Failure.metal}
        try NP1160NativeAssets.withBytes(.startupPrompt){raw in
            guard raw.count==512*128*4,let b=raw.baseAddress else{throw Failure.source}
            p.replace(region:MTLRegionMake2D(0,0,512,128),mipmapLevel:0,withBytes:b,bytesPerRow:512*4)
        };prompt=p
        digits=try NP1160StartupDigitsMetal(device:device,library:library)
    }
    func renderHandoff(_ command:MTLCommandBuffer,target:MTLTexture,dt:Double,seconds:Double)throws{
        let frame=try sequence.handoff(dt:dt,seconds:seconds,aspect:Double(target.width)/Double(target.height))
        try sky.render(command,flight:frame,target:target)
    }
    func render(_ command:MTLCommandBuffer,drawable:MTLTexture,frame:NP1160NativeStartupSequence.Frame,effects:Int32)throws{
        guard (0...4).contains(frame.stage)else{throw Failure.source}
        let width=drawable.width,height=drawable.height,aspect=Double(width)/Double(height)
        let dt=previousClock.map{max(0,frame.realClock-$0)} ?? 0;previousClock=frame.realClock
        sky.updateQuality(dt:dt,locked:frame.stage != 0)
        try sky.render(command,flight:frame.flight,target:drawable)
        if frame.escort || frame.stage==4{
            if depth?.width != width || depth?.height != height{
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:width,height:height,mipmapped:false);d.storageMode = .private;d.usage = .renderTarget
                depth=device.makeTexture(descriptor:d)
            }
            guard let depth else{throw Failure.metal}
            let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=drawable;pass.colorAttachments[0].loadAction = .load;pass.colorAttachments[0].storeAction = .store
            pass.depthAttachment.texture=depth;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .dontCare
            guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
            let fly=frame.stage==4,c=fly ? frame.flyPose:frame.flight.columns
            let model=simd_float4x4(columns:(c[0],c[1],c[2],c[3]))*(fly ? matrix_identity_float4x4:simd_float4x4(diagonal:SIMD4<Float>(1.62,1.62,1.62,1)))
            let lens=tan(frame.flight.fov*Double.pi/360),projection=NP1160FrameMatrices.projection(lens:SIMD2(Float(1/(lens*aspect)),Float(1/lens)),near:fly ? 0.035:1,far:fly ? 350:40)
            do{try craft.encodeStartupCraft(e,projection:projection,model:model,light:frame.flight.light,time:Float(frame.flight.time),power:fly ? frame.flyPower:frame.flight.power)}
            catch{e.endEncoding();throw error}
            e.endEncoding()
        }
        let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=drawable;pass.colorAttachments[0].loadAction = .load;pass.colorAttachments[0].storeAction = .store
        guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
        let rect=frame.rect
        // PC GL viewport is bottom-origin, and rounds each integer independently.
        let x=Double((rect.x*Float(width)/1280).rounded(.toNearestOrEven))
        let y=Double(((720-rect.y-rect.w)*Float(height)/720).rounded(.toNearestOrEven))
        let w=Double(max(1,(rect.z*Float(width)/1280).rounded(.toNearestOrEven)))
        let h=Double(max(1,(rect.w*Float(height)/720).rounded(.toNearestOrEven)))
        var u=frame.burn,keep=SIMD4<UInt32>(frame.keep ? 1:0,0,0,0)
        if frame.stage != 0 || frame.tenths>0{
            e.setViewport(MTLViewport(originX:x,originY:Double(height)-y-h,width:w,height:h,znear:0,zfar:1))
            e.setRenderPipelineState(burn);e.setFragmentBytes(&u,length:16,index:0);e.setFragmentBytes(&keep,length:16,index:1);e.setFragmentTexture(logo,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        }
        e.setViewport(MTLViewport(originX:0,originY:0,width:Double(width),height:Double(height),znear:0,zfar:1))
        if frame.stage==0{
            let units=frame.tenths,label=units>=1000 ? "100%":effects<9 ? "\(units/10)%":"\(units/10).\(units%10)%"
            digits.encode(e,text:label,left:rect.x,width:rect.z,outputWidth:width,outputHeight:height)
        }else if frame.stage==2{
            let age=Float(frame.rows[46]),q=max(0,min(1,age/0.45))
            let alpha=q*q*(3-2*q)*(0.71+0.29*Float(cos(Double(age)*Double.pi*2/2.6)))
            var factor=Float(Int(255*alpha))/255
            let title=frame.title
            e.setViewport(MTLViewport(originX:Double(512*Float(width)/1280),originY:Double((title.y+title.w)*Float(height)/720),width:Double(256*Float(width)/1280),height:Double(64*Float(height)/720),znear:0,zfar:1))
            e.setRenderPipelineState(promptPipe);e.setFragmentBytes(&factor,length:4,index:0);e.setFragmentTexture(prompt,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        }
        e.endEncoding()
    }
}
#endif
