#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import MetalKit
import simd
import NP1160Core

/// NP1100 mission panorama and NP1035 star VBO, both derived directly from
/// the original source resource bank. Same sky is rendered into MIRROR's
/// directional cube; no painted environment or second star generator.
final class NP1160FilmSkyMetal {
    enum Failure:Error {case malformed,metal}
    struct Environment {
        let panorama:MTLTexture
        let cube:MTLTexture
        let objects:MTLTexture
        let mirrorReady:Bool
        let objectsReady:Bool
        let cargoEnvironment,cargoBrdf:MTLTexture
        var modernGalaxy:Bool=true
    }
    struct SourceSettings: Equatable {
        var modern:Bool=true,density:Int=100,core:Float=155,haze:Float=155,color:Float=115,sizeMix:Float=180,motion:Bool=true,nebula:Bool=true,glow:Bool=true,animated:Bool=true
        init(){}
        init(core session:NP1160NativeSession)throws{
            modern=try session.settings(.choice,id:185)>0
            density=20+Int(try session.settings(.choice,id:186))*5
            core=15+Float(try session.settings(.choice,id:187))*5
            haze=Float(try session.settings(.choice,id:188))*5
            color=40+Float(try session.settings(.choice,id:189))*5
            sizeMix=Float(try session.settings(.choice,id:190))*5
            motion=try session.settings(.choice,id:191)>0
            nebula=try session.settings(.choice,id:12)>0
            glow=try session.settings(.choice,id:2)>0
        }
    }
    private var lastSourceSettings:SourceSettings?
    private struct Uniforms {
        var inverseView,view:simd_float4x4
        var focalMotion,settings,starExposure:SIMD4<Float>
    }
    let panorama:MTLTexture
    private let starBuffer:MTLBuffer
    private let backdrop,stars:MTLRenderPipelineState
    private let legacy:NP1160LegacySkyMetal
    private let depth:MTLDepthStencilState
    private let device:MTLDevice
    let disc:NP1160SunDiscMetal
    private let emptyCube,emptyObjects:MTLTexture
    private let cargoEnvironment,cargoBrdf:MTLTexture
    private var mirrorCube:MTLTexture?,mirrorDepth:MTLTexture?
    private var cubeReady=false,face=0,lastTime:Float = -.infinity

