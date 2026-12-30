#if NP1160_NATIVE_CORE
import Foundation
import OSLog
import MetalKit
import simd
import NP1160Core

/// Diagnostic scene passes inside Sector01CarbonisPreview568's existing
/// renderer/command queue. This is deliberately not a replacement campaign
/// or a second simulation. Only the native FrameDriver advances the game.
final class NP1160CombatPass {
    enum Failure:Error {case unsupportedMission(Int32),unsupportedShip(Int32),metal,missingVariant(Int)}
    typealias Family=NP1160ActorBatchPlan.Family
    private typealias Source=NP1160NativeAssets.Source
    private static let pickups:[(Family,Source)]=[
        (.shield,.itemShield),(.boost,.itemBoost),
        (.energy,.itemEnergy),(.bomb,.itemBomb),(.coin,.itemCoins)]
    private let modelsToLoad:[(Family,Source)]
    private let performance=NP1160CombatPerformanceMeter()
    private let phaseProfiler=NP1160RenderPassProfiler()
    private let mission:Int32
    private let enemyFamily:Family
    private let driver:NP1160FrameDriver
    private let input:()->NPFrameInput
    private let status:(String)->Void
    private let device:MTLDevice,queue:MTLCommandQueue
    private let terrain:NP1160HomeTerrainMetal?
    private let skyObjects:NP1160SkyObjectsMetal
    private let filmSky:NP1160FilmSkyMetal
    private let solarPost:NP1160SolarPostMetal
    private let msaaTargets:NP1160MultisampleTargets
    private let palette:NP1160PaletteMetal
    private let atmosphere:NP1160AtmosphereMetal?
    private let vortex:NP1160VortexMetal?
    private let volcano:NP1160VolcanoMetal?
    private let searchlight:NP1160SearchlightMetal?
    private let portalBirth:NP1160PortalBirthMetal?
    private let portalShaft:NP1160PortalShaftMetal?
    private var trophyWorld:NP1160TrophyMetal?
    private var transitionWorld:NP1160TransitionMetal?,transitionObjects:NP1160TransitionObjectsMetal?
    private var transitionGeneration:Int32?
    private var finale:NP1160FinaleMetal?,hudStatus:NP1160HudStatusMetal?
    private let special:NP1160SpecialMetal
    private let defense:NP1160DefenseMetal
    private let dome:NP1160DomeMetal
    private let wreck:SourceCombatWreck214
    private let pilot:SourceHomeVanguard431,enemy:NP1160EnemyHullMetal
    private let solarDepth:NP1160SolarShadowMetal
    private let projectile:NP1160ProjectileMetal
    private let explosion:CarbonisExplosion524Renderer
    private let fracture:NP1160FractureMetal
    private let lance:NP1160LanceMetal
    private let gold:NP1160GoldMetal
    private let depthSprites:NP1160DepthSpritesMetal
    private let exhaust:NP1160EnemyExhaustMetal
    private let relayFX:NP1160RelayFXMetal
    private let burrow:NP1160BurrowMetal
    private var burrowIndex:Int?
    private let galleryBoss:NP1160BossGalleryMetal?
    private let astralBoss:NP1160AstralMetal?
    private let astralSerpent:NP1160AstralSerpentMetal?
    private let finalBoss:NP1160FinalSdfMetal?
    private let aether:NP1160AetherMetal?
    private let legacy:NP1160LegacyRockMetal?
    private let triangle:NP1160TriangleRockMetal?
    private let mirrorRocks:NP1160MirrorRockMetal?
    private let planar:NP1160MirrorPlanarMetal?
    private let reflectedGLB,reflectedHull:MTLRenderPipelineState?
    private let gate=NSLock()
    private var loaded:[Family:NP1160StaticGLBMetal]=[:]
    private var failure:String?
    private var batch=NP1160ActorBatchPlan()
    private var instances:[simd_float4x4]=[]
    private var pickupRadii:[Int:Float]=[:]
    private var pickupCandidates=0,pickupSubmitted=0
    private var ranges:[NP1160ActorBatchPlan.Key:Range<Int>]=[:]
    private let traffic:NP1160NativeTraffic?
    private var trafficIndices:[Family:Int]=[:],trafficBounds:[Family:Float]=[:]
    private let orbitSource=NP1160NativeOrbits()
    private var orbitRanges:[NP1160ActorBatchPlan.Key:Range<Int>]=[:]
    private var orbitKeys:[NP1160ActorBatchPlan.Key]=[]
    private var orbitShapeRanges:[Int:Range<Int>]=[:]
    private var triangleShapeRanges:[Int:Range<Int>]=[:]
    private var casterRanges:[NP1160ActorBatchPlan.Key:Range<Int>]=[:]
    private var pilotIndex,pilotShadowIndex,pilotTwoShadowIndex,planetIndex:Int?
    private var robotBatch=NP1160RobotBatch(),robotInstances=[Int]()
    private var relayInstances:[(index:Int,clip:Int32,seconds:Float,fill:Float)]=[]
    private var relayJets:[NP1160EnemyExhaustMetal.RelayJet]=[]
    private var lastReport:Double=0
    private var started=false,stopped=false
    #if targetEnvironment(simulator)
    private var simulatorReportedSubmission=false
    private var simulatorTunnelGeneration:Int32?
    private let eclipseABEnabled=ProcessInfo.processInfo.environment["NP1160_TEST_ECLIPSE_CLIP_AB"]=="1"
    private var eclipseABPairs=0,eclipseABLast:Double=0

    #endif

