#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// The current PC hull material bake and nozzle radiance in the existing ship
/// renderer. GPU maps are baked once from the original three assets.
final class NP1160PilotMetal {
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{var mv,mvp:simd_float4x4;var sun,powerBoostScaleHit,e1,e2:SIMD4<Float>}
    private struct GlowUniforms{var mv,projection:simd_float4x4;var engine0,engine1,scalePower:SIMD4<Float>}
    let rock:MTLTexture
    private let lava,paint,relief:MTLTexture
    private let mainHull,mainGlow:MTLRenderPipelineState
    private let mirrorHull,mirrorGlow:MTLRenderPipelineState?
    private let depth,noWrite:MTLDepthStencilState
    private let e0,e1:SIMD4<Float>,filmScale:Float
    init(device:MTLDevice,queue:MTLCommandQueue,base:MTLTexture,ship:Int,mesh:SourceBakedShipMesh,reflection:Bool,format:MTLPixelFormat = .bgra8Unorm)throws{
        let l=try device.makeDefaultLibrary(bundle:.main)
        let loader=MTKTextureLoader(device:device)
        let opts:[MTKTextureLoader.Option:Any]=[.SRGB:false,.generateMipmaps:true,.origin:MTKTextureLoader.Origin.topLeft]
        rock=try NP1160TextureLoader.load(device,NP1160NativeAssets.ownedData(.filmRock),opts,label:"pilot filmRock")
        lava=try NP1160TextureLoader.load(device,NP1160NativeAssets.ownedData(.filmLava),opts,label:"pilot filmLava")
        let norm,rough:MTLTexture
        if ship==1{
            norm=try NP1160TextureLoader.load(device,NP1160NativeAssets.ownedData(.vanguardNormal),opts,label:"pilot vanguardNormal")
            rough=try NP1160TextureLoader.load(device,NP1160NativeAssets.ownedData(.vanguardRough),opts,label:"pilot vanguardRough")
        }else{
            let bytes=try NP1160NativeAssets.ownedData(ship==0 ? .kestrelPbr:.bastionPbr)
            guard bytes.count==8+1024*1024*4,
                  bytes.prefix(8)==Data([0,4,0,0,0,4,0,0]) else{throw Failure.malformed}
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:1024,height:1024,mipmapped:false)
            d.storageMode = .shared;d.usage = .shaderRead
            guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal}
            bytes.withUnsafeBytes{t.replace(region:MTLRegionMake2D(0,0,1024,1024),mipmapLevel:0,withBytes:$0.baseAddress!.advanced(by:8),bytesPerRow:4096)}
            norm=t;rough=t
        }
        let gd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r8Unorm,width:1024,height:1024,mipmapped:false)
        gd.storageMode = .shared;gd.usage = .shaderRead
        guard let grain=device.makeTexture(descriptor:gd) else{throw Failure.metal}
        try NP1160NativeAssets.withBytes(.homeGrain){bytes in
            guard bytes.count==1024*1024*3 else{throw Failure.malformed}
            var channel=[UInt8](repeating:0,count:1024*1024)
            for i in channel.indices{channel[i]=bytes[i*3]}
            channel.withUnsafeBytes{grain.replace(region:MTLRegionMake2D(0,0,1024,1024),mipmapLevel:0,withBytes:$0.baseAddress!,bytesPerRow:1024)}
        }
        let size=ship==1 ? 2048:1024
        let td=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:size,height:size,mipmapped:true)
        td.storageMode = .private;td.usage=[.shaderRead,.renderTarget]
        guard let paint=device.makeTexture(descriptor:td),let relief=device.makeTexture(descriptor:td) else{throw Failure.metal}
        self.paint=paint;self.relief=relief
        let bd=MTLRenderPipelineDescriptor()
        bd.vertexFunction=l.makeFunction(name:"np1160HomeBakeVertex")
        bd.fragmentFunction=l.makeFunction(name:"np1160PilotBakeFragment")
        bd.colorAttachments[0].pixelFormat = .rgba8Unorm;bd.colorAttachments[1].pixelFormat = .rgba8Unorm
        let b=try device.npMakeRenderPipelineState(descriptor:bd)
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=paint;pass.colorAttachments[1].texture=relief
        for i in 0...1{pass.colorAttachments[i].loadAction = .dontCare;pass.colorAttachments[i].storeAction = .store}
        guard let cb=queue.makeCommandBuffer(),let e=cb.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
        e.npSetRenderPipelineState(b)
        var packed:Int32=ship==1 ? 0:1;e.setFragmentBytes(&packed,length:4,index:1)
        e.setFragmentTexture(base,index:0);e.setFragmentTexture(norm,index:1);e.setFragmentTexture(rough,index:2);e.setFragmentTexture(grain,index:3)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
        guard let blit=cb.makeBlitCommandEncoder()else{throw Failure.metal}
        blit.generateMipmaps(for:paint);blit.generateMipmaps(for:relief);blit.endEncoding()
        cb.commit();cb.waitUntilCompleted()
        guard cb.status == .completed else{throw Failure.metal}
        func pipeline(_ vertex:String,_ fragment:String,_ ref:Bool,_ glow:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:vertex);d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat = ref ? .bgra8Unorm:format
            d.depthAttachmentPixelFormat = ref ? .depth32Float_stencil8:.depth32Float
            if ref{d.stencilAttachmentPixelFormat = .depth32Float_stencil8}
            if glow{
                d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .one
                d.colorAttachments[0].destinationRGBBlendFactor = .one;d.colorAttachments[0].writeMask = [.red,.green,.blue]
            }
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        mainHull=try pipeline("np1160PilotVertex","np1160PilotFragment",false,false)
        mainGlow=try pipeline("np1160PilotGlowVertex","np1160PilotGlowFragment",false,true)
        mirrorHull=reflection ? try pipeline("np1160PilotVertex","np1160PilotFragment",true,false):nil
        mirrorGlow=reflection ? try pipeline("np1160PilotGlowVertex","np1160PilotGlowFragment",true,true):nil
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let dd=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};depth=dd
        ds.isDepthWriteEnabled=false;guard let nd=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};noWrite=nd
        guard mesh.engines.count==2 else{throw Failure.malformed}
        e0=SIMD4(mesh.engines[0].x,mesh.engines[0].y,mesh.engines[0].z,1)
        e1=SIMD4(mesh.engines[1].x,mesh.engines[1].y,mesh.engines[1].z,1)
        let extent:Float=mesh.vertices.withUnsafeBytes{raw in
            let floats=raw.bindMemory(to:Float.self);var result:Float=0
            for i in stride(from:0,to:floats.count,by:12){result=max(result,abs(floats[i]))}
            return result
        }
        filmScale=2.15/max(0.12,extent)
    }
    func hull(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,mesh:MTLBuffer,count:Int,refDepth:MTLDepthStencilState?=nil){
        guard let p=refDepth==nil ? mainHull:mirrorHull else{return}
        let mv=matrices.view*matrices.pilot,scale=simd_length(SIMD3(mv.columns.0.x,mv.columns.0.y,mv.columns.0.z))
        let power=frame.pilot_flame_power
        var u=Uniforms(mv:mv,mvp:matrices.projection*mv,sun:matrices.view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0),
            powerBoostScaleHit:SIMD4(max(0,min(1,power)),max(0,min(1.4,power-1)),filmScale/max(0.000001,scale),0),e1:mv*e0,e2:mv*e1)
        e.npSetRenderPipelineState(p);e.setDepthStencilState(refDepth ?? depth);e.setCullMode(.none)
        e.setVertexBuffer(mesh,offset:0,index:0);e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentTexture(paint,index:0);e.setFragmentTexture(relief,index:1);e.setFragmentTexture(rock,index:2);e.setFragmentTexture(lava,index:3)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count)
    }
    func glow(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,refDepth:MTLDepthStencilState?=nil){
        guard let p=refDepth==nil ? mainGlow:mirrorGlow else{return}
        let mv=matrices.view*matrices.pilot,scale=simd_length(SIMD3(mv.columns.0.x,mv.columns.0.y,mv.columns.0.z))/filmScale
        guard scale.isFinite,scale>0 else{return}
        var u=GlowUniforms(mv:mv,projection:matrices.projection,engine0:e0,engine1:e1,scalePower:SIMD4(scale,max(0.50,min(1.05,frame.pilot_flame_power*0.66)),0,0))
        e.npSetRenderPipelineState(p);e.setDepthStencilState(refDepth ?? noWrite);e.setCullMode(.none)
        e.setVertexBytes(&u,length:MemoryLayout<GlowUniforms>.stride,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:12)
    }
}
#endif
