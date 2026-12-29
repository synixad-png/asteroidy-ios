#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Current original v909 inter-mission tunnel, separate from the boss chambers.
/// The owner streams and uploads exact native geometry once. Objects
/// are injected before orbs/laser/contact; caller binds after all owners are ready.
final class NP1160TransitionMetal {
    enum Failure:Error{case source,metal,incompletePresentation}
    private struct Part{let source:NP1160NativeTransition.Chunk;let vertices:MTLBuffer;let indices:MTLBuffer?}
    private struct Contact{var sizeLens,amountStyle:SIMD4<Float>}
    private struct Orb{var eye,right,up,forward,lensRadius,lightPos,lightRGB:SIMD4<Float>}
    private let device:MTLDevice,source:NP1160NativeTransition
    private let msaaTargets:NP1160MultisampleTargets
    private let skyCopyPipeline:MTLRenderPipelineState?,skyCopyDepth:MTLDepthStencilState?
    private var skyBackground:MTLTexture?
    private let hall:[Float],mirrorInfo:[Int32],parts:[Part]
    private let alloy,core,mirror:MTLTexture
    private(set) var finalSky:NP1160StartupSkyMetal?
    private let triPipe,pointPipe,trailPipe,orbPipe,laserSolid,laserGlow,contactPipe:MTLRenderPipelineState
    private let opaqueDepth,translucentDepth:MTLDepthStencilState
    private var scene,depth,output:MTLTexture?
    private(set) var submitted=0,drawCalls=0,trailPasses=0
    var style:Int32{source.style}
    init(device:MTLDevice,style:Int32)throws{
        self.device=device;msaaTargets=try NP1160MultisampleTargets(device:device)
        let src=try NP1160NativeTransition(style:style)
        source=src
        finalSky=style==5 ? try NP1160StartupSkyMetal(device:device,source:src):nil
        if style==5{
            let library=try device.makeDefaultLibrary(bundle:.main),d=MTLRenderPipelineDescriptor()
            d.vertexFunction=library.makeFunction(name:"np1160SolarQuad");d.fragmentFunction=library.makeFunction(name:"np1160MSAABackgroundFragment");d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
            skyCopyPipeline=try device.npMakeRenderPipelineState(descriptor:d)
            let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .always;ds.isDepthWriteEnabled=false
            guard let copyDepth=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};skyCopyDepth=copyDepth
        }else{skyCopyPipeline=nil;skyCopyDepth=nil}
        var built=[Part]();built.reserveCapacity(130)
        while let chunk=try src.next(){
            guard let vertices=try src.withData(0,{r -> MTLBuffer in
                guard r.count==chunk.vertices*chunk.width*4,let p=r.baseAddress,
                      let b=device.makeBuffer(bytes:p,length:r.count,options:.storageModeShared)else{throw Failure.source}
                return b
            })else{throw Failure.source}
            let indices:MTLBuffer?
            if chunk.indexBytes>0{
                indices=try src.withData(1){r in
                    guard r.count==chunk.count*chunk.indexBytes,let p=r.baseAddress,
                          let b=device.makeBuffer(bytes:p,length:r.count,options:.storageModeShared)else{throw Failure.source}
                    return b
                }
                guard indices != nil else{throw Failure.source}
            }else{indices=nil}
            built.append(Part(source:chunk,vertices:vertices,indices:indices))
        }
        let counts=[69,74,67,74,130,70]
        guard built.count==counts[Int(style)],src.finished else{throw Failure.source}
        parts=built
        guard let h=try src.withData(5,{r -> [Float] in
            guard r.count==48 else{throw Failure.source};let a=Array(r.bindMemory(to:Float.self))
            guard a.allSatisfy({$0.isFinite})else{throw Failure.source};return a
        })else{throw Failure.source}
        hall=h
        let mi=try src.withData(4){r -> [Int32] in
            guard r.count==20 else{throw Failure.source};return Array(r.bindMemory(to:Int32.self))
        } ?? [0,0,0,0,0]
        if style==2{guard mi[0]==1024,mi[1]>0,mi[1]<=8192,mi[2]>0,mi[3]>0,mi[4]==2*mi[2] else{throw Failure.source}}
        else{guard mi.allSatisfy({$0==0})else{throw Failure.source}}
        mirrorInfo=mi
        let w=Int(mi[0]),hgt=Int(mi[1]),md=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:max(1,w),height:max(1,hgt),mipmapped:false)
        md.storageMode = .shared;md.usage = .shaderRead
        guard let bv=device.makeTexture(descriptor:md)else{throw Failure.metal}
        if w>0&&hgt>0{
            let ok=try src.withData(3){r in
                guard r.count==w*hgt*16,let p=r.baseAddress else{throw Failure.source}
                bv.replace(region:MTLRegionMake2D(0,0,w,hgt),mipmapLevel:0,withBytes:p,bytesPerRow:w*16);return true
            }
            guard ok==true else{throw Failure.source}
        }else{var zero=SIMD4<Float>.zero;withUnsafeBytes(of:&zero){r in bv.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,withBytes:r.baseAddress!,bytesPerRow:16)}}
        mirror=bv;src.releaseMirror()
        // ECLIPSE source uses these exact two textures. No placeholder texture
        // sampled on any active branch; reuse original trophy resource IDs.
        let loader=MTKTextureLoader(device:device)
        func texture(_ asset:NP1160NativeAssets.Source)throws->MTLTexture{
            try NP1160NativeAssets.withData(asset){bytes in
                try NP1160TextureLoader.load(device,bytes,[.SRGB:false,.origin:MTKTextureLoader.Origin.topLeft,.generateMipmaps:false,.textureUsage:MTLTextureUsage.shaderRead.rawValue],label:"trophy/transition \(asset)")
            }
        }
        if style==3{alloy=try texture(.trophyAlloy);core=try texture(.trophyCore)}
        else{
            // Statistically dead texture branches are validly bound to a single
            // 1x1 immutable texel; the source itself leaves them unbound.
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:1,height:1,mipmapped:false);d.storageMode = .shared;d.usage = .shaderRead
            guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal}
            var pixel:UInt32=0xffffffff
            t.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,withBytes:&pixel,bytesPerRow:4)
            alloy=t;core=t
        }
        let lib=try device.makeDefaultLibrary(bundle:.main)
        func pipe(_ vertex:String,_ fragment:String,_ useDepth:Bool,_ add:Int)throws->MTLRenderPipelineState{
            let p=MTLRenderPipelineDescriptor()
            p.vertexFunction=lib.makeFunction(name:vertex);p.fragmentFunction=lib.makeFunction(name:fragment)
            guard p.vertexFunction != nil,p.fragmentFunction != nil else{throw Failure.metal}
            p.colorAttachments[0].pixelFormat = .bgra8Unorm
            if useDepth{p.depthAttachmentPixelFormat = .depth32Float}
            if add != 0{
                let a=p.colorAttachments[0]!;a.isBlendingEnabled=true
                a.sourceRGBBlendFactor=add==1 ? .sourceAlpha:.one;a.destinationRGBBlendFactor = .one
                a.sourceAlphaBlendFactor = .one;a.destinationAlphaBlendFactor = .one
            }
            return try device.npMakeRenderPipelineState(descriptor:p)
        }
        let family=style==2 ? "Mirror":style==4 ? "Morph":style==5 ? "Aether":"Tunnel"
        let prefix="np1160Transition"+family
        triPipe=try pipe(prefix+"Vertex",prefix+"Fragment",true,0)
        pointPipe=try pipe(prefix+"Vertex",prefix+"PointFragment",true,0)
        trailPipe=try pipe(prefix+"Vertex",prefix+"PointFragment",true,1)
        orbPipe=try pipe("np1160TrophyOrbVertex","np1160TrophyOrbFragment",true,1)
        laserSolid=try pipe("np1160TransitionLaserVertex","np1160TransitionLaserFragment",true,0)
        laserGlow=try pipe("np1160TransitionLaserVertex","np1160TransitionLaserFragment",true,2)
        contactPipe=try pipe("np1160TrophyScreen","np1160TrophyContact",false,0)
        func depth(_ write:Bool)throws->MTLDepthStencilState{
            let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled=write
            guard let s=device.makeDepthStencilState(descriptor:d)else{throw Failure.metal};return s
        }
        opaqueDepth=try depth(true);translucentDepth=try depth(false)
    }
    private func targets(width:Int,height:Int)throws{
        guard width>0,height>0 else{throw Failure.source}
        if scene?.width==width,scene?.height==height{return}
        func make(_ format:MTLPixelFormat)throws->MTLTexture{
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:width,height:height,mipmapped:false)
            d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
            guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal};return t
        }
        scene=try make(.bgra8Unorm);depth=try make(.depth32Float);output=try make(.bgra8Unorm)
    }
    func detachFinalSky()->NP1160StartupSkyMetal?{let sky=finalSky;finalSky=nil;return sky}
    func bind(core:NP1160NativeSession)throws->Bool{try source.bind(core:core)}
    func sample(core:NP1160NativeSession,phase:Float)throws->NP1160TransitionFrame?{try source.frame(core:core,phase:phase)}
    /// Refuse incomplete active frame; actual AETHER sky and source objects
    /// are present before source tunnel depth, combat, and contact passes.
    func render(_ command:MTLCommandBuffer,frame:NP1160TransitionFrame,arena:CarbonisFXStreamingBuffers568,width:Int,height:Int,antiAlias:Bool=false,
                objects:((MTLRenderCommandEncoder,NP1160FrameMatrices)throws->Void)?=nil)throws->MTLTexture{
        guard frame.style==style,let camera=frame.precise,camera.count==16,
              width>0,height>0 else{throw Failure.source}
        guard objects != nil,frame.rows[6]==0 || finalSky != nil else{throw Failure.incompletePresentation}
        try targets(width:width,height:height)
        guard let scene,let depth,let output else{throw Failure.metal}
        let lens=NP1160TransitionUniforms.lens(fov:camera[12],width:width,height:height)
        var u=NP1160TransitionUniforms(frame:frame,hall:hall,mirror:mirrorInfo,width:width,height:height,lens:lens)
        func v(_ i:Int)->SIMD3<Double>{SIMD3(camera[i],camera[i+1],camera[i+2])}
        let eye=v(0),right=v(3),up=v(6),forward=v(9)
        let r=SIMD3<Float>(right),t=SIMD3<Float>(up),f=SIMD3<Float>(forward),e=SIMD3<Float>(eye)
        let view=simd_float4x4(columns:(SIMD4(r.x,t.x,-f.x,0),SIMD4(r.y,t.y,-f.y,0),SIMD4(r.z,t.z,-f.z,0),
                                      SIMD4(-simd_dot(r,e),-simd_dot(t,e),simd_dot(f,e),1)))
        let m=frame.columns(32),pilot=simd_float4x4(columns:(m[0],m[1],m[2],m[3]))
        let matrices=NP1160FrameMatrices(view:view,projection:NP1160FrameMatrices.projection(lens:SIMD2(Float(lens.x),Float(lens.y)),near:0.09,far:750),pilot:pilot)
        func pass(_ clearColor:Bool)->MTLRenderPassDescriptor{
            let d=MTLRenderPassDescriptor()
            d.colorAttachments[0].texture=scene;d.colorAttachments[0].loadAction=clearColor ? .clear:.load;d.colorAttachments[0].storeAction = .store
            d.colorAttachments[0].clearColor=MTLClearColor(red:0.012,green:0.02,blue:0.034,alpha:1)
            d.depthAttachment.texture=depth;d.depthAttachment.loadAction = .clear;d.depthAttachment.clearDepth=1;d.depthAttachment.storeAction = .store
            return d
        }
        // Source final AETHER: draw the actual space background, then clear depth
        // while retaining its color. Tunnel depth and exact mouth reveal it.
        let hasBackground=frame.rows[6]>0
        let main=pass(!hasBackground || (antiAlias && NP1160MSAA2.supported(device)))
        let msaa=try msaaTargets.configure(main,requested:antiAlias)
        if hasBackground,let finalSky{
            if msaa{
                if skyBackground?.width != width || skyBackground?.height != height{
                    let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:width,height:height,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
                    guard let texture=device.makeTexture(descriptor:d)else{throw Failure.metal};skyBackground=texture
                }
                guard let skyBackground else{throw Failure.metal};try finalSky.render(command,frame:frame,target:skyBackground)
            }else{main.colorAttachments[0].loadAction = .load;try finalSky.render(command,frame:frame,target:scene)}
        }
        let geomRange=frame.solidRange.lowerBound..<frame.combatRange.upperBound
        let dynamic:MTLBuffer?
        if geomRange.isEmpty{dynamic=nil}
        else{
            dynamic=frame.rows.withUnsafeBufferPointer{arena.upload(UnsafeBufferPointer(rebasing:$0[geomRange]),as:.transitionGeometry)}
            guard dynamic != nil else{throw Failure.metal}
        }
        guard let enc=command.makeRenderCommandEncoder(descriptor:main)else{throw Failure.metal}
        try NP1160MSAA2.enter(enc,enabled:msaa,abort:msaaTargets.abort,device:device)
        if hasBackground && msaa{
            guard let skyCopyPipeline,let skyCopyDepth,let skyBackground else{NP1160MSAA2.exit();enc.endEncoding();throw Failure.metal}
            enc.npSetRenderPipelineState(skyCopyPipeline);enc.setDepthStencilState(skyCopyDepth);enc.setCullMode(.none);enc.setFragmentTexture(skyBackground,index:0);enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        }
        enc.setCullMode(.none)
        submitted=0;drawCalls=0;trailPasses=0
        enc.setFragmentTexture(alloy,index:0);enc.setFragmentTexture(core,index:1);enc.setFragmentTexture(mirror,index:2)
        func meshes(history:Int){
            let trail=history>0,clock=camera[13],age=trail ? min(clock,Double(history)*0.14):0
            u.setHistory(clock:clock,pass:history)
            enc.setDepthStencilState(trail ? translucentDepth:opaqueDepth)
            for part in parts{
                let c=part.source
                if trail && !c.points{continue}
                guard NP1160TransitionCulling.visible(bounds:c.bounds,style:style,wide:camera[15],eye:eye,right:right,up:up,forward:forward,lens:lens,trail:trail,age:age)else{continue}
                u.setLayout(width:c.width);var width=UInt32(c.width)
                enc.npSetRenderPipelineState(trail ? trailPipe:(c.points ? pointPipe:triPipe))
                enc.setVertexBuffer(part.vertices,offset:0,index:0);enc.setVertexBytes(&u,length:MemoryLayout<NP1160TransitionUniforms>.stride,index:5)
                enc.setFragmentBytes(&u,length:MemoryLayout<NP1160TransitionUniforms>.stride,index:5);enc.setVertexBytes(&width,length:4,index:6)
                if let indices=part.indices{enc.drawIndexedPrimitives(type:.triangle,indexCount:c.count,indexType:c.indexBytes==2 ? .uint16:.uint32,indexBuffer:indices,indexBufferOffset:0)}
                else{enc.drawPrimitives(type:c.points ? .point:.triangle,vertexStart:0,vertexCount:c.count)}
                submitted+=c.count;drawCalls+=1
            }
        }
        meshes(history:0)
        if style==4 && camera[13]>0.24{for j in 1...3{meshes(history:j);trailPasses+=1}}
        u.setHistory(clock:camera[13],pass:0)
        do{try objects?(enc,matrices)}catch{NP1160MSAA2.exit();enc.endEncoding();throw error}
        // Correlated source shots/fragments, then the fly-light orbs, then the
        // actual opaque laser emitters and additive beams. All share one arena.
        func batch(_ range:Range<Int>,_ count:Int,_ glow:Bool){
            guard count>0,let dynamic else{return}
            enc.npSetRenderPipelineState(glow ? laserGlow:laserSolid);enc.setDepthStencilState(glow ? translucentDepth:opaqueDepth);enc.setCullMode(.none)
            enc.setVertexBuffer(dynamic,offset:(range.lowerBound-geomRange.lowerBound)*4,index:0)
            enc.setVertexBytes(&u,length:MemoryLayout<NP1160TransitionUniforms>.stride,index:5)
            enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count)
            submitted+=count;drawCalls+=1
        }
        batch(frame.combatRange,frame.combat,false)
        let fade=frame.rows[119]
        if fade>0{
            enc.npSetRenderPipelineState(orbPipe);enc.setDepthStencilState(translucentDepth);enc.setCullMode(.none)
            func orb(_ p:SIMD4<Float>,_ rgb:SIMD4<Float>,_ radius:Float,_ power:Float){
                var o=Orb(eye:u.eye,right:u.right,up:u.up,forward:u.forward,lensRadius:SIMD4(Float(lens.x),Float(lens.y),radius,0),lightPos:p,lightRGB:SIMD4(rgb.x,rgb.y,rgb.z,power))
                enc.setVertexBytes(&o,length:MemoryLayout<Orb>.stride,index:0);enc.setFragmentBytes(&o,length:MemoryLayout<Orb>.stride,index:0)
                enc.drawPrimitives(type:.triangleStrip,vertexStart:0,vertexCount:4);submitted+=4;drawCalls+=1
            }
            orb(u.fly0,u.color0,u.color0.w,fade);orb(u.fly1,u.color1,u.color1.w,fade);orb(u.fly2,u.color2,u.color2.w,fade)
            if style==1{orb(u.boreasPos,u.boreasRGB,0.48,1.5)}
        }
        batch(frame.solidRange,frame.solid,false);batch(frame.glowRange,frame.glow,true)
        NP1160MSAA2.exit();enc.endEncoding();try NP1160MSAA2.check()
        let post=MTLRenderPassDescriptor();post.colorAttachments[0].texture=output;post.colorAttachments[0].loadAction = .dontCare;post.colorAttachments[0].storeAction = .store
        guard let end=command.makeRenderCommandEncoder(descriptor:post)else{throw Failure.metal}
        var contact=Contact(sizeLens:SIMD4(Float(width),Float(height),Float(lens.x),Float(lens.y)),amountStyle:SIMD4(0.75,Float(style),0,0))
        end.npSetRenderPipelineState(contactPipe);end.setFragmentBytes(&contact,length:MemoryLayout<Contact>.stride,index:0);end.setFragmentTexture(scene,index:0);end.setFragmentTexture(depth,index:1)
        end.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);end.endEncoding();return output
    }
}
#endif