    init(device:MTLDevice,queue:MTLCommandQueue,driver:NP1160FrameDriver,
         input:@escaping()->NPFrameInput,status:@escaping(String)->Void)throws {
        palette=try NP1160PaletteMetal(device:device)
        msaaTargets=try NP1160MultisampleTargets(device:device)
        self.device=device;self.queue=queue;self.driver=driver;self.input=input;self.status=status
        let state=try driver.core.gameState()
        guard (1...25).contains(state.level) else{throw Failure.unsupportedMission(state.level)}
        mission=state.level
        let format=NP1160SceneFormat.main(state.level)
        let ship=try driver.core.withPresentation(phase:1){frame,_ in frame.ship_type}
        guard (0...2).contains(ship) else{throw Failure.unsupportedShip(ship)}
        let modelSources:[(Family,Source)]
        let enemyKind:NP1160NativeShipSource.Kind
        switch state.level{
        case 1...4:
            terrain=try NP1160HomeTerrainMetal.shared(device:device,queue:queue)
            modelSources=[(.homeRock,.newHomeRocks)];enemyKind = .kestrel;enemyFamily = .kestrel
        case 5...8:
            terrain=nil;modelSources=[(.planetSurface,.boreas),(.boreasRock,.ferrofluidRocks)]
            enemyKind = .interceptor;enemyFamily = .interceptor
        case 9...12:
            terrain=nil;modelSources=[(.planetSurface,.mirror)]
            enemyKind = .patrol;enemyFamily = .patrol
        case 13...16:
            terrain=nil;modelSources=[(.planetSurface,.eclipse),(.eclipseRock,.eclipseRocks)]
            enemyKind = .kestrel;enemyFamily = .kestrel
        case 17...20:
            terrain=nil;modelSources=[(.planetSurface,.morph)]
            enemyKind = .kestrel;enemyFamily = .kestrel
        default:
            terrain=nil;modelSources=[];enemyKind = .kestrel;enemyFamily = .kestrel
        }
        let relaySource=Source(rawValue:58+min(5,(state.level-1)/4))!
        let robotSource:Source?=state.level<=4 || (21...24).contains(state.level) ? .robot615:(5...8).contains(state.level) ? .walker629:(9...12).contains(state.level) ? .robot640:(13...16).contains(state.level) ? .eclipseSerpent:nil
        let robotModels:[(Family,Source)]=robotSource.map{[(.robot,$0)]} ?? []
        var orderedModels:[(Family,Source)]=modelSources
        if !(5...8).contains(state.level){orderedModels.append((.skyBoreas,.boreas))}
        orderedModels.append(contentsOf:robotModels)
        orderedModels.append((.burrow,.burrowSerpent))
        orderedModels.append(contentsOf:Self.pickups)
        if state.level<=24{
            orderedModels.append((.relay,relaySource))
            orderedModels.append(contentsOf:[(.orbitCargo,.cargo),(.orbitCarrier,.carrier),(.orbitStation,.station)])
        }
        modelsToLoad=orderedModels
        traffic=state.level<=24 ? try NP1160NativeTraffic():nil
        if (9...12).contains(state.level){
            mirrorRocks=try NP1160MirrorRockMetal(device:device)
            planar=try NP1160MirrorPlanarMetal(device:device)
            reflectedGLB=try NP1160StaticGLBMetal.makePipeline(device:device,reflection:true).0
            reflectedHull=try NP1160EnemyHullMetal.makePipeline(device:device,reflection:true).0
        }else{mirrorRocks=nil;planar=nil;reflectedGLB=nil;reflectedHull=nil}
        legacy=((17...19).contains(state.level) || state.level==25) ? try NP1160LegacyRockMetal(device:device,mission:state.level):nil
        let aetherSource=try NP1160AetherMetal(device:device)
        aether=aetherSource
        skyObjects=try NP1160SkyObjectsMetal(device:device,aether:aetherSource,format:format)
        triangle=(17...20).contains(state.level) ? try NP1160TriangleRockMetal(device:device):nil
        filmSky=try NP1160FilmSkyMetal(device:device,queue:queue,format:format)
        solarPost=try NP1160SolarPostMetal(device:device,mission:state.level)
        atmosphere=(state.level<=4 || (9...20).contains(state.level)) ? try NP1160AtmosphereMetal(device:device,mission:state.level):nil
        vortex=(13...24).contains(state.level) ? try NP1160VortexMetal(device:device):nil
        volcano=(1...4).contains(state.level) ? try NP1160VolcanoMetal(device:device):nil
        searchlight=(5...8).contains(state.level) ? try NP1160SearchlightMetal(device:device):nil
        let portalMission=[Int32(4),8,12,16,20,24].contains(state.level)
        portalBirth=portalMission ? try NP1160PortalBirthMetal(device:device,format:format):nil
        portalShaft=portalMission ? try NP1160PortalShaftMetal(device:device,style:state.level/4-1,format:format):nil
        trophyWorld=portalMission ? try NP1160TrophyMetal(device:device,style:state.level/4-1):nil
        special=try NP1160SpecialMetal(device:device,format:format,reflection:(9...12).contains(state.level))
        defense=try NP1160DefenseMetal(device:device,format:format)
        dome=try NP1160DomeMetal(device:device,format:format)
        wreck=try SourceCombatWreck214(device:device,sector:Int(state.level),format:format)
        pilot=try SourceHomeVanguard431(device:device,shipType:Int(ship),nativeSource:true,nativeQueue:queue,nativeReflection:(9...12).contains(state.level),nativeFormat:format)
        let hull=try NP1160EnemyHullMetal.makePipeline(device:device,format:format)
        enemy=try NP1160EnemyHullMetal(device:device,kind:enemyKind,pipeline:hull.0,depth:hull.1)
        fracture=try NP1160FractureMetal(device:device,core:driver.core,level:state.level,fighter:enemy)
        lance=try NP1160LanceMetal(device:device,fracture:fracture,format:format)
        depthSprites=try NP1160DepthSpritesMetal(device:device,format:format)
        solarDepth=try NP1160SolarShadowMetal(device:device)
        projectile=try NP1160ProjectileMetal(device:device,format:format)
        gold=try NP1160GoldMetal(device:device,projectile:projectile,format:format)
        explosion=try CarbonisExplosion524Renderer(device:device,library:device.makeDefaultLibrary(bundle:.main),format:format)
        exhaust=try NP1160EnemyExhaustMetal(device:device,reflection:(9...12).contains(state.level),format:format)
        relayFX=try NP1160RelayFXMetal(device:device,reflection:(9...12).contains(state.level),format:format)
        guard let rock=pilot.nativeRock else{throw Failure.metal}
        burrow=try NP1160BurrowMetal(device:device,rock:rock,format:format)
        galleryBoss=[Int32(4),8,12,16].contains(state.level) ? try NP1160BossGalleryMetal(device:device,core:driver.core,level:state.level):nil
        astralBoss=state.level==20 ? try NP1160AstralMetal(device:device,core:driver.core):nil
        astralSerpent=(17...20).contains(state.level) ? try NP1160AstralSerpentMetal(device:device):nil
        finalBoss=state.level==24 ? try NP1160FinalSdfMetal(device:device):nil
        let glb=try NP1160StaticGLBMetal.makePipeline(device:device,format:format)
        sendStatus("Loading verified NP1160 GLBs")
        loadModel(at:0,pipeline:glb.0,depth:glb.1)
    }
    private func loadModel(at index:Int,pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState){
        guard index<modelsToLoad.count else{
            #if targetEnvironment(simulator)
            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_MODELS_ALL_READY count=\(index,privacy:.public)")
            #endif
            return
        }
        let (family,source)=modelsToLoad[index]
        #if targetEnvironment(simulator)
        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_MODEL_BEGIN \(index,privacy:.public) \(String(describing:source),privacy:.public)")
        #endif
        // Decode sequentially. Release the previous GLTFAsset/temporary image
        // bytes before importing another source; all GPU meshes are immutable.
        NP1160VerifiedGLB.beginLoad(source){[weak self] result in
            guard let self else{return}
            do{
                let model=try NP1160StaticGLBMetal(asset:result.get(),source:source,
                    device:self.device,pipeline:pipeline,depth:depth)
                self.gate.lock();self.loaded[family]=model;self.gate.unlock()
                #if targetEnvironment(simulator)
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_MODEL_READY \(index,privacy:.public) \(String(describing:source),privacy:.public)")
                #endif
                DispatchQueue.global(qos:.userInitiated).async{[weak self] in
                    self?.loadModel(at:index+1,pipeline:pipeline,depth:depth)
                }
            }catch{
                self.gate.lock();self.failure="\(source): \(error)";self.gate.unlock()
                #if targetEnvironment(simulator)
                Logger(subsystem:"com.synixad.nebulance",category:"verification").error("NP1160_MODEL_FAILED \(String(describing:source),privacy:.public) \(String(describing:error),privacy:.public)")
                #endif
            }
        }
    }
    private func readyModels()throws->[Family:NP1160StaticGLBMetal]? {
        gate.lock();defer{gate.unlock()}
        if let failure{throw NP1160StaticGLBMetal.Failure.malformed(failure)}
        return loaded.count==modelsToLoad.count ? loaded:nil
    }
    private func sendStatus(_ text:String){
        let report=status
        DispatchQueue.main.async{report(text)}
    }
    private static func matrix(_ a:NPRenderActor)->simd_float4x4 {
        simd_float4x4(columns:(SIMD4(a.m0,a.m1,a.m2,a.m3),SIMD4(a.m4,a.m5,a.m6,a.m7),
                               SIMD4(a.m8,a.m9,a.m10,a.m11),SIMD4(a.m12,a.m13,a.m14,a.m15)))
    }
    private func prepareTraffic(_ frame:NPRenderFrame,models:[Family:NP1160StaticGLBMetal])throws{
        trafficIndices.removeAll(keepingCapacity:true);trafficBounds.removeAll(keepingCapacity:true)
        guard try driver.core.settings(.choice,id:10)>0,let traffic,let cargo=models[.orbitCargo],let carrier=models[.orbitCarrier],let station=models[.orbitStation] else{return}
        let surface=NP1160NativeOrbits.sourceRadius(frame.level)
        try traffic.update(time:frame.clock,mission:frame.level,surface:surface,cargoBound:cargo.sourceBound)
        let scale=(frame.shell_radius-15)/surface
        let matrices=NP1160TrafficTransforms.make(rows:traffic.rows,scale:scale,stationBound:station.sourceBound+0.4)
        let q=traffic.rows,cargoM=matrices[0],carrierM=matrices[1],stationM=matrices[2]
        for (family,m,bound) in [(Family.orbitCargo,cargoM,max(cargo.sourceBound,traffic.engineBound)*q[4]*scale),
                                   (.orbitCarrier,carrierM,(carrier.sourceBound+abs(q[13]))*q[10]*scale),
                                   (.orbitStation,stationM,q[17]*scale)]{
            trafficIndices[family]=instances.count;trafficBounds[family]=bound;instances.append(m)
        }
    }
    private func prepareOrbits(_ frame:NPRenderFrame)throws{
        orbitKeys.removeAll(keepingCapacity:true);orbitRanges.removeAll(keepingCapacity:true)
        orbitShapeRanges.removeAll(keepingCapacity:true)
        let family:Family
        let variants:Int
        switch frame.level{
        case 1...4:family = .homeRock;variants=4
        case 5...8:family = .boreasRock;variants=5
        case 9...12:family = .mirrorRock;variants=5
        case 13...16:family = .eclipseRock;variants=4
        case 17...20:family = .triangleRock;variants=15
        default:return // AETHER and AMIGA use source GPU crystal paths.
        }
        try orbitSource.update(time:frame.clock,scale:(frame.shell_radius-15)/NP1160NativeOrbits.sourceRadius(frame.level))
        for v in 0..<variants {
            let from=instances.count
            for id in 0..<NP1160NativeOrbits.count{
                let variant=family == .triangleRock ? Int(orbitSource.variant[id]):id%variants
                if variant != v{continue}
                let a=orbitSource.matrix,o=id*16
                instances.append(simd_float4x4(columns:(SIMD4(a[o],a[o+1],a[o+2],a[o+3]),
                    SIMD4(a[o+4],a[o+5],a[o+6],a[o+7]),SIMD4(a[o+8],a[o+9],a[o+10],a[o+11]),SIMD4(a[o+12],a[o+13],a[o+14],a[o+15]))))
            }
            if from==instances.count{continue}
            let key=NP1160ActorBatchPlan.Key(family:family,variant:Int32(v))
            orbitKeys.append(key);orbitRanges[key]=from..<instances.count
            if family == .triangleRock{
                let shape=v/3;orbitShapeRanges[shape]=(orbitShapeRanges[shape]?.lowerBound ?? from)..<instances.count
            }
        }
    }
    private func prepare(_ frame:NPRenderFrame,_ actors:UnsafeBufferPointer<NPRenderActor>,
                         models:[Family:NP1160StaticGLBMetal],planet:NP1160StaticGLBMetal?,weatherFrame:NPRenderFrame,matrices:NP1160FrameMatrices,width:Int,height:Int,arena:CarbonisFXStreamingBuffers568,rawPilot:simd_float4x4?=nil,profile:NP1160RenderPassProfiler.Sample?=nil) throws -> MTLBuffer? {
        batch.update(frame:frame,actors:actors)
        instances.removeAll(keepingCapacity:true);ranges.removeAll(keepingCapacity:true)
        triangleShapeRanges.removeAll(keepingCapacity:true)
        pickupRadii.removeAll(keepingCapacity:true);pickupCandidates=0;pickupSubmitted=0
        let focal=SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y)
        let packingKeys=batch.keys.filter{$0.family != .triangleRock}+batch.keys.filter{$0.family == .triangleRock}.sorted{$0.variant<$1.variant}
        for key in packingKeys {
            let from=instances.count
            for index in batch.indices[key] ?? [] {
                let m=Self.matrix(actors[index])
                if key.family.isPickup{
                    pickupCandidates+=1
                    if let bound=models[key.family]?.staticOriginBound,bound>0{
                        let a=SIMD3(m.columns.0.x,m.columns.0.y,m.columns.0.z)
                        let b=SIMD3(m.columns.1.x,m.columns.1.y,m.columns.1.z)
                        let c=SIMD3(m.columns.2.x,m.columns.2.y,m.columns.2.z)
                        let r=NP1160ConservativeBounds.radius(bound,a,b,c)
                        if r>0{
                            pickupRadii[index]=r
                            let e=matrices.view*m.columns.3
                            if !NP1160ConservativeBounds.visible(eye:SIMD3(e.x,e.y,e.z),radius:r,focal:focal){continue}
                        }
                    }
                    pickupSubmitted+=1
                }
                instances.append(m)
            }
            ranges[key]=from..<instances.count
            if key.family == .triangleRock{
                let shape=Int(key.variant)/3
                triangleShapeRanges[shape]=(triangleShapeRanges[shape]?.lowerBound ?? from)..<instances.count
            }
        }
        profile?.mark("instances_pack")
        // PC ShadowCasters720's exact radial visibility threshold; only
        // actual rocks, ordinary fighters and visible pilot cast shadows.
        casterRanges.removeAll(keepingCapacity:true);pilotIndex=nil;pilotShadowIndex=nil;pilotTwoShadowIndex=nil;planetIndex=nil
        if let m=planet?.modelMatrix(radius:frame.shell_radius-15){
            planetIndex=instances.count;instances.append(m)
        }
        let eye=simd_inverse(matrices.view).columns.3
        let ray=SphereVector3(x:eye.x,y:eye.y,z:eye.z)
        for key in batch.keys where key.family.glbRock || key.family == .mirrorRock || key.family == .triangleRock || key.family == .crystalRock || key.family == .legacyRock || key.family == .amigaRock || key.family == enemyFamily {
            let from=instances.count
            for index in batch.indices[key] ?? [] {
                let actor=actors[index]
                if key.family == enemyFamily && actor.flags&(64|16) != 0 {continue}
                let n=Sphere67.normal(Vec2(x:actor.x,y:actor.y))
                if SphereVector3.dot(n,ray) >= -0.18 {instances.append(Self.matrix(actor))}
            }
            casterRanges[key]=from..<instances.count
        }
        if frame.pilot_visible != 0 {pilotIndex=instances.count;instances.append(matrices.pilot)}
        // Original ShadowGameCraft720 always stamps the gameplay pose.
        // Cinematic hull positions only affect visible/reflective rendering.
        if let rawPilot{pilotShadowIndex=instances.count;instances.append(rawPilot)}
        else if let pilotIndex{pilotShadowIndex=pilotIndex}
        else{pilotShadowIndex=instances.count;instances.append(matrices.pilot)}
        if frame.pilot_two_shadow != 0{
            pilotTwoShadowIndex=instances.count
            instances.append(matrices.forSecondPilot(frame).pilot)
        }
        try prepareOrbits(weatherFrame)
        try prepareTraffic(frame,models:models)
        profile?.mark("instances_shadow_orbit")
        relayInstances.removeAll(keepingCapacity:true);relayJets.removeAll(keepingCapacity:true)
        try driver.core.withRelayFrame{rows in
            for i in stride(from:0,to:rows.count,by:23){
                let index=instances.count
                instances.append(simd_float4x4(columns:(SIMD4(rows[i],rows[i+1],rows[i+2],rows[i+3]),
                    SIMD4(rows[i+4],rows[i+5],rows[i+6],rows[i+7]),SIMD4(rows[i+8],rows[i+9],rows[i+10],rows[i+11]),
                    SIMD4(rows[i+12],rows[i+13],rows[i+14],rows[i+15]))))
                relayInstances.append((index,Int32(rows[i+17]),rows[i+18],rows[i+19]))
                if rows[i+20]>0{relayJets.append(.init(model:instances[index],length:rows[i+20],strength:rows[i+21],clock:rows[i+22]))}
            }
        }
        try driver.core.withRobotFrame{try robotBatch.update($0)}
        robotInstances.removeAll(keepingCapacity:true)
        let r=robotBatch.data
        for entry in robotBatch.entries{
            let i=entry.root
            robotInstances.append(instances.count)
            instances.append(simd_float4x4(columns:(SIMD4(r[i],r[i+1],r[i+2],r[i+3]),
                SIMD4(r[i+4],r[i+5],r[i+6],r[i+7]),SIMD4(r[i+8],r[i+9],r[i+10],r[i+11]),
                SIMD4(r[i+12],r[i+13],r[i+14],r[i+15]))))
        }
        profile?.mark("instances_native_robot")
        try burrow.prepare(core:driver.core,arena:arena)
        burrowIndex=nil
        if !burrow.pose.isEmpty{burrowIndex=instances.count;instances.append(matrix_identity_float4x4)}
        profile?.mark(burrow.pose.isEmpty ? "instances_burrow_idle" : "instances_burrow_packet")
        try planar?.prepare(frame:frame,matrices:matrices,width:width,height:height,actors:actors,batch:batch,
                            enemyScale:Float(try driver.core.settings(.raw,id:142))*0.01,pickupRadii:pickupRadii,orbitKeys:orbitKeys,orbitRanges:orbitRanges,instances:&instances)
        let buffer=arena.upload(instances,as:.rockInstances)
        if !instances.isEmpty && buffer==nil{throw Failure.metal}
        profile?.mark("instances_mirror_upload")
        return buffer
    }
    /// Source route generation is tied to the original mission, never to an
    /// individual rendered frame. The entry guard remains closed until both
    /// the world AND original dynamic object owners are prepared.
    private func prepareTransition(policy:NP1160NativeSession.TransitionPolicy,models:[Family:NP1160StaticGLBMetal])throws{
        if policy.active{return}
        if transitionGeneration != policy.generation || !policy.keep{
            transitionWorld=nil;transitionObjects=nil;transitionGeneration=nil
        }
        guard policy.preload || policy.eligible else{return}
        if policy.eligible{trophyWorld=nil}
        guard transitionWorld==nil else{return}
        guard policy.level==mission,policy.level%4==0,policy.level<=24,Int(policy.craft)==pilot.shipType,let coin=models[.coin] else{throw Failure.metal}
        let style=policy.level/4-1,rock=style==0 ? models[.homeRock]:style==1 ? models[.boreasRock]:style==3 ? models[.eclipseRock]:nil
        // PC preloads during the boss mission. Source generation and uploads
        // are performed once; exclude loading time from the 120 Hz clock.
        let objects=try NP1160TransitionObjectsMetal(device:device,style:style,coin:coin,rock:rock,mirror:mirrorRocks,triangle:triangle,aether:aether,pilot:pilot)
        let world=try NP1160TransitionMetal(device:device,style:style)
        guard try world.bind(core:driver.core)else{throw Failure.metal}
        transitionObjects=objects;transitionWorld=world;transitionGeneration=policy.generation;driver.resetClock()
    }
    // The shop is an opaque UI, not a new world. A loaded save can arrive
    // directly here, so prepare the exact source tunnel even without a prior
    // boss draw. The same owner survives until the tunnel's first frame.
    func prepareServiceTransition()throws->Bool{
        let policy=try driver.core.transitionPolicy()
        guard policy.eligible else{return false}
        guard let models=try readyModels() else{return false}
        try prepareTransition(policy:policy,models:models)
        guard let world=transitionWorld,transitionObjects != nil,transitionGeneration==policy.generation else{return false}
        // The native gate tests a live world and generation, not SwiftUI's
        // cached ready flag. Rebind the existing completed source object.
        guard try world.bind(core:driver.core)else{throw Failure.metal}
        return true
    }
    func finaleTap(_ point:CGPoint,size:CGSize){
        guard let finale,let id=NP1160FinaleLayout(width:max(1,Int(size.width)),height:max(1,Int(size.height))).hit(Double(point.x),Double(point.y))else{return}
        finale.select(id)
        do{_ = try driver.core.command(.finaleAction,value:id)}catch{sendStatus("NP1160 finale input: \(error)")}
    }
    var resourceKey:NP1160CampaignRoute.Key{.init(kind:.combat,level:mission,ship:Int32(pilot.shipType))}
    func isReady()throws->Bool{try readyModels() != nil && !stopped}
    // Campaign host advances once; the diagnostic route retains its original clock.
    @discardableResult
    func draw(in view:MTKView,arena:CarbonisFXStreamingBuffers568,presentationOnly:Bool=false,displayed:((Double)->Void)?=nil) -> Bool {
        guard !stopped else{return false}
        do{
            guard let models=try readyModels() else{return false}
            guard view.drawableSize.width>0,view.drawableSize.height>0 else{return false}
            let begin=ProcessInfo.processInfo.systemUptime
            guard arena.tryBeginFrame() else{performance.skipped();return false}
            var submitted=false
            defer{if !submitted{arena.abortFrame()}}
            guard let drawable=view.currentDrawable,let command=queue.makeCommandBuffer() else{return false}
            let at=ProcessInfo.processInfo.systemUptime
            let profile=phaseProfiler.begin(device:device,mission:mission,at:at)
            defer{if profile != nil && !submitted{phaseProfiler.abort()}}
            let drawableWait=at-begin
            if !started{if !presentationOnly{driver.resetClock()};started=true}
            let aspect=Float(view.drawableSize.width/view.drawableSize.height)
            do{
                if !presentationOnly{try driver.advance(at:at,primary:input())}
                try driver.present{snapshot,actors in
                    var frame=snapshot
                    let enemyVisualScale=Float(try driver.core.settings(.raw,id:142))*0.01
                    let antiAlias=try driver.core.settings(.choice,id:7)>0
                    let sourceLighting=try NP1160SourceLightingSettings(core:driver.core)
                    pilot.sourceLighting=sourceLighting;enemy.sourceLighting=sourceLighting;enemy.sourceSun=SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,1)
                    terrain?.sourceLighting=sourceLighting;legacy?.sourceLighting=sourceLighting
                    guard frame.level==mission else{throw Failure.unsupportedMission(frame.level)}
                    let materialSettings=try NP1160StaticGLBMetal.SourceMaterialSettings(core:driver.core)
                    for model in models.values{model.sourceMaterial=materialSettings}
                    profile?.mark("snapshot_settings")
                    let policy=try driver.core.transitionPolicy()
                    if policy.finale{
                        if finale==nil{
                            finale=try NP1160FinaleMetal(device:device,previousSky:transitionWorld?.detachFinalSky())
                            transitionWorld=nil;transitionObjects=nil;transitionGeneration=nil;trophyWorld=nil
                        }
                        guard let finale else{throw Failure.metal}
                        let campaign=try driver.core.campaignState(),language=try driver.core.language()
                        try finale.render(command,drawable:drawable.texture,craft:pilot,state:frame,secondOffset:try driver.core.finaleEscortOffset(),language:language,black:campaign.scene_black,now:at)
                        return
                    }
                    finale=nil
                    try prepareTransition(policy:policy,models:models)
                    if policy.active{
                        guard let world=transitionWorld,let objects=transitionObjects,let portalShaft,
                              transitionGeneration==policy.generation,
                              let tunnel=try world.sample(core:driver.core,phase:driver.core.presentedPhase)else{throw Failure.metal}
                        let shadow=NP1160HomeTerrainMetal.Shadow(map:solarDepth.map,viewProjection:matrix_identity_float4x4)
                        let environment=filmSky.environment()
                        let scene=try world.render(command,frame:tunnel,arena:arena,width:Int(view.drawableSize.width),height:Int(view.drawableSize.height),antiAlias:antiAlias){e,m in
                            try objects.encode(e,frame:tunnel,renderFrame:frame,matrices:m,arena:arena,shadow:shadow,environment:environment)
                        }
                        try portalShaft.presentTunnel(command,source:scene,drawable:drawable.texture,rows:[],frozen:nil,aspect:aspect)
                        if hudStatus==nil{hudStatus=try NP1160HudStatusMetal(device:device)}
                        try hudStatus?.encodeTunnelPlasma(command,drawable:drawable.texture,core:driver.core,arena:arena,aspect:aspect)
                        #if targetEnvironment(simulator)
                        if simulatorTunnelGeneration != policy.generation{
                            simulatorTunnelGeneration=policy.generation
                            let level=policy.level,generation=policy.generation
                            command.addCompletedHandler{ completed in
                                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_SERVICE_TUNNEL_GPU_COMPLETE mission=\(level,privacy:.public) generation=\(generation,privacy:.public) status=\(completed.status.rawValue,privacy:.public) error=\(String(describing:completed.error),privacy:.public)")
                            }
                        }
                        #endif
                        return
                    }
                    let normal=NP1160FrameMatrices(frame,aspect:aspect)
                    try portalBirth?.prepare(core:driver.core)
                    let portalRows=portalBirth?.rows ?? []
                    let width=Int(view.drawableSize.width),height=Int(view.drawableSize.height)
                    let flight=try trophyWorld?.sampleFlight(core:driver.core,portal:portalRows,normal:normal)
                    // Source crossing is an exclusive render path. Do not
                    // run the orbital world, sun, dust or tone-map it again.
                    if let flight,flight.side==2,let trophyWorld,let portalShaft{
                        trophyWorld.crossPortal()
                        let scene=try trophyWorld.renderFlight(command,flight:flight,aspect:aspect,width:width,height:height,antiAlias:antiAlias)
                        try portalShaft.presentTunnel(command,source:scene,drawable:drawable.texture,
                            rows:trophyWorld.transitRows(current:portalRows),frozen:trophyWorld.frozenOrbit,aspect:aspect)
                        return
                    }
                    if flight==nil,let trophyWorld,let portalShaft,let sequence=try trophyWorld.sampleSequence(core:driver.core){
                        let inactiveShadow=NP1160HomeTerrainMetal.Shadow(map:solarDepth.map,viewProjection:matrix_identity_float4x4)
                        let boss=sequence.showBoss ? try trophyWorld.sampleBoss(core:driver.core):nil
                        if sequence.showBoss && boss==nil{throw Failure.metal}
                        if let boss{
                            try boss.body.withUnsafeBufferPointer{body in
                                try galleryBoss?.prepare(values:body,arena:arena)
                                try astralBoss?.prepare(values:body,arena:arena)
                                try finalBoss?.prepare(values:body,arena:arena)
                            }
                        }
                        let lights=NP1160TrophyBossLights(sequence:sequence)
                        let scene=try trophyWorld.renderSequence(command,sequence:sequence,frame:frame,pilot:pilot,
                            shadow:inactiveShadow,arena:arena,aspect:aspect,width:width,height:height,antiAlias:antiAlias){e,m in
                            guard let boss else{return}
                            self.galleryBoss?.encode(e,frame:frame,matrices:m,shadow:inactiveShadow,lights:lights)
                            self.astralBoss?.encode(e,matrices:m,lights:lights)
                            let r=boss.root,root=simd_float4x4(columns:(r[0],r[1],r[2],r[3]))
                            self.finalBoss?.encode(e,matrices:m,root:root,lights:lights)
                        }
                        try portalShaft.presentTunnel(command,source:scene,drawable:drawable.texture,
                            rows:trophyWorld.transitRows(current:portalRows),frozen:trophyWorld.frozenOrbit,aspect:aspect)
                        return
                    }
                    let matrices:NP1160FrameMatrices
                    if let flight{
                        matrices=NP1160FrameMatrices(flight:flight,aspect:aspect)
                        frame=matrices.applyingOrbitView(to:frame,flight:flight)
                    }else{matrices=normal}
                    let approach=flight != nil
                    let planet=models[.planetSurface]
                    let weather=try driver.core.weatherPresentation(frame)
                    let weatherFrame=weather.frame,animatedBackground=weather.animated
                    for (family,model) in models{
                        // Source weatherTime65 drives planet GLB and ferrofluid shape;
                        // real flight, animation of craft, station and enemy bosses keep real time.
                        let time=(family == .planetSurface || family == .boreasRock || family == .eclipseRock || family == .homeRock || family == .skyBoreas) ? weatherFrame.clock:frame.clock
                        try model.prepare(seconds:time)
                    }
                    let morphTrailPercent=(17...20).contains(frame.level) ? Int(try driver.core.settings(.raw,id:192)):0
                    planet?.captureMorphTrail(seconds:weatherFrame.clock,wall:at,percent:morphTrailPercent,animated:frame.mode != 2,mission:frame.level)
                    try galleryBoss?.prepare(core:driver.core,arena:arena)
                    try astralBoss?.prepare(core:driver.core,arena:arena)
                    try finalBoss?.prepare(core:driver.core,arena:arena)
                    profile?.mark("pose")
                    let instanceBuffer=try prepare(frame,actors,models:models,planet:planet,weatherFrame:weatherFrame,matrices:matrices,width:width,height:height,arena:arena,rawPilot:approach ? normal.pilot:nil,profile:profile)
                    try fracture.prepare(core:driver.core,arena:arena)
                    profile?.mark("fx_fracture")
                    try vortex?.prepare(core:driver.core)
                    try searchlight?.prepare(core:driver.core)
                    let searchlights=searchlight?.world.inView(matrices.view) ?? NP1160SearchlightUniforms()
                    enemy.searchlights=searchlights
                    models[.boreasRock]?.searchlights=searchlights
                    profile?.mark("fx_vortex_search")
                    try relayFX.prepare(core:driver.core,matrices:matrices,plans:planar?.plans ?? [],arena:arena)
                    profile?.mark("fx_relay")
                    try trophyWorld?.prepareLinked(command,portal:portalRows,matrices:matrices,width:width,height:height,side:flight?.side ?? 0)
                    try special.prepare(core:driver.core)
                    profile?.mark("fx_linked_special")
                    try exhaust.prepare(frame:frame,matrices:matrices,actors:actors,arena:arena,
                        cargoModel:trafficIndices[.orbitCargo].map{instances[$0]},traffic:traffic,core:driver.core,
                        relayJets:relayJets,plans:planar?.plans ?? [])
                    profile?.mark("fx_exhaust")
                    filmSky.disc.advance(clock:weatherFrame.clock,view:matrices.view,focal:SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y),sun:SIMD3(frame.sun_x,frame.sun_y,frame.sun_z))
                    guard let skyBoreas=models[(5...8).contains(frame.level) ? .planetSurface:.skyBoreas]else{throw Failure.metal}
                    var skySettings=try NP1160FilmSkyMetal.SourceSettings(core:driver.core)
                    skySettings.animated=animatedBackground
                    let lavaStrength=Float(try driver.core.settings(.choice,id:45))*0.05
                    let pickupFill=Float(try driver.core.settings(.choice,id:148))*0.0065
                    let skyShadow=NP1160HomeTerrainMetal.Shadow(map:solarDepth.map,viewProjection:simd_float4x4(diagonal:SIMD4<Float>.zero))
                    if (9...12).contains(frame.level){try filmSky.captureCube(command,frame:weatherFrame,objects:skyObjects,boreas:skyBoreas,shadow:skyShadow,source:skySettings)}
                    try skyObjects.prepare(command,frame:weatherFrame,view:matrices.view,focal:SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y),cube:false,boreas:skyBoreas,shadow:skyShadow,environment:filmSky.environment(modernGalaxy:skySettings.modern))
                    var environment=filmSky.environment(modernGalaxy:skySettings.modern)
                    profile?.mark("sky")
                    let depthPass=try solarDepth.begin(command,frame:frame)
                    if let buffer=instanceBuffer {
                        for key in batch.keys {
                            guard let range=casterRanges[key],!range.isEmpty else{continue}
                            let offset=range.lowerBound*MemoryLayout<simd_float4x4>.stride
                            if key.family == enemyFamily {
                                enemy.encodeDepth(depthPass.0,pipeline:solarDepth.hullPipeline,
                                    vp:depthPass.1,instances:buffer,offset:offset,instanceCount:range.count)
                            }else if key.family == .mirrorRock,let mirrorRocks {
                                mirrorRocks.shadow(depthPass.0,vp:depthPass.1,instances:buffer,offset:offset,count:range.count,variant:Int(key.variant))
                            }else if key.family == .triangleRock,let triangle {
                                triangle.shadow(depthPass.0,vp:depthPass.1,time:frame.clock,instances:buffer,offset:offset,count:range.count,variant:Int(key.variant))
                            }else if key.family == .crystalRock,let aether {
                                aether.combatShadow(depthPass.0,vp:depthPass.1,instances:buffer,offset:offset,count:range.count,variant:Int(key.variant))
                            }else if (key.family == .legacyRock || key.family == .amigaRock),let legacy {
                                legacy.shadow(depthPass.0,vp:depthPass.1,instances:buffer,offset:offset,count:range.count,family:key.family,variant:Int(key.variant))
                            }else if key.family.glbRock,let model=models[key.family] {
                                model.encodeDepth(depthPass.0,pipeline:solarDepth.staticPipeline,
                                    vp:depthPass.1,instances:buffer,offset:offset,count:range.count,variant:Int(key.variant))
                            }
                        }
                        if let index=pilotShadowIndex{
                            pilot.encodeDepth(depthPass.0,pipeline:solarDepth.hullPipeline,
                                vp:depthPass.1,instance:buffer,offset:index*MemoryLayout<simd_float4x4>.stride)
                        }
                        if let index=pilotTwoShadowIndex{
                            pilot.encodeDepth(depthPass.0,pipeline:solarDepth.hullPipeline,
                                vp:depthPass.1,instance:buffer,offset:index*MemoryLayout<simd_float4x4>.stride)
                        }
                    }
                    depthPass.0.endEncoding()
                    let shadow=NP1160HomeTerrainMetal.Shadow(map:solarDepth.map,viewProjection:depthPass.1)
                    profile?.mark("shadow")
                    if let planar,let reflectedGLB,let reflectedHull,let buffer=instanceBuffer {
                        // Use the scene's existing material/mesh passes with one
                        // stencil-equal pipeline state. Reflected view never advances Game.
                        let skyOnly=environment
                        let atlas=try planar.capture(command,frame:frame,matrices:matrices,width:width,height:height){e,pane in
                            for key in batch.keys{
                                guard let range=pane.ranges[key],!range.isEmpty else{continue}
                                let off=range.lowerBound*MemoryLayout<simd_float4x4>.stride
                                if key.family == enemyFamily {
                                    enemy.encode(e,matrices:pane.matrices,instances:buffer,offset:off,instanceCount:range.count,
                                        reflected:(reflectedHull,planar.reflectedDepth))
                                }else if key.family == .mirrorRock,let mirrorRocks {
                                    mirrorRocks.encode(e,matrices:pane.matrices,instances:buffer,offset:off,count:range.count,
                                        variant:Int(key.variant),environment:skyOnly,reflectedDepth:planar.reflectedDepth)
                                }else if key.family == .convoy,let model=models[.orbitCargo]{
                                    _=model.encode(e,frame:frame,matrices:pane.matrices,instances:buffer,offset:off,count:range.count,
                                        variant:nil,shadow:shadow,environment:skyOnly,reflected:(reflectedGLB,planar.reflectedDepth),itemFill:key.variant==1 ? 1.55:1.04)
                                }else if let model=models[key.family] {
                                    _=model.encode(e,frame:frame,matrices:pane.matrices,instances:buffer,offset:off,count:range.count,
                                        variant:key.family.glbRock ? Int(key.variant):nil,shadow:shadow,environment:skyOnly,
                                        reflected:(reflectedGLB,planar.reflectedDepth),itemFill:key.family.isPickup ? pickupFill:nil)
                                }
                            }
                            for key in batch.keys where key.family == enemyFamily && key.variant == -1{
                                guard let range=ranges[key] else{continue}
                                for (j,id) in (batch.indices[key] ?? []).enumerated(){
                                    let a=actors[id],p=SIMD3(a.m12,a.m13,a.m14)
                                    if !pane.visible(p,radius:25*frame.world_scale*enemyVisualScale){continue}
                                    enemy.encode(e,matrices:pane.matrices,instances:buffer,offset:(range.lowerBound+j)*64,instanceCount:1,
                                        reflected:(reflectedHull,planar.reflectedDepth),relayProgress:1+max(0,a.age)/0.72)
                                }
                            }
                            if let mirrorRocks{
                                for key in orbitKeys{
                                    guard let range=pane.orbitRanges[key],!range.isEmpty else{continue}
                                    mirrorRocks.encode(e,matrices:pane.matrices,instances:buffer,
                                        offset:range.lowerBound*MemoryLayout<simd_float4x4>.stride,count:range.count,
                                        variant:Int(key.variant),environment:skyOnly,reflectedDepth:planar.reflectedDepth)
                                }
                            }
                            for family in [Family.orbitCargo,.orbitCarrier,.orbitStation]{
                                guard let index=trafficIndices[family],let model=models[family],
                                      let radius=trafficBounds[family] else{continue}
                                let p=instances[index].columns.3
                                if pane.visible(SIMD3(p.x,p.y,p.z),radius:radius){
                                    _=model.encode(e,frame:frame,matrices:pane.matrices,instances:buffer,
                                        offset:index*MemoryLayout<simd_float4x4>.stride,count:1,variant:nil,
                                        shadow:shadow,environment:skyOnly,reflected:(reflectedGLB,planar.reflectedDepth))
                                }
                            }
                            if let robot=models[.robot]{
                                for (j,entry) in robotBatch.entries.enumerated(){
                                    let index=robotInstances[j]
                                    _=robot.encode(e,frame:frame,matrices:pane.matrices,instances:buffer,
                                        offset:index*64,count:1,variant:nil,shadow:shadow,environment:skyOnly,
                                        reflected:(reflectedGLB,planar.reflectedDepth),itemFill:entry.fill,
                                        robotPose:robotBatch.data[entry.nodes],robotRoot:instances[index],robotPane:pane)
                                }
                            }
                            if let worm=models[.burrow],let index=burrowIndex{
                                _=worm.encode(e,frame:frame,matrices:pane.matrices,instances:buffer,offset:index*64,count:1,variant:nil,shadow:shadow,environment:skyOnly,reflected:(reflectedGLB,planar.reflectedDepth),itemFill:0.44,robotPose:burrow.pose[...],robotRoot:matrix_identity_float4x4,robotPane:pane)
                            }
                            if let relay=models[.relay]{
                                for r in relayInstances{
                                    let p=instances[r.index].columns.3
                                    // Conservative bound: include the entire beacon swept local space.
                                    if !pane.visible(SIMD3(p.x,p.y,p.z),radius:max(relay.sourceBound,5)*5){continue}
                                    try relay.prepareRelay(seconds:r.seconds,clip:r.clip)
                                    _=relay.encode(e,frame:frame,matrices:pane.matrices,instances:buffer,
                                        offset:r.index*MemoryLayout<simd_float4x4>.stride,count:1,variant:nil,
                                        shadow:shadow,environment:skyOnly,reflected:(reflectedGLB,planar.reflectedDepth),itemFill:r.fill)
                                }
                            }
                            galleryBoss?.encode(e,frame:frame,matrices:pane.matrices,shadow:shadow,pane:pane,reflectedDepth:planar.reflectedDepth)
                            if let index=pilotIndex {
                                let p=matrices.pilot.columns.3
                                if pane.visible(SIMD3(p.x,p.y,p.z),radius:25*frame.world_scale){
                                    pilot.encodeReflectedHull(e,frame:frame,matrices:pane.matrices,hullDepth:planar.reflectedDepth,fxDepth:planar.reflectedFXDepth,hullOnly:approach,shadow:shadow,searchlights:searchlights)
                                }
                            }
                            if frame.pilot_two_visible != 0{
                                let m=pane.matrices.forSecondPilot(frame),p=m.pilot.columns.3,x=m.pilot.columns.0
                                let bound=simd_length(SIMD3(x.x,x.y,x.z))*(2/0.65)
                                if pane.visible(SIMD3(p.x,p.y,p.z),radius:bound){
                                    pilot.encodeReflectedHull(e,frame:NP1160FrameMatrices.secondPilotFrame(frame),
                                        matrices:m,hullDepth:planar.reflectedDepth,fxDepth:planar.reflectedFXDepth,shadow:shadow,searchlights:searchlights)
                                }
                            }
                            special.encode(e,frame:frame,matrices:pane.matrices,shadowMap:shadow.map,shadowMatrix:shadow.viewProjection,pane:pane,reflectedDepth:planar.reflectedDepth)
                            exhaust.encode(e,matrices:pane.matrices,pane:pane.id,reflectedDepth:planar.reflectedFXDepth)
                            relayFX.encode(e,matrices:pane.matrices,pane:pane.id,reflectedDepth:planar.reflectedFXDepth)
                        }
                        environment=filmSky.environment(objects:atlas,modernGalaxy:skySettings.modern)
                    }
                    profile?.mark("mirror")
                    #if targetEnvironment(simulator)
                    var eclipseAB: (() throws -> Void)?
                    #endif
                    let pass=try solarPost.scenePass(width:width,height:height)
                    let msaaEnabled=try msaaTargets.configure(pass,requested:antiAlias)
                    NP1160RenderPassProfiler.attach(pass,"world")
                    guard let encoder=command.makeRenderCommandEncoder(descriptor:pass) else{throw Failure.metal}
                    do {
                    try NP1160MSAA2.enter(encoder,enabled:msaaEnabled,abort:msaaTargets.abort,device:device)
                    defer{NP1160MSAA2.exit();encoder.endEncoding()}
                    filmSky.draw(encoder,view:matrices.view,
                        focal:SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y),
                        time:weatherFrame.clock,height:Float(view.drawableSize.height),source:skySettings)
                    skyObjects.draw(encoder)
                    filmSky.finishLegacy(encoder,view:matrices.view,focal:SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y),height:Float(view.drawableSize.height),source:skySettings)
                    filmSky.disc.draw(encoder,view:matrices.view,focal:SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y),sun:SIMD3(frame.sun_x,frame.sun_y,frame.sun_z),clock:weatherFrame.clock,width:Float(width),height:Float(height))
                    var relayLight=NP1160RelayLight();try relayLight.update(core:driver.core,view:matrices.view,vortex:vortex?.rows ?? [])
                    let cut=burrow.cut(view:matrices.view)
                    let portalCut=NP1160PortalCut(rows:portalRows,view:matrices.view)
                    profile?.mark("world_sky")
                    if let terrain {terrain.encode(encoder,frame:frame,matrices:matrices,lavaPower:lavaStrength,shadow:shadow,relayLight:relayLight,burrowCut:cut,portalCut:portalCut)}
                    else if let planet,let index=planetIndex,let buffer=instanceBuffer {
                        // Cull only undeformed ECLIPSE armor in the main planet
                        // pass; identical source rig, materials and draw order.
                        let offset=index*MemoryLayout<simd_float4x4>.stride
                        let eclipseClip:NP1160EclipseClip?=(13...16).contains(frame.level) && !approach ?
                            NP1160EclipseClip(projection:matrices.projection,view:matrices.view,model:instances[index]):nil
                        var n=planet.encode(encoder,frame:weatherFrame,matrices:matrices,instances:buffer,
                            offset:offset,count:1,variant:nil,shadow:shadow,environment:environment,relayLight:relayLight,burrowCut:cut,portalCut:portalCut,eclipseClip:eclipseClip)
                        // Preserve the original missing-variant failure test,
                        // even for an entire planet outside the frustum.
                        if n==0 && eclipseClip != nil{
                            n=planet.encode(encoder,frame:weatherFrame,matrices:matrices,instances:buffer,
                                offset:offset,count:1,variant:nil,shadow:shadow,environment:environment,relayLight:relayLight,burrowCut:cut,portalCut:portalCut)
                        }
                        if n==0{throw Failure.missingVariant(Int(frame.level))}
                        #if targetEnvironment(simulator)
                        if eclipseABEnabled,let eclipseClip,eclipseABPairs<6,at-eclipseABLast>=2,weatherFrame.clock>3{
                            eclipseABPairs+=1;eclipseABLast=at
                            let pair=eclipseABPairs,env=environment,light=relayLight,wf=weatherFrame
                            eclipseAB={
                                try planet.validateEclipseClip(device:self.device,command:command,pair:pair,
                                    frame:wf,matrices:matrices,instances:buffer,offset:offset,shadow:shadow,environment:env,
                                    relayLight:light,burrowCut:cut,portalCut:portalCut,clip:eclipseClip,aspect:aspect)
                            }
                        }
                        #endif
                        if morphTrailPercent>0{
                            planet.encodeMorphTrail(encoder,frame:weatherFrame,matrices:matrices,instances:buffer,
                                offset:index*MemoryLayout<simd_float4x4>.stride,shadow:shadow,environment:environment,
                                relayLight:relayLight,burrowCut:cut,portalCut:portalCut,wall:at,percent:morphTrailPercent)
                        }
                    }else if let legacy,frame.level==25{legacy.planet(encoder,frame:weatherFrame,matrices:matrices,shadow:shadow,environment:environment,burrowCut:cut)}else if let aether{aether.encode(encoder,frame:weatherFrame,matrices:matrices,shadow:shadow,skipSurface:finalBoss?.active == true,relayLight:relayLight,burrowCut:cut,portalCut:portalCut)}else{throw Failure.unsupportedMission(frame.level)}
                    profile?.mark("world_planet")
                    if let buffer=instanceBuffer{
                        for key in orbitKeys{
                            guard let range=orbitRanges[key],!range.isEmpty else{continue}
                            let offset=range.lowerBound*MemoryLayout<simd_float4x4>.stride
                            if key.family == .mirrorRock,let mirrorRocks{
                                mirrorRocks.encode(encoder,matrices:matrices,instances:buffer,offset:offset,count:range.count,variant:Int(key.variant),environment:environment)
                            }else if key.family == .triangleRock,let triangle{
                                triangle.body(encoder,matrices:matrices,time:weatherFrame.clock,instances:buffer,offset:offset,count:range.count,variant:Int(key.variant))
                            }else if let model=models[key.family]{
                                _=model.encode(encoder,frame:weatherFrame,matrices:matrices,instances:buffer,offset:offset,count:range.count,
                                               variant:Int(key.variant),shadow:shadow,environment:environment)
                            }
                        }
                        if let triangle{
                            for shape in 0..<5{
                                guard let range=orbitShapeRanges[shape],!range.isEmpty else{continue}
                                triangle.overlays(encoder,matrices:matrices,time:weatherFrame.clock,instances:buffer,
                                    offset:range.lowerBound*MemoryLayout<simd_float4x4>.stride,count:range.count,shape:shape)
                            }
                        }
                    }
                    if let buffer=instanceBuffer{
                        for family in [Family.orbitCargo,.orbitCarrier,.orbitStation]{
                            guard let index=trafficIndices[family],let model=models[family] else{continue}
                            // Source station camera cull conservatively rejects only
                            // outside the actual view; carrier/cargo remain unclipped.
                            if family == .orbitStation,let radius=trafficBounds[family]{
                                let p=matrices.view*instances[index].columns.3,z = -p.z,r=radius+0.5
                                if z+r<0.4 || z-r>1600 || abs(p.x)>z*0.8888889+r*1.337955 || abs(p.y)>z*0.5+r*1.118034{continue}
                            }
                            _=model.encode(encoder,frame:frame,matrices:matrices,instances:buffer,
                                offset:index*MemoryLayout<simd_float4x4>.stride,count:1,variant:nil,shadow:shadow,environment:environment)
                        }
                    }
                    profile?.mark("world_orbit")
                    if frame.level==25{aether?.amigaOrbit(encoder,frame:weatherFrame,matrices:matrices,shadow:shadow)}
                    burrow.encodeRock(encoder,frame:frame,matrices:matrices)
                    if let worm=models[.burrow],let index=burrowIndex,let buffer=instanceBuffer{
                        _=worm.encode(encoder,frame:frame,matrices:matrices,instances:buffer,offset:index*64,count:1,variant:nil,shadow:shadow,environment:environment,itemFill:0.44,robotPose:burrow.mainPose(view:matrices.view)[...])
                    }
                    portalShaft?.encode(encoder,rows:portalRows,matrices:matrices,destination:trophyWorld?.destination,width:width,height:height,approach:approach)
                    portalBirth?.encode(encoder,matrices:matrices,height:height)
                    atmosphere?.encode(encoder,frame:frame,matrices:matrices)
                    wreck.drawNative(encoder,frame:frame,matrices:matrices)
                    profile?.mark("world_burrow_atmosphere")
                    var missing=batch.unbatched.count,drawn=0
                    if let buffer=instanceBuffer {
                        for key in batch.keys{
                            guard let range=ranges[key],!range.isEmpty else{continue}
                            let offset=range.lowerBound*MemoryLayout<simd_float4x4>.stride
                            if key.family == enemyFamily{
                                if key.variant == -1{
                                    for (j,id) in (batch.indices[key] ?? []).enumerated(){
                                        enemy.encode(encoder,matrices:matrices,instances:buffer,offset:(range.lowerBound+j)*64,instanceCount:1,
                                            relayProgress:1+max(0,actors[id].age)/0.72)
                                    }
                                }else{enemy.encode(encoder,matrices:matrices,instances:buffer,offset:offset,instanceCount:range.count)}
                                drawn+=range.count
                            }else if key.family == .mirrorRock,let mirrorRocks {
                                mirrorRocks.encode(encoder,matrices:matrices,instances:buffer,offset:offset,count:range.count,
                                                   variant:Int(key.variant),environment:environment)
                                drawn+=range.count
                            }else if key.family == .triangleRock,let triangle {
                                triangle.body(encoder,matrices:matrices,time:weatherFrame.clock,instances:buffer,offset:offset,count:range.count,variant:Int(key.variant))
                                drawn+=range.count
                            }else if key.family == .crystalRock,let aether {
                                aether.combat(encoder,frame:weatherFrame,matrices:matrices,shadow:shadow,instances:buffer,offset:offset,count:range.count,variant:Int(key.variant))
                                drawn+=range.count
                            }else if (key.family == .legacyRock || key.family == .amigaRock),let legacy {
                                legacy.rock(encoder,frame:frame,matrices:matrices,shadow:shadow,environment:environment,
                                    instances:buffer,offset:offset,count:range.count,family:key.family,variant:Int(key.variant))
                                drawn+=range.count
                            }else if key.family == .convoy,let model=models[.orbitCargo]{
                                let draws=model.encode(encoder,frame:frame,matrices:matrices,instances:buffer,offset:offset,count:range.count,
                                    variant:nil,shadow:shadow,environment:environment,itemFill:key.variant==1 ? 1.55:1.04)
                                if draws>0{drawn+=range.count}else{missing+=range.count}
                            }else if let model=models[key.family] {
                                let draws=model.encode(encoder,frame:key.family.glbRock ? weatherFrame:frame,matrices:matrices,
                                    instances:buffer,offset:offset,count:range.count,
                                    variant:key.family.glbRock ? Int(key.variant):nil,shadow:shadow,environment:environment,itemFill:key.family.isPickup ? pickupFill:nil)
                                if draws>0{drawn+=range.count}else{missing+=range.count}
                            }else{missing+=range.count}
                        }
                    }
                    if let triangle,let buffer=instanceBuffer {
                        for shape in 0..<5{
                            guard let range=triangleShapeRanges[shape],!range.isEmpty else{continue}
                            triangle.overlays(encoder,matrices:matrices,time:weatherFrame.clock,instances:buffer,
                                offset:range.lowerBound*MemoryLayout<simd_float4x4>.stride,count:range.count,shape:shape)
                        }
                    }
                    profile?.mark("world_actors")
                    if let robot=models[.robot],let buffer=instanceBuffer{
                        for (j,entry) in robotBatch.entries.enumerated(){
                            _=robot.encode(encoder,frame:frame,matrices:matrices,instances:buffer,
                                offset:robotInstances[j]*64,count:1,variant:nil,shadow:shadow,environment:environment,
                                itemFill:entry.fill,robotPose:robotBatch.data[entry.nodes],walkerCurve:robotBatch.data[entry.curve])
                        }
                    }
                    if let astralSerpent{
                        for (j,entry) in robotBatch.entries.enumerated(){
                            astralSerpent.encode(encoder,matrices:matrices,root:instances[robotInstances[j]],nodes:robotBatch.data[entry.nodes])
                        }
                    }
                    if let relay=models[.relay],let buffer=instanceBuffer{
                        for r in relayInstances{
                            try relay.prepareRelay(seconds:r.seconds,clip:r.clip)
                            _=relay.encode(encoder,frame:frame,matrices:matrices,instances:buffer,
                                offset:r.index*MemoryLayout<simd_float4x4>.stride,count:1,variant:nil,
                                shadow:shadow,environment:environment,itemFill:r.fill)
                        }
                    }
                    fracture.encodeHull(encoder,frame:frame,matrices:matrices)
                    galleryBoss?.encode(encoder,frame:frame,matrices:matrices,shadow:shadow)
                    astralBoss?.encode(encoder,matrices:matrices)
                    finalBoss?.encode(encoder,matrices:matrices)
                    vortex?.encode(encoder,matrices:matrices,width:width,height:height)
                    pilot.draw(encoder:encoder,frame:frame,matrices:matrices,hullOnly:approach,shadow:shadow,searchlights:searchlights)
                    if frame.pilot_two_visible != 0{
                        pilot.draw(encoder:encoder,frame:NP1160FrameMatrices.secondPilotFrame(frame),
                            matrices:matrices.forSecondPilot(frame),shadow:shadow,searchlights:searchlights)
                    }
                    special.encode(encoder,frame:frame,matrices:matrices,shadowMap:shadow.map,shadowMatrix:shadow.viewProjection)
                    special.encode(encoder,frame:frame,matrices:matrices,shadowMap:shadow.map,shadowMatrix:shadow.viewProjection,crabOnly:true)
                    profile?.mark("world_robots_ships")
                    let nozzles=exhaust.encode(encoder,matrices:matrices)
                    relayFX.encode(encoder,matrices:matrices)
                    try dome.encode(encoder,core:driver.core,matrices:matrices,arena:arena)
                    searchlight?.encode(encoder,matrices:matrices)
                    try defense.encode(encoder,core:driver.core,matrices:matrices,width:width,height:height)
                    fracture.encodeClouds(encoder,matrices:matrices)
                    _=try explosion.renderNative(core:driver.core,vp:matrices.projection*matrices.view,arena:arena,into:encoder)
                    if frame.level==24{try gold.encode(encoder,core:driver.core,matrices:matrices,arena:arena)}
                    try lance.encode(encoder,core:driver.core,frame:frame,matrices:matrices,arena:arena)
                    try depthSprites.encode(encoder,core:driver.core,matrices:matrices,arena:arena)
                    let shotVertices=try projectile.encode(encoder,core:driver.core,matrices:matrices,arena:arena)
                    if frame.level != 24{try gold.encode(encoder,core:driver.core,matrices:matrices,arena:arena)}
                    _=try projectile.encodeParticles(encoder,core:driver.core,matrices:matrices,arena:arena)
                    volcano?.encode(encoder,frame:weatherFrame,matrices:matrices)
                    if at-lastReport>=1{
                        lastReport=at
                        sendStatus("NP1160 diagnostic M\(frame.level) | \(drawn) submitted actors | \(missing) outside static pass | \(shotVertices/3) shot triangles | \(nozzles) jets")
                    }
                    }
                    try NP1160MSAA2.check()
                    profile?.mark("world_fx")
                    try solarPost.encode(command,drawable:drawable.texture,frame:frame,matrices:matrices,shadow:shadow,core:driver.core,arena:arena,allowGas:!approach,portalWarp:{scene,depth in
                        if let portalShaft=self.portalShaft,let trophyWorld=self.trophyWorld{
                            try portalShaft.warp(command,rows:portalRows,matrices:matrices,scene:scene,sceneDepth:depth,trophy:trophyWorld,approach:approach)
                        }
                    })
                    profile?.mark("post")
                    #if targetEnvironment(simulator)
                    if let eclipseAB{try eclipseAB();profile?.mark("eclipse_validation_extra")}
                    #endif

                    if presentationOnly && !approach && !driver.core.cachedHudRows.isEmpty{
                        if hudStatus==nil{hudStatus=try NP1160HudStatusMetal(device:device)}
                        try hudStatus?.encode(command,drawable:drawable.texture,core:driver.core,arena:arena,frame:frame,icons:models,shadow:shadow,environment:environment,layout:NP1160HUDViewport(view:view))
                    }
                    trophyWorld?.commitOrbit(matrices,portal:portalRows,approach:approach)
                }
            }catch{throw error}
            try palette.encode(command,drawable:drawable.texture,core:driver.core)
            if driver.core.photoActive && driver.core.photoCapturePending && !view.framebufferOnly{
                driver.core.photoCapturePending=false
                try NP1160PhotoCapture.encode(command:command,drawable:drawable.texture,mission:mission,core:driver.core)
            }
