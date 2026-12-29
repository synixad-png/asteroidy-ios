#if NP1160_NATIVE_CORE
import MetalKit
import GLTFKit2
import simd
import NP1160Core

/// Original 15-second orbital-only cinematics, using the same actual planet,
/// asteroid, ship, carrier and station render owners as the source campaign.
final class NP1160MissionArrivalMetal {
    enum Failure:Error{case metal,asset(String)}
    private let mission:Int32,ship:Int32,device:MTLDevice,queue:MTLCommandQueue
    private let film:NP1160SolarFilmMetal,craft:[SourceHomeVanguard431]
    private let palette:NP1160PaletteMetal
    private let aether:NP1160AetherMetal?,legacy:NP1160LegacyRockMetal?,triangle:NP1160TriangleRockMetal?,mirror:NP1160MirrorRockMetal?,atmosphere:NP1160AtmosphereMetal?
    private let traffic:NP1160NativeTraffic,exhaust:NP1160EnemyExhaustMetal
    private let cargoEnvironment,cargoBrdf,neutralCube:MTLTexture
    private let shadow:NP1160HomeTerrainMetal.Shadow
    private let sources:[NP1160NativeAssets.Source]
    private var models=[NP1160NativeAssets.Source:NP1160StaticGLBMetal](),error:Error?
    private let lock=NSLock()
    private var preparedCube=false
    private typealias Source=NP1160NativeAssets.Source
    init(device:MTLDevice,queue:MTLCommandQueue,mission:Int32,ship:Int32)throws{
        palette=try NP1160PaletteMetal(device:device)
        self.device=device;self.queue=queue;self.mission=mission;self.ship=ship
        let format=MTLPixelFormat.rgba16Float
        film=try NP1160SolarFilmMetal(device:device,queue:queue,arrivalMission:mission)
        // The three approved craft share the existing baked source hull and
        // engine pipelines, none of the outdated v568 character models.
        craft=try (0..<3).map{try SourceHomeVanguard431(device:device,shipType:$0,nativeSource:true,nativeQueue:queue,nativeFormat:format,cinematicOnly:true)}
        aether=mission>=21 ? try NP1160AetherMetal(device:device,format:format):nil
        legacy=mission==25 ? try NP1160LegacyRockMetal(device:device,mission:mission,format:format):nil
        triangle=(17...20).contains(mission) ? try NP1160TriangleRockMetal(device:device,format:format):nil
        mirror=(9...12).contains(mission) ? try NP1160MirrorRockMetal(device:device,format:format):nil
        atmosphere=(9...20).contains(mission) ? try NP1160AtmosphereMetal(device:device,mission:mission,format:format):nil
        traffic=try NP1160NativeTraffic();exhaust=try NP1160EnemyExhaustMetal(device:device,reflection:false,format:format)
        cargoEnvironment=try NP1160FilmSkyMetal.cargoTexture(device:device,.cargoEnvironment,width:256,height:768,digest:"ac6e18474dbb64909fcc8ab18753e74104bb02d9bd05d7846c00b7721ce75c7a")
        cargoBrdf=try NP1160FilmSkyMetal.cargoTexture(device:device,.cargoBrdf,width:128,height:128,digest:"fee5b8c4aa3acca9e491433790e902be1028b541143868437fcbd14d631bb782")
        let cd=MTLTextureDescriptor.textureCubeDescriptor(pixelFormat:.rgba8Unorm,size:1,mipmapped:false);cd.storageMode = .shared;cd.usage = .shaderRead
        let dd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:1,height:1,mipmapped:false);dd.storageMode = .private;dd.usage=[.shaderRead,.renderTarget]
        guard let cube=device.makeTexture(descriptor:cd),let depth=device.makeTexture(descriptor:dd)else{throw Failure.metal}
        neutralCube=cube
        var px:UInt32=0;for i in 0..<6{cube.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,slice:i,withBytes:&px,bytesPerRow:4,bytesPerImage:4)}
        let z=SIMD4<Float>.zero;shadow=NP1160HomeTerrainMetal.Shadow(map:depth,viewProjection:simd_float4x4(columns:(z,z,z,z)))
        var need:[Source]=[.cargo,.carrier,.station]
        switch mission{
        case 1...4:need += [.newHomeRocks]
        case 5...8:need += [.boreas,.ferrofluidRocks]
        case 9...12:need += [.mirror]
        case 13...16:need += [.eclipse,.eclipseRocks]
        case 17...20:need += [.morph]
        default:break
        }
        sources=need
        let p=try NP1160StaticGLBMetal.makePipeline(device:device,format:format)
        load(0,p.0,p.1)
    }
    private func load(_ index:Int,_ pipeline:MTLRenderPipelineState,_ depth:MTLDepthStencilState){
        guard index<sources.count else{return};let source=sources[index]
        NP1160VerifiedGLB.beginLoad(source){[weak self] result in
            guard let self else{return}
            do{
                let m=try NP1160StaticGLBMetal(asset:result.get(),source:source,device:self.device,pipeline:pipeline,depth:depth)
                self.lock.lock();self.models[source]=m;self.lock.unlock()
                DispatchQueue.global(qos:.userInitiated).async{[weak self] in self?.load(index+1,pipeline,depth)}
            }catch{self.lock.lock();self.error=error;self.lock.unlock()}
        }
    }
    private func readyModels()throws->[Source:NP1160StaticGLBMetal]?{
        lock.lock();defer{lock.unlock()};if let error{throw error};return models.count==sources.count ? models:nil
    }
    private func matrix(_ cols:[SIMD4<Float>])->simd_float4x4{simd_float4x4(columns:(cols[0],cols[1],cols[2],cols[3]))}
    private func size(_ s:Float)->simd_float4x4{simd_float4x4(diagonal:SIMD4(s,s,s,1))}
    private func rotation(_ degrees:Float,_ axis:SIMD3<Float>)->simd_float4x4{simd_float4x4(simd_quatf(angle:degrees*Float.pi/180,axis:axis))}
    private func translation(_ x:Float,_ y:Float,_ z:Float)->simd_float4x4{
        var m=matrix_identity_float4x4;m.columns.3=SIMD4(x,y,z,1);return m
    }
    func draw(in view:MTKView,core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568,finished:@escaping(Result<Void,Error>)->Void,displayed:((Double)->Void)?=nil)throws->Bool{
        guard let models=try readyModels(),let drawable=view.currentDrawable,let command=queue.makeCommandBuffer()else{return false}
        let state=try core.campaignState()
        guard state.level==mission,state.ship_type==ship else{return false}
        let f=try film.native.arrival(time:state.intro_time,mission:mission,ship:ship),r=f.rows
        let rockRows=try film.native.arrivalRockMatrices(expected:f.count)
        let viewMatrix=matrix(f.columns(48)),project=NP1160FilmEscorts.projection(f.focal),center=translation(0,0,-94.5)
        let matrices=NP1160FrameMatrices(view:viewMatrix,projection:project,pilot:matrix_identity_float4x4)
        let camera=Array(r[15..<24])
        func cam(_ i:Int,_ j:Int)->Float{camera[i*3+j]}
        // Exact source ApproachSun1059 (sky lens direction is separate).
        let light=SIMD4<Float>(cam(0,0)*0.49+cam(0,1)*0.78+cam(0,2)*0.62,cam(1,0)*0.49+cam(1,1)*0.78+cam(1,2)*0.62,-(cam(2,0)*0.49+cam(2,1)*0.78+cam(2,2)*0.62),0)
        var source=NPRenderFrame();source.clock=f.time;source.level=mission;source.sun_x=0.49;source.sun_y=0.78;source.sun_z=0.62;source.shell_radius=108.528
        var filmSource=source;filmSource.sun_x = -0.262;filmSource.sun_y=1;filmSource.sun_z = -0.183
        let x=SIMD3<Float>(1,0,0),y=SIMD3<Float>(0,1,0),z=SIMD3<Float>(0,0,1)
        let planetOrientation=center*rotation(-18,x)*rotation(r[11],y)
        let material=try NP1160StaticGLBMetal.SourceMaterialSettings(core:core)
        for (_,m) in models{try m.prepare(seconds:f.time);m.sourceMaterial=material}
        let cargo=models[.cargo]!,carrier=models[.carrier]!,station=models[.station]!
        var cargoMatrix:simd_float4x4?,carrierMatrix:simd_float4x4?,stationMatrix:simd_float4x4?
        if f.trafficMask&1 != 0{
            let bound=max(cargo.sourceBound,traffic.engineBound);guard bound>0 else{throw Failure.asset("cargo bound")}
            cargoMatrix=matrix(f.columns(100))*rotation(7*sin(f.time*0.41+Float(mission)),x)*size(r[97]/bound)
        }
        if f.trafficMask&2 != 0{
            let bound=carrier.sourceBound+0.228;guard bound>0 else{throw Failure.asset("carrier bound")}
            carrierMatrix=matrix(f.columns(120))*rotation(-19,z)*rotation(14,x)*size(r[117]/bound)*translation(0,-0.228,0)
        }
        if f.stationVisible{let bound=station.sourceBound+0.4;guard bound>0 else{throw Failure.asset("station bound")};stationMatrix=matrix(f.columns(160))*size(r[176]/bound)}
        // Batch source asteroid poses by original asset variant. No procedural
        // proxy or repeated model loading, one shared per-frame matrix stream.
        var rockMatrices=[simd_float4x4](),ranges=[Int:Range<Int>]()
        let nVariants=mission<=4 || (13...16).contains(mission) ? 4:(5...12).contains(mission) ? 5:15
        if mission<=20{
            rockMatrices.reserveCapacity(f.count)
            for variant in 0..<nVariants{
                let start=rockMatrices.count
                for j in 0..<f.count where Int(rockRows[j*17])==variant{
                    let a=j*17+1
                    let m=simd_float4x4(columns:(SIMD4(rockRows[a],rockRows[a+1],rockRows[a+2],rockRows[a+3]),
                        SIMD4(rockRows[a+4],rockRows[a+5],rockRows[a+6],rockRows[a+7]),SIMD4(rockRows[a+8],rockRows[a+9],rockRows[a+10],rockRows[a+11]),SIMD4(rockRows[a+12],rockRows[a+13],rockRows[a+14],rockRows[a+15])))
                    rockMatrices.append(center*m)
                }
                if rockMatrices.count>start{ranges[variant]=start..<rockMatrices.count}
            }
        }
        let crystalPositions=mission>=21 ? (0..<f.count).map{j->SIMD4<Float> in let p=f.rock(j);return SIMD4(p.center.x,p.center.y,p.center.z,p.radius)}:[]
        arena.beginFrame()
        do{
            if !preparedCube{try film.prepareArrivalMirror(command);preparedCube=true}
            let env=NP1160FilmSkyMetal.Environment(panorama:film.originalNebula,cube:film.arrivalCube ?? neutralCube,objects:film.originalNebula,mirrorReady:film.arrivalCube != nil,objectsReady:false,cargoEnvironment:cargoEnvironment,cargoBrdf:cargoBrdf)
            let buffer=arena.upload(rockMatrices,as:.rockInstances)
            if mission<=20 && !rockMatrices.isEmpty && buffer==nil{throw Failure.metal}
            try exhaust.prepareFilmCargo(frame:source,matrices:matrices,model:cargoMatrix,traffic:traffic,arena:arena)
            try film.renderArrival(command,drawable:drawable.texture,frame:f,world:{ e,_ in
                let planet:NP1160StaticGLBMetal?=models[.boreas] ?? models[.mirror] ?? models[.eclipse] ?? models[.morph]
                if let planet{
                    guard let model=planet.modelMatrix(radius:93.528) else{throw Failure.asset("planet bound")}
                    _=planet.encode(e,frame:mission>=13&&mission<=16 ? filmSource:source,matrices:matrices,instances:nil,offset:0,count:1,variant:nil,shadow:shadow,environment:env,filmMatrix:planetOrientation*model)
                }else if mission==25{legacy?.planet(e,frame:source,matrices:matrices,shadow:shadow,environment:env,filmModel:planetOrientation*size(93.528/1.00200009))}
                else if mission>=21{aether?.encode(e,frame:source,matrices:matrices,shadow:shadow,filmModel:planetOrientation*size(93.528/1.066),omitOrbit:true)}
                atmosphere?.encode(e,frame:source,matrices:matrices,filmModel:planetOrientation*size(93.528))
                if let cargoMatrix{_=cargo.encode(e,frame:filmSource,matrices:matrices,instances:nil,offset:0,count:1,variant:nil,shadow:shadow,environment:env,itemFill:1.10,filmMatrix:cargoMatrix)}
                if let carrierMatrix{_=carrier.encode(e,frame:filmSource,matrices:matrices,instances:nil,offset:0,count:1,variant:nil,shadow:shadow,environment:env,itemFill:0.52,filmMatrix:carrierMatrix)}
                if f.trafficMask&4 != 0{
                    let other=Int(r[138]),s=r[139],m=viewMatrix*matrix(f.columns(140))*size(s)
                    try craft[other].encodeSolarEscort(e,projection:project,model:m,light:light,time:f.time,power:0.57)
                }
                if let stationMatrix{_=station.encode(e,frame:filmSource,matrices:matrices,instances:nil,offset:0,count:1,variant:nil,shadow:shadow,environment:env,itemFill:0.52,filmMatrix:stationMatrix)}
                if let buffer{
                    let rock=models[.newHomeRocks] ?? models[.ferrofluidRocks] ?? models[.eclipseRocks]
                    for variant in ranges.keys.sorted(){guard let range=ranges[variant]else{continue};let offset=range.lowerBound*64
                        if let rock{_=rock.encode(e,frame:filmSource,matrices:matrices,instances:buffer,offset:offset,count:range.count,variant:variant,shadow:shadow,environment:env,filmInstances:true)}
                        else if let mirror{mirror.encode(e,matrices:matrices,instances:buffer,offset:offset,count:range.count,variant:variant,environment:env,film:true)}
                        else if let triangle{triangle.body(e,matrices:matrices,time:f.time,instances:buffer,offset:offset,count:range.count,variant:variant);triangle.overlays(e,matrices:matrices,time:f.time,instances:buffer,offset:offset,count:range.count,shape:variant/3)}
                    }
                }
                aether?.filmOrbit(e,frame:source,matrices:matrices,shadow:shadow,positions:crystalPositions)
            },pilot:{ e,_ in
                // The source main craft is drawn after world blur with no 3D
                // plume; its two jets are the original film finish shader.
                try craft[Int(ship)].encodeSolarEscort(e,projection:project,model:matrix(f.columns(64)),light:light,time:f.time,power:0)
            },exhaust:{e,_ in _=exhaust.encode(e,matrices:matrices)})
            try palette.encode(command,drawable:drawable.texture,core:core)
            command.addCompletedHandler{cb in
                let result:Result<Void,Error>=cb.status == .completed ? .success(()):.failure(cb.error ?? Failure.metal)
                DispatchQueue.main.async{finished(result)}
            }
#if !targetEnvironment(simulator)
            if let displayed{drawable.addPresentedHandler{ shown in let time=shown.presentedTime;DispatchQueue.main.async{if time>0{displayed(time)}}}}
#endif
            command.present(drawable);arena.completeFrame(command);command.commit();return true
        }catch{arena.abortFrame();throw error}
    }
}
#endif
