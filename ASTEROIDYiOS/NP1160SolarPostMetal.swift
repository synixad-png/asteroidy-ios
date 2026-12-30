#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Original Sun overlay: sky-only, after background stars and before opaque terrain.
final class NP1160SunDiscMetal{
    enum Failure:Error{case metal}
    private struct Uniforms{var viewportSun,style,clockSize:SIMD4<Float>}
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    private var last:Float?,animation:Float=0
    init(device:MTLDevice,format:MTLPixelFormat = .bgra8Unorm)throws{
        let l=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:"np1160SolarQuad");d.fragmentFunction=l.makeFunction(name:"np1160SolarDisc")
        d.colorAttachments[0].pixelFormat = format;d.depthAttachmentPixelFormat = .depth32Float
        d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .one
        d.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        d.colorAttachments[0].sourceAlphaBlendFactor = .one;d.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .always;ds.isDepthWriteEnabled=false
        guard let depth=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};self.depth=depth
    }
    func advance(clock:Float,view:simd_float4x4,focal:SIMD2<Float>,sun:SIMD3<Float>){
        let s=view*SIMD4(sun.x,sun.y,sun.z,0),z = -s.z
        guard z*900>0.4 else{return}
        let uv=SIMD2<Float>(0.5+s.x*focal.x/(2*z),0.5+s.y*focal.y/(2*z))
        guard uv.x >= -280.0/1280.0,uv.x <= 1560.0/1280.0,uv.y >= -280.0/720.0,uv.y <= 1000.0/720.0 else{return}
        if let last,clock>=last{animation+=min(clock-last,0.065)*2.90}
        last=clock
    }
    func draw(_ e:MTLRenderCommandEncoder,view:simd_float4x4,focal:SIMD2<Float>,sun:SIMD3<Float>,clock:Float,width:Float,height:Float,cube:Bool=false){
        let s=view*SIMD4(sun.x,sun.y,sun.z,0),z = -s.z
        guard z*900>0.4 else{return}
        let uv=SIMD2<Float>(0.5+s.x*focal.x/(2*z),0.5+s.y*focal.y/(2*z))
        // The source uses its 1280×720 sky projection and unclamped guard.
        guard uv.x >= -280.0/1280.0,uv.x <= 1560.0/1280.0,uv.y >= -280.0/720.0,uv.y <= 1000.0/720.0 else{return}
        if !cube{advance(clock:clock,view:view,focal:focal,sun:sun)}
        var u=Uniforms(viewportSun:SIMD4(width,height,uv.x,uv.y),style:SIMD4(1.69,2.89,1.86,1),
            clockSize:SIMD4(animation,0.34*0.78*(cube ? 0.5:1),0,0))
        let radius=Int(ceil(max(2,0.097*u.clockSize.y*height*8)))
        let cx=Int((uv.x*width).rounded()),cy=Int(((1-uv.y)*height).rounded())
        let xmin=max(0,cx-radius),xmax=min(Int(width),cx+radius),ymin=max(0,cy-radius),ymax=min(Int(height),cy+radius)
        guard xmin<xmax,ymin<ymax else{return}
        e.setScissorRect(MTLScissorRect(x:xmin,y:ymin,width:xmax-xmin,height:ymax-ymin))
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        e.setScissorRect(MTLScissorRect(x:0,y:0,width:Int(width),height:Int(height)))
    }
}

