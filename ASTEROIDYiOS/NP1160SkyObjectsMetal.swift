#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Native background slots, authored source meshes and black-hole optical map.
/// Offscreen slot textures are reused in the ordered command buffer.
final class NP1160SkyObjectsMetal {
    enum Failure:Error{case metal,malformed}
    private struct HomeUniforms{var mvp,model:simd_float4x4;var sun,settings:SIMD4<Float>}
    private let device:MTLDevice,aether:NP1160AetherMetal
    private let homePipeline,spritePipeline:MTLRenderPipelineState
    private let skyBoreasPipeline:MTLRenderPipelineState?
    private let solidDepth,spriteDepth:MTLDepthStencilState
    private let home:SourceNewHome290MetalAssets,black:NP1160BlackHoleMetal
    private var targets:[Int:MTLTexture]=[:],depth:MTLTexture?
    private var stamps:[(SIMD4<Float>,MTLTexture)]=[]
    init(device:MTLDevice,aether:NP1160AetherMetal,format:MTLPixelFormat)throws{
        self.device=device;self.aether=aether
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ fragment:String,_ blend:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:vertex);d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat = blend ? format:.bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
            if blend{let a=d.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .one;a.destinationRGBBlendFactor = .oneMinusSourceAlpha;a.sourceAlphaBlendFactor = .one;a.destinationAlphaBlendFactor = .oneMinusSourceAlpha}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        skyBoreasPipeline=format == .bgra8Unorm ? nil:try NP1160StaticGLBMetal.makePipeline(device:device).0
        homePipeline=try pipeline("np1160SkyHomeVertex","np1160SkyHomeFragment",false)
        spritePipeline=try pipeline("np1160SkySpriteVertex","np1160SkySpriteFragment",true)
        func ds(_ write:Bool)throws->MTLDepthStencilState{
            let d=MTLDepthStencilDescriptor();d.isDepthWriteEnabled=write;d.depthCompareFunction=write ? .lessEqual:.always
            guard let s=device.makeDepthStencilState(descriptor:d)else{throw Failure.metal};return s
        }
        solidDepth=try ds(true);spriteDepth=try ds(false)
        // Source prewarms these assets; never decompress 44 MB when the
        // camera first reveals the black hole during active combat.
        home=try SourceNewHome290MetalAssets.shared(device:device,nativeSource:true)
        black=try NP1160BlackHoleMetal(device:device)
        for style in 0..<3{_ = try target(style)}
        let dd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:768,height:768,mipmapped:false);dd.storageMode = NP1160TransientTargets.storage;dd.usage=[.renderTarget]
        guard let d=device.makeTexture(descriptor:dd)else{throw Failure.metal};depth=d
    }
    private func target(_ style:Int)throws->MTLTexture{
        if let t=targets[style]{return t}
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:768,height:768,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
        guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal};targets[style]=t;return t
    }
    func prepare(_ command:MTLCommandBuffer,frame:NPRenderFrame,view:simd_float4x4,focal:SIMD2<Float>,cube:Bool,boreas:NP1160StaticGLBMetal,shadow:NP1160HomeTerrainMetal.Shadow,environment:NP1160FilmSkyMetal.Environment)throws{
        stamps.removeAll(keepingCapacity:true)
        let right=SIMD3(view.columns.0.x,view.columns.1.x,view.columns.2.x),up=SIMD3(view.columns.0.y,view.columns.1.y,view.columns.2.y),back=SIMD3(view.columns.0.z,view.columns.1.z,view.columns.2.z)
        let extent:Float=144.19674*1.12
        let projection=simd_float4x4(columns:(SIMD4(1/extent,0,0,0),SIMD4(0,1/extent,0,0),SIMD4(0,0,-1/699,0),SIMD4(0,0,-1/699,1)))
        var skyView=matrix_identity_float4x4;skyView.columns.3=SIMD4(0,0,-310,1)
        let matrices=NP1160FrameMatrices(view:skyView,projection:projection,pilot:matrix_identity_float4x4)
        let sun=view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0)
        var sf=frame;sf.sun_x=sun.x;sf.sun_y=sun.y;sf.sun_z=sun.z;sf.shell_radius=144.19674+15
        for style in 0..<4{
            guard let stamp=NP1160SkyProjection.stamp(style,time:frame.clock,right:right,up:up,back:back,focal:focal,cube:cube)else{continue}
            var rect=stamp.rect;if cube{rect.w = -rect.w}
            if style==3{
                try black.prepare(command,clock:frame.clock);stamps.append((rect,black.result));continue
            }
            if depth==nil{
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:768,height:768,mipmapped:false);d.storageMode = NP1160TransientTargets.storage;d.usage=[.renderTarget]
                depth=device.makeTexture(descriptor:d)
            }
            guard let depth else{throw Failure.metal}
            let t=try target(style)
            let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=t
            pass.colorAttachments[0].loadAction = .clear;pass.colorAttachments[0].storeAction = .store;pass.colorAttachments[0].clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:0)
            pass.depthAttachment.texture=depth;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .dontCare
            let rotation=simd_float4x4(simd_quatf(angle:17*Float.pi/180,axis:SIMD3(1,0,0)))*simd_float4x4(simd_quatf(angle:NP1160SkyProjection.rotation(style,time:frame.clock)*Float.pi/180,axis:SIMD3(0,1,0)))
            NP1160RenderPassProfiler.attach(pass,"sky_object")
        guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
            if style==0{
                aether.sky(e,frame:sf,matrices:matrices,rotation:rotation,shadow:shadow)
            }else if style==1{
                guard let normalize=boreas.modelMatrix(radius:144.19674)else{e.endEncoding();throw Failure.malformed}
                _=boreas.encode(e,frame:sf,matrices:matrices,instances:nil,offset:0,count:1,variant:nil,shadow:shadow,environment:environment,skyMatrix:rotation*normalize,skyPipeline:skyBoreasPipeline)
            }else{
                let mv=skyView*rotation*simd_float4x4(diagonal:SIMD4(100,100,100,1))
                e.npSetRenderPipelineState(homePipeline);e.setDepthStencilState(solidDepth);e.setCullMode(.back);e.setFrontFacing(.counterClockwise)
                e.setVertexBuffer(home.vertices,offset:0,index:0);e.setFragmentTexture(home.base,index:0);e.setFragmentTexture(home.glow,index:1)
                for material in 0...1{
                    var u=HomeUniforms(mvp:projection*mv,model:mv,sun:sun,settings:SIMD4(Float(material),1.8,0,0))
                    e.setVertexBytes(&u,length:MemoryLayout<HomeUniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<HomeUniforms>.stride,index:1)
                    e.drawPrimitives(type:.triangle,vertexStart:material==0 ? 0:SourceNewHome290MetalAssets.terrainVertices,vertexCount:material==0 ? SourceNewHome290MetalAssets.terrainVertices:SourceNewHome290MetalAssets.armorVertices)
                }
            }
            e.endEncoding();stamps.append((rect,t))
        }
    }
    func draw(_ e:MTLRenderCommandEncoder){
        e.setCullMode(.none);e.setDepthStencilState(spriteDepth);e.npSetRenderPipelineState(spritePipeline)
        for (r,t) in stamps{var rect=r;e.setVertexBytes(&rect,length:16,index:0);e.setFragmentTexture(t,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:6)}
    }
}
#endif