    init(device:MTLDevice,queue:MTLCommandQueue,format:MTLPixelFormat = .bgra8Unorm)throws{
        self.device=device;legacy=try NP1160LegacySkyMetal(device:device,format:format);disc=try NP1160SunDiscMetal(device:device,format:format)
        let library=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ fragment:String,additive:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=library.makeFunction(name:vertex)
            d.fragmentFunction=library.makeFunction(name:fragment)
            guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
            d.colorAttachments[0].pixelFormat = format
            d.depthAttachmentPixelFormat = .depth32Float
            if additive{
                d.colorAttachments[0].isBlendingEnabled=true
                d.colorAttachments[0].sourceRGBBlendFactor = .one
                d.colorAttachments[0].destinationRGBBlendFactor = .one
                d.colorAttachments[0].sourceAlphaBlendFactor = .one
                d.colorAttachments[0].destinationAlphaBlendFactor = .one
            }
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        backdrop=try pipeline("np1160FilmSkyVertex","np1160FilmSkyFragment",additive:false)
        stars=try pipeline("np1160MissionStarVertex","np1160MissionStarFragment",additive:true)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .always;ds.isDepthWriteEnabled=false
        guard let d=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal}
        depth=d
        let texDesc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:3072,height:768,mipmapped:true)
        texDesc.storageMode = .shared;texDesc.usage = .shaderRead
        guard let tex=device.makeTexture(descriptor:texDesc) else{throw Failure.metal};panorama=tex
        try NP1160NativeAssets.withData(.filmPanorama){data in
            guard data.count==3072*768*3,
                  SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined()=="1108602b8b33fcad1c11fcf896d0ce8d549d0f6885fea1b2d55c553c35db0df6" else{throw Failure.malformed}
            var rgba=[UInt8](repeating:255,count:3072*768*4)
            data.withUnsafeBytes{ (raw:UnsafeRawBufferPointer) in
                for i in 0..<3072*768{rgba[i*4]=raw[i*3];rgba[i*4+1]=raw[i*3+1];rgba[i*4+2]=raw[i*3+2]}
            }
            rgba.withUnsafeBytes{r in
                tex.replace(region:MTLRegionMake2D(0,0,3072,768),mipmapLevel:0,withBytes:r.baseAddress!,bytesPerRow:3072*4)
            }
        }
        guard let command=queue.makeCommandBuffer(),let blit=command.makeBlitCommandEncoder() else{throw Failure.metal}
        blit.generateMipmaps(for:tex);blit.endEncoding();command.commit()
        // Queue ordering guarantees all samples occur after mip generation.
        starBuffer=try NP1160NativeAssets.withData(.missionStars){data in
            guard data.count==24000*40,
                  SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined()=="cb8553df53f62d3574346d810732dc31fafad2a0e0396e88ac97f7d97e119d4c",
                  let b=data.withUnsafeBytes({device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:[])}) else{throw Failure.malformed}
            return b
        }
        // Valid bound resources for the non-MIRROR shader paths (never sampled).
        let cd=MTLTextureDescriptor.textureCubeDescriptor(pixelFormat:.bgra8Unorm,size:1,mipmapped:false)
        cd.storageMode = .shared;cd.usage = .shaderRead
        let od=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:1,height:1,mipmapped:false)
        od.storageMode = .shared;od.usage = .shaderRead
        guard let ec=device.makeTexture(descriptor:cd),let eo=device.makeTexture(descriptor:od) else{throw Failure.metal}
        var pixel:UInt32=0
        for slice in 0..<6 {ec.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,slice:slice,withBytes:&pixel,bytesPerRow:4,bytesPerImage:4)}
        eo.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,withBytes:&pixel,bytesPerRow:4)
        emptyCube=ec;emptyObjects=eo
        cargoEnvironment=try Self.cargoTexture(device:device,.cargoEnvironment,width:256,height:768,digest:"ac6e18474dbb64909fcc8ab18753e74104bb02d9bd05d7846c00b7721ce75c7a")
        cargoBrdf=try Self.cargoTexture(device:device,.cargoBrdf,width:128,height:128,digest:"fee5b8c4aa3acca9e491433790e902be1028b541143868437fcbd14d631bb782")

    }
    static func cargoTexture(device:MTLDevice,_ source:NP1160NativeAssets.Source,width:Int,height:Int,digest:String)throws->MTLTexture{
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:width,height:height,mipmapped:false)
            d.storageMode = .shared;d.usage = .shaderRead
            guard let t=device.makeTexture(descriptor:d) else{throw Failure.metal}
            try NP1160NativeAssets.withBytes(source){bytes in
                guard bytes.count==width*height*4,SHA256.hash(data:Data(bytes)).map({String(format:"%02x",$0)}).joined()==digest else{throw Failure.malformed}
                t.replace(region:MTLRegionMake2D(0,0,width,height),mipmapLevel:0,withBytes:bytes.baseAddress!,bytesPerRow:width*4)
            }
            return t
        }
    func environment(objects:MTLTexture?=nil,modernGalaxy:Bool=true)->Environment{
        Environment(panorama:panorama,cube:mirrorCube ?? emptyCube,objects:objects ?? emptyObjects,
                    mirrorReady:cubeReady,objectsReady:objects != nil,cargoEnvironment:cargoEnvironment,cargoBrdf:cargoBrdf,modernGalaxy:modernGalaxy)
    }
    func draw(_ encoder:MTLRenderCommandEncoder,view:simd_float4x4,focal:SIMD2<Float>,time:Float,height:Float,source:SourceSettings=SourceSettings()){
        if !source.modern{if source.nebula{legacy.clouds(encoder,view:view,focal:focal,near:false)};return}
        let angle=source.motion && source.animated ? time*0.0015:0
        // PC settings defaults: Haze155 capped at 1.65, Core155, Color115,
        // SizeMix180 and density 100. Later bind real settings controls.
        var u=Uniforms(inverseView:simd_inverse(view),view:view,
                       focalMotion:SIMD4(focal.x,focal.y,cos(angle),sin(angle)),
                       settings:SIMD4(source.nebula ? min(1.65,max(0,source.haze/100*1.25)):0,source.sizeMix/150,source.color/100,max(0.5,min(3,height/720))),starExposure:SIMD4(source.core/155,source.glow ? 1:0,0,0))
        encoder.setDepthStencilState(depth);encoder.setCullMode(.none)
        encoder.npSetRenderPipelineState(backdrop)
        encoder.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        encoder.setFragmentTexture(panorama,index:0)
        encoder.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        encoder.npSetRenderPipelineState(stars)
        encoder.setVertexBuffer(starBuffer,offset:0,index:0)
        encoder.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        var clock=source.animated ? time:0
        encoder.setVertexBytes(&clock,length:4,index:2)
        encoder.drawPrimitives(type:.point,vertexStart:0,vertexCount:24000*max(20,min(100,source.density))/100)
    }
    // Original IntroSky legacy painter order: far clouds, the shared modern
    // source-authored background objects, near clouds, then legacy stars.
    func finishLegacy(_ encoder:MTLRenderCommandEncoder,view:simd_float4x4,focal:SIMD2<Float>,height:Float,source:SourceSettings){
        guard !source.modern else{return}
        if source.nebula{legacy.clouds(encoder,view:view,focal:focal,near:true)}
        legacy.stars(encoder,view:view,focal:focal,height:height,glow:source.glow)
    }
    /// Source MirrorSky: 576 square, six faces at entry, one face per second
    /// thereafter. Metal's top-left texture rows require a negative Y focal
    /// to match the OpenGL cube face orientation with the same camera ups.
    func captureCube(_ command:MTLCommandBuffer,frame:NPRenderFrame,objects:NP1160SkyObjectsMetal,boreas:NP1160StaticGLBMetal,shadow:NP1160HomeTerrainMetal.Shadow,source:SourceSettings=SourceSettings())throws{
        let time=frame.clock,sun=SIMD3(frame.sun_x,frame.sun_y,frame.sun_z)
        let full = !cubeReady || time<lastTime || lastSourceSettings != source
        guard full || time-lastTime>=1 else{return}
        if mirrorCube==nil{
            let cd=MTLTextureDescriptor.textureCubeDescriptor(pixelFormat:.bgra8Unorm,size:576,mipmapped:false)
            cd.storageMode = .private;cd.usage=[.shaderRead,.renderTarget]
            let dd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:576,height:576,mipmapped:false)
            dd.storageMode = NP1160TransientTargets.storage;dd.usage=[.renderTarget]
            guard let c=device.makeTexture(descriptor:cd),let d=device.makeTexture(descriptor:dd) else{throw Failure.metal}
            mirrorCube=c;mirrorDepth=d
        }
        guard let cube=mirrorCube,let d=mirrorDepth else{throw Failure.metal}
        let directions:[SIMD3<Float>]=[SIMD3(1,0,0),SIMD3(-1,0,0),SIMD3(0,1,0),SIMD3(0,-1,0),SIMD3(0,0,1),SIMD3(0,0,-1)]
        let ups:[SIMD3<Float>]=[SIMD3(0,-1,0),SIMD3(0,-1,0),SIMD3(0,0,1),SIMD3(0,0,-1),SIMD3(0,-1,0),SIMD3(0,-1,0)]
        let range=full ? 0..<6 : face..<(face+1)
        for i in range{
            let f=directions[i],r=simd_normalize(simd_cross(f,ups[i])),u=simd_cross(r,f)
            let view=simd_float4x4(columns:(SIMD4(r.x,u.x,-f.x,0),SIMD4(r.y,u.y,-f.y,0),
                                             SIMD4(r.z,u.z,-f.z,0),SIMD4(0,0,0,1)))
            try objects.prepare(command,frame:frame,view:view,focal:SIMD2(1,-1),cube:true,boreas:boreas,shadow:shadow,environment:environment(modernGalaxy:source.modern))
            let pass=MTLRenderPassDescriptor()
            pass.colorAttachments[0].texture=cube;pass.colorAttachments[0].slice=i
            pass.colorAttachments[0].loadAction = .clear;pass.colorAttachments[0].storeAction = .store
            pass.colorAttachments[0].clearColor=MTLClearColor(red:0.012,green:0.021,blue:0.04,alpha:1)
            pass.depthAttachment.texture=d;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1
            pass.depthAttachment.storeAction = .dontCare
            NP1160RenderPassProfiler.attach(pass,"sky_cube")
        guard let e=command.makeRenderCommandEncoder(descriptor:pass) else{throw Failure.metal}
            draw(e,view:view,focal:SIMD2(1,-1),time:time,height:576,source:source)
            objects.draw(e)
            finishLegacy(e,view:view,focal:SIMD2(1,-1),height:576,source:source)
            disc.draw(e,view:view,focal:SIMD2(1,-1),sun:sun,clock:time,width:576,height:576,cube:true)
            e.endEncoding()
        }
        cubeReady=true;lastTime=time;lastSourceSettings=source;face=full ? 0:(face+1)%6
    }
}
#endif