/// One full-resolution scene depth and occlusion mask, one half-size packed
/// shafts/volume target, one depth-tested original grain batch. The current
/// diagnostic renderer is LDR; a future shared film HDR/compositor step is
/// still needed before claiming source pixel parity.
/// PC AllocatePostTargets103 + EndHubPost103: shared bloom passes, with exact target sizing and filter strides.
struct NP1160BloomFinish{var lensSun,settings:SIMD4<Float>}
final class NP1160FilmBloomMetal{
    enum Failure:Error{case metal}
    private let device:MTLDevice,format:MTLPixelFormat
    private let brightPipeline,blurPipeline:MTLRenderPipelineState
    private var bright,blur:MTLTexture?
    init(device:MTLDevice,format:MTLPixelFormat)throws{
        self.device=device;self.format=format
        let library=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ fragment:String)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=library.makeFunction(name:"np1160SolarQuad");d.fragmentFunction=library.makeFunction(name:fragment);d.colorAttachments[0].pixelFormat=format
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        brightPipeline=try pipeline("np1160FilmBright");blurPipeline=try pipeline("np1160FilmBlur")
    }
    func encode(_ command:MTLCommandBuffer,scene:MTLTexture,quality:Int32,enabled:Bool,hdr:Bool)throws->MTLTexture{
        let plan=NP1160BloomPolicy(width:scene.width,height:scene.height,quality:quality),w=plan.width,h=plan.height
        if bright?.width != w || bright?.height != h || blur == nil{
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:w,height:h,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
            guard let a=device.makeTexture(descriptor:d),let b=device.makeTexture(descriptor:d)else{throw Failure.metal};bright=a;blur=b
        }
        guard let bright,let blur else{throw Failure.metal}
        func target(_ texture:MTLTexture,clear:Bool=false)throws->MTLRenderCommandEncoder{
            let p=MTLRenderPassDescriptor();p.colorAttachments[0].texture=texture;p.colorAttachments[0].loadAction=clear ? .clear:.dontCare;p.colorAttachments[0].storeAction = .store
            if clear{p.colorAttachments[0].clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:0)}
            NP1160RenderPassProfiler.attach(p,"bloom")
            guard let e=command.makeRenderCommandEncoder(descriptor:p)else{throw Failure.metal};e.setCullMode(.none);return e
        }
        if !enabled{let e=try target(bright,clear:true);e.endEncoding();return bright}
        var u=NP1160BloomFinish(lensSun:.zero,settings:SIMD4(hdr ? 1:0,0,0,0))
        let br=try target(bright);br.npSetRenderPipelineState(brightPipeline);br.setFragmentBytes(&u,length:MemoryLayout<NP1160BloomFinish>.stride,index:2);br.setFragmentTexture(scene,index:0);br.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);br.endEncoding()
        func convolution(_ destination:MTLTexture,_ source:MTLTexture,_ step:SIMD2<Float>)throws{
            let e=try target(destination);e.npSetRenderPipelineState(blurPipeline);var d=step;e.setFragmentBytes(&d,length:8,index:1);e.setFragmentTexture(source,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
        }
        try convolution(blur,bright,plan.horizontal);try convolution(bright,blur,plan.vertical)
        if plan.wide{try convolution(blur,bright,plan.wideHorizontal);try convolution(bright,blur,plan.wideVertical)}
        return bright
    }
}