#if !targetEnvironment(simulator)
            if let displayed{drawable.addPresentedHandler{ shown in let time=shown.presentedTime;DispatchQueue.main.async{if time>0{displayed(time)}}}}
#endif
            #if targetEnvironment(simulator)
            if !simulatorReportedSubmission{
                simulatorReportedSubmission=true
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_FIRST_GPU_SUBMIT")
                command.addCompletedHandler{ completed in
                    Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_FIRST_GPU_COMPLETE status=\(completed.status.rawValue,privacy:.public) error=\(String(describing:completed.error),privacy:.public)")
                }
            }
            #endif
            profile?.mark("hud_finish")
            if let profile{phaseProfiler.committed(profile,command:command)}
            let cpu=ProcessInfo.processInfo.systemUptime-at
            let uploaded=arena.uploadedBytes,allocations=arena.allocations
            let measuredMission=mission
            let renderWidth=Int(view.drawableSize.width),renderHeight=Int(view.drawableSize.height)
            let pickBefore=pickupCandidates,pickAfter=pickupSubmitted
            let mirrorBefore=planar?.pickupCandidates ?? 0,mirrorAfter=planar?.pickupSubmitted ?? 0
            command.addCompletedHandler{[performance] completed in
                performance.record(mission:measuredMission,cpu:cpu,drawableWait:drawableWait,
                    gpu:completed.gpuEndTime-completed.gpuStartTime,uploaded:uploaded,allocations:allocations,
                    pickupBefore:pickBefore,pickupAfter:pickAfter,mirrorBefore:mirrorBefore,mirrorAfter:mirrorAfter,width:renderWidth,height:renderHeight)
            }
            command.present(drawable);arena.completeFrame(command);submitted=true;command.commit();return true
        }catch{
            stopped=true
            #if targetEnvironment(simulator)
            Logger(subsystem:"com.synixad.nebulance",category:"verification").error("NP1160_DRAW_FAILED \(String(describing:error),privacy:.public)")
            #endif
            sendStatus("NP1160 diagnostic stopped: \(error)");return false
        }
    }
}
#endif
