#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// HOME navigation is a distinct source scene, not a combat mission with
/// disabled enemies. Shared planet, ship, GLB, traffic, exhaust and sky
/// components use the true orbit physics and camera from the native core.
final class NP1160OrbitMetal {
    enum Failure:Error{case metal,route}
    typealias Source=NP1160NativeAssets.Source
    private let driver:NP1160FrameDriver,queue:MTLCommandQueue,device:MTLDevice
    private let terrain:NP1160HomeTerrainMetal,sky:NP1160FilmSkyMetal,skyObjects:NP1160SkyObjectsMetal
    private let neutralDepth:MTLTexture,atmosphere:NP1160AtmosphereMetal
    private let pilot:SourceHomeVanguard431,wreck:SourceCombatWreck214,markers:NP1160OrbitMarkersMetal
    private let projectile:NP1160ProjectileMetal,traffic:NP1160NativeTraffic,exhaust:NP1160EnemyExhaustMetal
    private let orbits=NP1160NativeOrbits()
    private let sources:[Source]=[.newHomeRocks,.cargo,.carrier,.station,.boreas]
    private var models=[Source:NP1160StaticGLBMetal](),belt:NP1160OrbitBeltMetal?,failure:Error?
    private let lock=NSLock()
    private let palette:NP1160PaletteMetal
    private let bloom:NP1160FilmBloomMetal,composite:MTLRenderPipelineState
    private let msaaTargets:NP1160MultisampleTargets
    private var orbitScene,orbitDepth:MTLTexture?
    init(device:MTLDevice,queue:MTLCommandQueue,driver:NP1160FrameDriver,ship:Int32)throws{
        palette=try NP1160PaletteMetal(device:device)
        msaaTargets=try NP1160MultisampleTargets(device:device)
        bloom=try NP1160FilmBloomMetal(device:device,format:.bgra8Unorm)
        let library=try device.makeDefaultLibrary(bundle:.main),cp=MTLRenderPipelineDescriptor()
        cp.vertexFunction=library.makeFunction(name:"np1160SolarQuad");cp.fragmentFunction=library.makeFunction(name:"np1160OrbitBloomComposite");cp.colorAttachments[0].pixelFormat = .bgra8Unorm
        composite=try device.npMakeRenderPipelineState(descriptor:cp)
        self.driver=driver;self.queue=queue;self.device=device
        terrain=try NP1160HomeTerrainMetal.shared(device:device,queue:queue)
        sky=try NP1160FilmSkyMetal(device:device,queue:queue)
        let aether=try NP1160AetherMetal(device:device,format:.bgra8Unorm)
        skyObjects=try NP1160SkyObjectsMetal(device:device,aether:aether,format:.bgra8Unorm)
        let dd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:1,height:1,mipmapped:false);dd.storageMode = .private;dd.usage=[.shaderRead,.renderTarget]
        guard let depth=device.makeTexture(descriptor:dd),let clear=queue.makeCommandBuffer()else{throw Failure.metal}
        neutralDepth=depth
        let dp=MTLRenderPassDescriptor();dp.depthAttachment.texture=depth;dp.depthAttachment.loadAction = .clear;dp.depthAttachment.clearDepth=1;dp.depthAttachment.storeAction = .store
        guard let ce=clear.makeRenderCommandEncoder(descriptor:dp)else{throw Failure.metal};ce.endEncoding();clear.commit()
        atmosphere=try NP1160AtmosphereMetal(device:device,mission:1,format:.bgra8Unorm)
        pilot=try SourceHomeVanguard431(device:device,shipType:Int(ship),nativeSource:true,nativeQueue:queue)
        wreck=try SourceCombatWreck214(device:device,sector:1,orbit:true)
        markers=try NP1160OrbitMarkersMetal(device:device);projectile=try NP1160ProjectileMetal(device:device)
        traffic=try NP1160NativeTraffic();exhaust=try NP1160EnemyExhaustMetal(device:device,reflection:false)
        let p=try NP1160StaticGLBMetal.makePipeline(device:device)
        load(0,p.0,p.1)
        // CPU source creates the exact immutable belt once off the UI/physics
        // thread. Native asset lease ends immediately after the GPU copy.
        DispatchQueue.global(qos:.userInitiated).async{[weak self] in
            guard let self else{return}
            do{let b=try NP1160OrbitBeltMetal(device:device);self.lock.lock();self.belt=b;self.lock.unlock()}
            catch{self.lock.lock();self.failure=error;self.lock.unlock()}
        }
    }
    private func load(_ index:Int,_ pipeline:MTLRenderPipelineState,_ depth:MTLDepthStencilState){
        guard index<sources.count else{return};let source=sources[index]
        NP1160VerifiedGLB.beginLoad(source){[weak self] result in
            guard let self else{return}
            do{let model=try NP1160StaticGLBMetal(asset:result.get(),source:source,device:self.device,pipeline:pipeline,depth:depth)
                self.lock.lock();self.models[source]=model;self.lock.unlock()
                DispatchQueue.global(qos:.userInitiated).async{[weak self] in self?.load(index+1,pipeline,depth)}
            }catch{self.lock.lock();self.failure=error;self.lock.unlock()}
        }
    }
    private func ready()throws->([Source:NP1160StaticGLBMetal],NP1160OrbitBeltMetal)?{
        lock.lock();defer{lock.unlock()};if let failure{throw failure}
        guard models.count==sources.count,let belt else{return nil};return(models,belt)
    }
    func draw(in view:MTKView,arena:CarbonisFXStreamingBuffers568,finished:@escaping(Result<Void,Error>)->Void,displayed:((Double)->Void)?=nil,navigation:((NP1160OrbitNavigationFrame)->Void)?=nil)throws->Bool{
        guard let (models,belt)=try ready(),let drawable=view.currentDrawable,let directPass=view.currentRenderPassDescriptor,let command=queue.makeCommandBuffer()else{return false}
        let width=Float(view.drawableSize.width),height=Float(view.drawableSize.height)
        guard width>0,height>0 else{return false}
        let rows=try driver.core.orbitUIFrame()
        guard rows[0]>0 else{throw Failure.route}
        let bloomOn=try driver.core.settings(.choice,id:19)>0
        let bloomStrength=Float(try driver.core.settings(.raw,id:21))/100*2.35
        let quality=try driver.core.settings(.choice,id:23)
        let pass:MTLRenderPassDescriptor
        if bloomOn{
            let w=drawable.texture.width,h=drawable.texture.height
            if orbitScene?.width != w || orbitScene?.height != h || orbitDepth == nil{
                let a=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:w,height:h,mipmapped:false);a.storageMode = .private;a.usage=[.shaderRead,.renderTarget]
                let b=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:w,height:h,mipmapped:false);b.storageMode = .private;b.usage=[.renderTarget]
                guard let scene=device.makeTexture(descriptor:a),let depth=device.makeTexture(descriptor:b)else{throw Failure.metal};orbitScene=scene;orbitDepth=depth
            }
            pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=orbitScene;pass.colorAttachments[0].loadAction = .clear;pass.colorAttachments[0].clearColor=directPass.colorAttachments[0].clearColor;pass.colorAttachments[0].storeAction = .store
            pass.depthAttachment.texture=orbitDepth;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .dontCare
        }else{pass=directPass}
        arena.beginFrame()
        do{try driver.present{snapshot,_ in
            guard snapshot.camera_flags==2 else{throw Failure.route}
            var frame=snapshot
            // HOME source uses NEW HOME geometry even when selected mission
            // or previous campaign state refers to a different world.
            frame.level=1
            let matrices=NP1160FrameMatrices(frame,aspect:width/height)
            let focal=SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y)
            navigation?(NP1160OrbitNavigationFrame.make(rows:rows,matrices:matrices))
            let material=try NP1160StaticGLBMetal.SourceMaterialSettings(core:driver.core)
            let lighting=try NP1160SourceLightingSettings(core:driver.core);terrain.sourceLighting=lighting;pilot.sourceLighting=lighting
            for m in models.values{try m.prepare(seconds:frame.clock);m.sourceMaterial=material}
            let cargo=models[.cargo]!,carrier=models[.carrier]!,station=models[.station]!,rocks=models[.newHomeRocks]!
            try traffic.update(time:frame.clock,mission:1,surface:NP1160NativeOrbits.sourceRadius(1),cargoBound:cargo.sourceBound)
            var placements=NP1160TrafficTransforms.make(rows:traffic.rows,scale:100,stationBound:station.sourceBound+0.4)
            try orbits.update(time:frame.clock,scale:100)
            var ranges=[Range<Int>]()
            for variant in 0..<4{
                let first=placements.count
                for i in 0..<NP1160NativeOrbits.count where i%4==variant{
                    let a=orbits.matrix,o=i*16
                    placements.append(simd_float4x4(columns:(SIMD4(a[o],a[o+1],a[o+2],a[o+3]),SIMD4(a[o+4],a[o+5],a[o+6],a[o+7]),SIMD4(a[o+8],a[o+9],a[o+10],a[o+11]),SIMD4(a[o+12],a[o+13],a[o+14],a[o+15]))))
                }
                ranges.append(first..<placements.count)
            }
            guard let buffer=arena.upload(placements,as:.rockInstances)else{throw Failure.metal}
            try exhaust.prepareFilmCargo(frame:frame,matrices:matrices,model:placements[0],traffic:traffic,arena:arena)
            let shadow=NP1160HomeTerrainMetal.Shadow(map:neutralDepth,viewProjection:simd_float4x4(diagonal:SIMD4<Float>.zero))
            let settings=try NP1160FilmSkyMetal.SourceSettings(core:driver.core),env=sky.environment(modernGalaxy:settings.modern)
            try skyObjects.prepare(command,frame:frame,view:matrices.view,focal:focal,cube:false,boreas:models[.boreas]!,shadow:shadow,environment:env)
            let msaaEnabled=try msaaTargets.configure(pass,requested:driver.core.settings(.choice,id:7)>0)
            guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
            try NP1160MSAA2.enter(e,enabled:msaaEnabled,abort:msaaTargets.abort,device:device);defer{NP1160MSAA2.exit();e.endEncoding()}
            sky.draw(e,view:matrices.view,focal:focal,time:frame.clock,height:height,source:settings);skyObjects.draw(e)
            sky.finishLegacy(e,view:matrices.view,focal:focal,height:height,source:settings)
            sky.disc.draw(e,view:matrices.view,focal:focal,sun:SIMD3(frame.sun_x,frame.sun_y,frame.sun_z),clock:frame.clock,width:width,height:height)
            let lava=Float(try driver.core.settings(.choice,id:45))*0.05
            let homeModel=simd_float4x4(diagonal:SIMD4<Float>(100,100,100,1))
            terrain.encode(e,frame:frame,matrices:matrices,lavaPower:lava,shadow:nil,atlasModel:homeModel,orbit:true)
            for (v,range) in ranges.enumerated(){
                _=rocks.encode(e,frame:frame,matrices:matrices,instances:buffer,offset:range.lowerBound*64,count:range.count,variant:v,shadow:shadow,environment:env)
            }
            for (i,m) in [cargo,carrier,station].enumerated(){
                _=m.encode(e,frame:frame,matrices:matrices,instances:buffer,offset:i*64,count:1,variant:nil,shadow:shadow,environment:env)
            }
            if settings.glow{atmosphere.encode(e,frame:frame,matrices:matrices)}
            belt.encode(e,frame:frame,matrices:matrices)
            wreck.drawOrbit(e,frame:frame,matrices:matrices,position:SIMD3(rows[12],rows[13],rows[14]),scale:rows[15])
            try markers.encode(e,rows:rows,matrices:matrices,arena:arena)
            pilot.draw(encoder:e,frame:frame,matrices:matrices)
            exhaust.encode(e,matrices:matrices)
            _=try projectile.encode(e,core:driver.core,matrices:matrices,arena:arena)
        }
        try NP1160MSAA2.check()
        if bloomOn{
            guard let scene=orbitScene else{throw Failure.metal}
            let bright=try bloom.encode(command,scene:scene,quality:quality,enabled:true,hdr:false)
            let out=MTLRenderPassDescriptor();out.colorAttachments[0].texture=drawable.texture;out.colorAttachments[0].loadAction = .dontCare;out.colorAttachments[0].storeAction = .store
            guard let e=command.makeRenderCommandEncoder(descriptor:out)else{throw Failure.metal};e.setCullMode(.none);e.npSetRenderPipelineState(composite)
            var finish=NP1160BloomFinish(lensSun:.zero,settings:SIMD4<Float>(0,bloomStrength,0,0));e.setFragmentBytes(&finish,length:MemoryLayout<NP1160BloomFinish>.stride,index:2);e.setFragmentTexture(scene,index:0);e.setFragmentTexture(bright,index:3);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
        }
        try palette.encode(command,drawable:drawable.texture,core:driver.core)
        }catch{arena.abortFrame();throw error}
#if !targetEnvironment(simulator)
        if let displayed{drawable.addPresentedHandler{ shown in let time=shown.presentedTime;DispatchQueue.main.async{if time>0{displayed(time)}}}}
#endif
            command.present(drawable);arena.completeFrame(command);command.addCompletedHandler{c in
            DispatchQueue.main.async{if c.status == .completed{finished(.success(()))}else{finished(.failure(c.error ?? Failure.metal))}}
        }
        command.commit();return true
    }
}
#endif