final class NP1160SolarPostMetal{
    enum Failure:Error{case metal}
    private struct Uniforms{
        var view,projection,shadowVP:simd_float4x4
        var resolutionSun,eyeTime,rightLens,upLens,forwardNear,sunRadius,postSwitches:SIMD4<Float>
    }
    private let device:MTLDevice,sceneFormat:MTLPixelFormat
    private let lensAtlas:MTLTexture
    private let bloom:NP1160FilmBloomMetal
    private let gas:NP1160MissionGasMetal
    private let smoke:NP1160MissionSmokeMetal?
    private let maskPipeline,shaftPipeline,dustPipeline,compositePipeline:MTLRenderPipelineState
    private let dustDepth:MTLDepthStencilState
    private var scene,depth,mask,shaft:MTLTexture?
    private var bearing=SIMD2<Float>(1,0)
    init(device:MTLDevice,mission:Int32)throws{
        self.device=device
        let format=NP1160SceneFormat.main(mission);sceneFormat=format
        let gasPass=try NP1160MissionGasMetal(device:device,mission:mission);gas=gasPass
        smoke=(1...4).contains(mission) ? try NP1160MissionSmokeMetal(device:device,target:gasPass.volumeTarget,sharedResolve:gasPass.resolvePipeline):nil
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ fragment:String,dust:Bool=false,depth:Bool=false,format:MTLPixelFormat = .bgra8Unorm)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:vertex);d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat = format
            if depth{d.depthAttachmentPixelFormat = .depth32Float}
            if dust{d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .one;d.colorAttachments[0].destinationRGBBlendFactor = .one;d.colorAttachments[0].sourceAlphaBlendFactor = .one;d.colorAttachments[0].destinationAlphaBlendFactor = .one}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        maskPipeline=try pipeline("np1160SolarQuad","np1160SolarMask")
        shaftPipeline=try pipeline("np1160SolarQuad","np1160SolarShaft")
        dustPipeline=try pipeline("np1160DustPointVertex","np1160DustPointFragment",dust:true,depth:true,format:format)
        bloom=try NP1160FilmBloomMetal(device:device,format:format)
        let atlasDesc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:384,height:128,mipmapped:false);atlasDesc.storageMode = .shared;atlasDesc.usage = .shaderRead
        guard let atlas=device.makeTexture(descriptor:atlasDesc)else{throw Failure.metal}
        try NP1160NativeAssets.withBytes(.lensAtlas){raw in
            guard raw.count==384*128*4 else{throw Failure.metal}
            atlas.replace(region:MTLRegionMake2D(0,0,384,128),mipmapLevel:0,withBytes:raw.baseAddress!,bytesPerRow:384*4)
        }
        lensAtlas=atlas
        compositePipeline=try pipeline("np1160SolarQuad","np1160SolarComposite")
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=false
        guard let dd=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};dustDepth=dd
    }
    func scenePass(width:Int,height:Int)throws->MTLRenderPassDescriptor{
        if scene?.width != width || scene?.height != height{
            func tex(_ format:MTLPixelFormat,_ w:Int,_ h:Int)throws->MTLTexture{
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:w,height:h,mipmapped:false)
                d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
                guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal};return t
            }
            scene=try tex(sceneFormat,width,height);depth=try tex(.depth32Float,width,height)
            mask=try tex(.bgra8Unorm,width,height);shaft=try tex(.bgra8Unorm,max(1,(width+1)/2),max(1,(height+1)/2))
        }
        let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=scene;pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor=MTLClearColor(red:0.012,green:0.021,blue:0.04,alpha:1);pass.colorAttachments[0].storeAction = .store
        pass.depthAttachment.texture=depth;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .store
        return pass
    }
    func encode(_ command:MTLCommandBuffer,drawable:MTLTexture,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                shadow:NP1160HomeTerrainMetal.Shadow,core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568,allowGas:Bool=true,portalWarp:((MTLTexture,MTLTexture)throws->Void)?=nil)throws{
        guard let scene,let depth,let mask,let shaft else{throw Failure.metal}
        let view=matrices.view,proj=matrices.projection
        let sun=view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0)
        let dir=SIMD2(sun.x,sun.y),z = -sun.z,transverse=simd_length(dir)
        if transverse>0.0001{bearing=dir/transverse}
        var p=dir/max(0.06,z),r=simd_length(p)
        if z<=0 && r<0.94{p=bearing*0.94;r=0.94}
        if r>0.94{p*=0.94/r}
        let uv=SIMD2<Float>(0.5+p.x*proj.columns.0.x*0.5,0.5-p.y*proj.columns.1.y*0.5)
        var eye=simd_inverse(view).columns.3;eye.w=frame.clock
        let c0=view.columns.0,c1=view.columns.1,c2=view.columns.2
        let spaceEffects=try core.settings(.choice,id:11)>0
        let sunRays=try core.settings(.choice,id:13)>0
        let nebula=try core.settings(.choice,id:12)>0,stellarMotion=try core.settings(.choice,id:191)>0
        let gasMotion=try core.settings(.choice,id:3)>0 && stellarMotion
        let bloomOn=try core.settings(.choice,id:19)>0
        let bloomStrength=Float(try core.settings(.raw,id:21))/100*2.35*0.88
        var u=Uniforms(view:view,projection:proj,shadowVP:shadow.viewProjection,resolutionSun:SIMD4(Float(scene.width),Float(scene.height),uv.x,uv.y),
            eyeTime:eye,rightLens:SIMD4(c0.x,c1.x,c2.x,1/proj.columns.0.x),upLens:SIMD4(c0.y,c1.y,c2.y,1/proj.columns.1.y),
            forwardNear:SIMD4(-c0.z,-c1.z,-c2.z,matrices.near),sunRadius:SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,(frame.shell_radius-15)*0.96),postSwitches:SIMD4(spaceEffects ? 1:0,sunRays ? 1:0,0,0))
        func target(_ texture:MTLTexture,load:MTLLoadAction = .dontCare,withDepth:Bool=false)throws->MTLRenderCommandEncoder{
            let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=texture
            pass.colorAttachments[0].loadAction=load;pass.colorAttachments[0].storeAction = .store
            if load == .clear{pass.colorAttachments[0].clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:0)}
            if withDepth{pass.depthAttachment.texture=depth;pass.depthAttachment.loadAction = .load;pass.depthAttachment.storeAction = .store}
            NP1160RenderPassProfiler.attach(pass,texture === mask ? "solar_mask":texture === shaft ? "sun_shafts":texture === scene ? "dust":"composite")
            guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal};e.setCullMode(.none);return e
        }
        try smoke?.encode(command,scene:scene,depth:depth,frame:frame,matrices:matrices,core:core)
        if allowGas && nebula{try gas.encode(command,scene:scene,depth:depth,scratch:mask,frame:frame,matrices:matrices,motion:gasMotion)}
        try portalWarp?(scene,depth)
        if sunRays{
        let me=try target(mask);me.npSetRenderPipelineState(maskPipeline);me.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        me.setFragmentTexture(depth,index:0);me.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);me.endEncoding()
        let se=try target(shaft);se.npSetRenderPipelineState(shaftPipeline);se.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        se.setFragmentTexture(mask,index:0);se.setFragmentTexture(depth,index:1);se.setFragmentTexture(shadow.map,index:2)
        se.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);se.endEncoding()
        }else{let cleared=try target(shaft,load:.clear);cleared.endEncoding()}
        if sunRays && spaceEffects{try core.withDustFrame{rows in
            guard !rows.isEmpty else{return}
            guard let buffer=arena.upload(rows,as:.cosmicDust)else{throw Failure.metal}
            let e=try target(scene,load:.load,withDepth:true)
            e.npSetRenderPipelineState(dustPipeline);e.setDepthStencilState(dustDepth)
            e.setVertexBuffer(buffer,offset:0,index:0);e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
            e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentTexture(shaft,index:0)
            e.drawPrimitives(type:.point,vertexStart:0,vertexCount:rows.count/9);e.endEncoding()
        }
        }
        // Source lens uses actual unclamped sun UV, unlike shaft anchor.
        let actual=SIMD2<Float>(0.5+dir.x*proj.columns.0.x/(2*max(z,0.00001)),0.5+dir.y*proj.columns.1.y/(2*max(z,0.00001)))
        let lensVisible=z*900>0.4 && actual.x>=0 && actual.x<=1 && actual.y>=0 && actual.y<=1
        let campaign=try core.campaignState()
        var finish=NP1160BloomFinish(lensSun:SIMD4(actual.x,actual.y,0.097*0.34*0.78,Float(scene.width)/Float(scene.height)),
                          settings:SIMD4(sceneFormat == .rgba16Float ? 1:0,bloomOn ? bloomStrength:0,campaign.wheel_focus,lensVisible ? 1:0))
        let quality=try core.settings(.choice,id:23)
        let bright=try bloom.encode(command,scene:scene,quality:quality,enabled:bloomOn,hdr:sceneFormat == .rgba16Float)
        let e=try target(drawable);e.npSetRenderPipelineState(compositePipeline);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentTexture(scene,index:0);e.setFragmentTexture(depth,index:1);e.setFragmentTexture(shaft,index:2)
        e.setFragmentBytes(&finish,length:MemoryLayout<NP1160BloomFinish>.stride,index:2);e.setFragmentTexture(bright,index:3);e.setFragmentTexture(lensAtlas,index:4)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
    }
}
#endif

