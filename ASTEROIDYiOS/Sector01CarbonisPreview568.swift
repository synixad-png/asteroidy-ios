import Foundation
import CryptoKit
import MetalKit
import simd
import SwiftUI
#if NP1160_NATIVE_CORE
import NP1160Core
#endif

/// Real indexed C279 source globe in the iOS mission-01 selection panel.
/// Uses all source vertices, source UVs, indexed triangles, two material groups
/// and THREE exact PC v568 images. Preview ≠ playable mission (stage C pending).
struct Sector01CarbonisPreview568: UIViewRepresentable {
    // User-controlled orientation affects only the real source C279
    // inspection camera; never alters PC mesh geometry or UV data.
    var yawOffset: Float = 0
    var pitchOffset: Float = 0
    // Initial authentic Game.Wave actors; renderer advances positions in Metal draw loop.
    var initialRocks: [SphereAsteroid556] = []
    var gameSession: CarbonisSession568? = nil
    #if NP1160_NATIVE_CORE
    var nativeDriver:NP1160FrameDriver? = nil
    var nativeInput:()->NPFrameInput = {NPFrameInput()}
    var nativeStatus:(String)->Void = {_ in}
    #endif
    static let isAvailable: Bool = {
        let files:[(String,String)] = [
            ("Sector01CarbonisVertices","bin"),
            ("Sector01CarbonisIndices","bin"),
            ("Sector01CarbonisHeightMap","dat"),
            ("Sector01CarbonisBase","dat"),
            ("Sector01CarbonisEmissive","dat"),
            ("Sector01CarbonisIrradiance","dat")
        ]
        // The entry gate must reject damaged/substituted source files,
        // not merely confirm that a filename exists. The renderer also
        // validates these hashes before allocating GPU buffers.
        return files.allSatisfy { name,ext in
            guard let url=Bundle.main.url(forResource:name,withExtension:ext)
                    ?? Bundle.main.url(forResource:name,withExtension:ext,
                                       subdirectory:"Assets"),
                  let bytes=try? Data(contentsOf:url),
                  let expected=Coordinator.Renderer.expected[name+"."+ext]
            else { return false }
            let actual=SHA256.hash(data:bytes).map {
                String(format:"%02x",$0)
            }.joined()
            return actual==expected
        }
    }()

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context:Context) -> MTKView {
        let view=MTKView(frame:.zero,device:MTLCreateSystemDefaultDevice())
        // Real source GpuSphere67.cs clears gameplay to an opaque scene.
        // The diagnostic planet preview still needs its transparent layer.
        // Do not blend the full-screen game drawable with the SwiftUI
        // background: that forces unnecessary framebuffer composition.
        #if NP1160_NATIVE_CORE
        let gameplay=gameSession != nil || nativeDriver != nil
        #else
        let gameplay=gameSession != nil
        #endif
        view.isOpaque=gameplay
        view.backgroundColor = gameplay
            ? UIColor(red:0.008,green:0.014,blue:0.032,alpha:1)
            : .clear
        view.clearColor=gameplay
            ? MTLClearColor(red:0.008,green:0.014,blue:0.032,alpha:1)
            : MTLClearColor(red:0,green:0,blue:0,alpha:0)
        view.colorPixelFormat = .bgra8Unorm
        view.depthStencilPixelFormat = .depth32Float
        view.framebufferOnly=true
        view.preferredFramesPerSecond=gameplay ? 60 : 30
        // Preserve the iPad and both W3 menu previews byte-for-byte in
        // rendering behaviour; only a playing PHONE gets adaptive pixels.
        let adaptivePhoneCombat568=gameSession != nil &&
            UIDevice.current.userInterfaceIdiom == .phone
        if let device=view.device {
            do {
                let renderer:Coordinator.Renderer
                #if NP1160_NATIVE_CORE
                if let nativeDriver {
                    renderer=try Coordinator.Renderer(device:device,nativeDriver:nativeDriver,
                        input:nativeInput,status:nativeStatus)
                }else{
                    renderer=try Coordinator.Renderer(device:device,initialRocks:initialRocks,
                        gameSession:gameSession,adaptivePhoneCombat568:adaptivePhoneCombat568)
                }
                #else
                renderer=try Coordinator.Renderer(device:device,initialRocks:initialRocks,
                    gameSession:gameSession,adaptivePhoneCombat568:adaptivePhoneCombat568)
                #endif
                renderer.yawOffset=yawOffset
                renderer.pitchOffset=pitchOffset
                view.delegate=renderer
                context.coordinator.renderer=renderer
                #if NP1160_NATIVE_CORE
                if nativeDriver != nil{
                    let tap=UITapGestureRecognizer(target:context.coordinator,action:#selector(Coordinator.nativeFinaleTap(_:)));tap.cancelsTouchesInView=false;view.addGestureRecognizer(tap)
                }
                #endif
            } catch {
                NSLog("ASTEROIDY sector01 real Carbonis source rejected: %@",
                      String(describing:error))
                #if NP1160_NATIVE_CORE
                if nativeDriver != nil {
                    let report=nativeStatus
                    DispatchQueue.main.async{report("NP1160 renderer initialization failed: "+String(describing:error))}
                }
                #endif
            }
        }
        return view
    }
    func updateUIView(_ view:MTKView,context:Context) {
        context.coordinator.renderer?.yawOffset=yawOffset
        context.coordinator.renderer?.pitchOffset=pitchOffset
    }

    final class Coordinator: NSObject {
        var renderer: Renderer?
        #if NP1160_NATIVE_CORE
        @objc func nativeFinaleTap(_ gesture:UITapGestureRecognizer){guard let view=gesture.view else{return};renderer?.nativeFinaleTap(gesture.location(in:view),size:view.bounds.size)}
        #endif
        final class Renderer: NSObject,MTKViewDelegate {
            enum SourceError: Error {case missing,invalid,metal}
            private let gpu:MTLDevice
            private let queue:MTLCommandQueue
            // Legacy-only resources below initialize in the original initializer.
            // Native diagnostic route has its own scene passes, but shares this
            // MTKView delegate, command queue and in-flight arena, never the old simulation.
            #if NP1160_NATIVE_CORE
            private var nativePass:NP1160CombatPass?
            func nativeFinaleTap(_ p:CGPoint,size:CGSize){nativePass?.finaleTap(p,size:size)}
            #endif
            private var pipeline:MTLRenderPipelineState! = nil
            private var rockPipeline:MTLRenderPipelineState! = nil
            // GpuSphere67.SphereScene67 calls IntroSky FIRST, before
            // DrawPlanetSolid. Same original source renderer on iOS.
            private var sourceSky568:SourceCombatSky568? = nil
            private var sourceWreck214:SourceCombatWreck214? = nil
            private var rockFallbackPipeline:MTLRenderPipelineState! = nil
            private var rockBuffers: [Int:MTLBuffer] = [:]
            private var activeRocks: [SphereAsteroid556] = []
            private var previousRockFrame: TimeInterval?
            private var depth:MTLDepthStencilState! = nil
            private var noDepthWrite:MTLDepthStencilState! = nil
            // Shared original PC586 Metal resources, never duplicated for HUD.
            private var hudIconDepth600:MTLDepthStencilState! = nil
            // Source v568: 3D cap drawn after planet; additive halo only
            // for 2D menu preview, exactly as GpuSphere67/PlanetScreen.
            private var planetAtmospherePipeline:MTLRenderPipelineState! = nil
            private var planetGlowPipeline:MTLRenderPipelineState! = nil
            private var planetAtmosphereBuffer:MTLBuffer! = nil
            private var planetGlowBuffer:MTLBuffer! = nil
            private var planetAtmosphereCount:Int = 0
            private var planetGlowCount:Int = 0
            private var visualSettings=CarbonisVisualSettings568.load()
            private var fxBudget=CarbonisIOSFXBudget568.load()
            private var nextVisualReload:TimeInterval=0
            private var lava287=SourceLavaLightSettings287.load()
            private var planetFx568=SourcePlanetGraphicsSettings568.load()
            private var planetFxRevision568=UserDefaults.standard.integer(
                forKey:SourcePlanetGraphicsSettings568.revisionKey)
            private var shipScale472=SourceShipScale472.load()
            private var shipScaleRevision472=UserDefaults.standard.integer(
                forKey:SourceShipScale472.revisionKey)
            private var sourceMissionSize580=SourceMissionSize580.load()
            private var pickupVisual586=SourcePickupVisual586.load()
            private var missionTerrainScale523:Float = 0
            private var vertexBuffer:MTLBuffer! = nil
            private var indexBuffer:MTLBuffer! = nil
            // Windows GpuPlanet.cs:CarbonisCombined469 caches one combined
            // map until source brightness changes. Retain original textures
            // solely for a rare brightness-triggered re-bake. The ordinary
            // planet fragment continues sampling ONE combined map.
            private var carbonisBase469:MTLTexture! = nil
            private var carbonisEmissive469:MTLTexture! = nil
            private var carbonisIrradiance469:MTLTexture! = nil
            private var carbonisBakePipeline469:MTLComputePipelineState! = nil
            private var carbonisCombined469:MTLTexture! = nil
            private let started=ProcessInfo.processInfo.systemUptime
            private var gameSession:CarbonisSession568? = nil
            private var adaptivePhoneCombat568:Bool = false
            private var phoneDrawable568=PhoneCombatResolution568()
            // Prepared BEFORE asking CAMetalLayer for a drawable, iPhone
            // only. Arrays are identical to those built in the iPad's
            // existing in-encoder path; no geometry or physics shortcuts.
            private struct PhonePreparedFX568 {
                var ground:CarbonisIndexedFXMesh568
                var projectiles:CarbonisIndexedFXMesh568
                var debris:[Float]
                var projectileMs:Double
                var destructionMs:Double
            }
            private var craftBuffer:MTLBuffer?
            private var craftTexture:MTLTexture?
            private var craftVertexCount=0
            // Both original PC playable ships keep their own aft sockets.
            private var craftEngineSockets491:[SourceBakedShipMesh.Socket]=[]
            private var craftPipeline:MTLRenderPipelineState?
            private var craftEnginePipeline491:MTLRenderPipelineState?
            private var shieldShell145:SourceShieldShell145?
            private var tracerPipeline:MTLRenderPipelineState?
            private var projectilePipeline:MTLRenderPipelineState?
            private var projectileGroundPipeline:MTLRenderPipelineState?
            private lazy var fxStream568=CarbonisFXStreamingBuffers568(device:gpu)
            // Explosion524 v568: one 3D noise texture and one Metal
            // pipeline for all actual rock/enemy death events.
            private var destructionRenderer:CarbonisExplosion524Renderer?
            private var shooterPipeline:MTLRenderPipelineState?
            /// Shared with the existing CARBONIS GPU encoder and geometry ABI.
            /// One verified model + texture upload per kind, never per pickup.
            private var pickupPipeline586:MTLRenderPipelineState?
            private var pickupModels586:[SourcePickupModels586.Kind:SourcePickupMetal586]=[:]
            private var hudIconsAvailable600=false
            // One original 159-track HUD scene, resident in the SAME Metal
            // renderer as the four verified 3D pickup icons. No SceneKit.
            private var hudPlanetariumMetal600:HudPlanetariumMetal600?
            // PC HudIconMotion owns one persistent spring state for each
            // shared pickup model; never recreate this each GPU frame.
            private var hudIconMotion600=HudIconMotion600()
            private var sourceShooters:[Int:(buffer:MTLBuffer,ranges:[Range<Int>])] = [:]
            private var proofScheduled=false
            var yawOffset: Float = 0
            var pitchOffset: Float = 0
            static let expected:[String:String] = [
                "Sector01CarbonisVertices.bin":"b35318d059b9c4f180d03f36e52a6c4eea1225a484e339d3f117e5df9d7634bd",
                "Sector01CarbonisIndices.bin":"e542a65a0ddf0767d982b573da037becea7872cc8a6e0d5d1e1851cd90730bef",
                "Sector01CarbonisHeightMap.dat":"3ce9a0456d23a5b88de718e7fd8fe6560cb53cd112a31ecc876e6200a762cb39",
                "Sector01CarbonisBase.dat":"8a9d5d2ad53d1c5bc8681f9ff17b83a3375fb7e16f58a3ed083a9157bcc58424",
                "Sector01CarbonisEmissive.dat":"cc32669e8e31dbf0942fa0db54fd04582af9bfbd02e7248932a04e7eb78646b3",
                "Sector01CarbonisIrradiance.dat":"b1cc566768c655e643c450b1eba73cf718765b918e54d7f7a1ac30ac6045d685",
                "Vanguard431Source.mesh":SourceVanguardMesh431.exactMeshSHA256,
                "Vanguard431Base.jpg":SourceVanguardMesh431.exactBaseJPEG_SHA256
            ]
            private struct Uniforms {
                var mvp:simd_float4x4
                var model:simd_float4x4
                var material:UInt32=0
                var glow:Float=1.0
                // Windows GpuToon60.cs:202 original solar terminator 436.
                var planetSunNight:SIMD4<Float>=SIMD4<Float>(0,0,1,1)
                // Original CarbonisCombined469 with Menu139 #45.
                var lavaBoost287:Float=1.8
            }
            // Exact ABI of Ship.metal FighterPlasmaUniform491.
            private struct EngineUniforms491 {
                var mvp:simd_float4x4
                var engine0:SIMD4<Float>
                var engine1:SIMD4<Float>
                var frame:SIMD4<Float>
            }
            private static func verified(_ full:String) throws -> Data {
                let name=(full as NSString).deletingPathExtension
                let ext=(full as NSString).pathExtension
                guard let path=Bundle.main.url(forResource:name,withExtension:ext)
                      ?? Bundle.main.url(forResource:name,withExtension:ext,
                                         subdirectory:"Assets"),
                      let bytes=try? Data(contentsOf:path)
                else {throw SourceError.missing}
                let digest=SHA256.hash(data:bytes).map {
                    String(format:"%02x",$0)
                }.joined()
                guard digest==expected[full] else {throw SourceError.invalid}
                return bytes
            }
            private static func makeBuffer(_ data:Data,device:MTLDevice)
                throws -> MTLBuffer {
                guard let buffer=data.withUnsafeBytes({ raw in
                    raw.baseAddress.flatMap {
                        device.makeBuffer(bytes:$0,length:data.count,options:[])
                    }
                }) else {throw SourceError.metal}
                return buffer
            }
            // One source-byte-exact upload path for immutable Float meshes.
            // Used only during renderer initialization, never for per-frame FX.
            // The original byte count, .storageMode default and failure
            // behavior are preserved from the four former local copies.
            private static func makeBuffer(_ values:[Float],device:MTLDevice)
                throws -> MTLBuffer {
                guard let buffer=values.withUnsafeBytes({ raw in
                    raw.baseAddress.flatMap {
                        device.makeBuffer(bytes:$0,length:raw.count,options:[])
                    }
                }) else {throw SourceError.metal}
                return buffer
            }
            #if NP1160_NATIVE_CORE
            init(device:MTLDevice,nativeDriver:NP1160FrameDriver,
                 input:@escaping()->NPFrameInput,status:@escaping(String)->Void) throws {
                gpu=device
                guard let q=device.makeCommandQueue() else{throw SourceError.metal}
                queue=q
                super.init()
                nativePass=try NP1160CombatPass(device:device,queue:q,driver:nativeDriver,input:input,status:status)
            }
            #endif
            init(device:MTLDevice,initialRocks:[SphereAsteroid556],
                 gameSession:CarbonisSession568?,
                 adaptivePhoneCombat568:Bool=false) throws {
                activeRocks=initialRocks
                gpu=device
                self.gameSession=gameSession
                self.adaptivePhoneCombat568=adaptivePhoneCombat568
                // The W3 planet-only menu preview stays transparent and
                // has NO sky. Only real playable CARBONIS combat gets it.
                sourceSky568=try gameSession != nil
                    ? SourceCombatSky568(device:device) : nil
                sourceWreck214=try gameSession != nil
                    ? SourceCombatWreck214(device:device,sector:1) : nil
                guard let q=device.makeCommandQueue() else {throw SourceError.metal}
                queue=q
                let vertices=try Self.verified("Sector01CarbonisVertices.bin")
                let indices=try Self.verified("Sector01CarbonisIndices.bin")
                guard vertices.count==137067*48 && indices.count==810747*4
                else {throw SourceError.invalid}
                // Windows GpuPlanetGltf463: terrain radius from actual
                // C279 triangles, not the conservative MaxRadius.
                guard let sourceScale=CarbonisMissionPlanet523
                    .missionScale523(vertexBytes:vertices)
                else {throw SourceError.invalid}
                missionTerrainScale523=sourceScale
                vertexBuffer=try Self.makeBuffer(vertices,device:device)
                indexBuffer=try Self.makeBuffer(indices,device:device)
                let texLoader=MTKTextureLoader(device:device)
                let opts:[MTKTextureLoader.Option:Any] = [
                    .SRGB:false,
                    .generateMipmaps:false,
                    .origin:MTKTextureLoader.Origin.topLeft
                ]
                let baseTex=try texLoader.newTexture(
                    data:Self.verified("Sector01CarbonisBase.dat"),
                    options:opts)
                let emissionTex=try texLoader.newTexture(
                    data:Self.verified("Sector01CarbonisEmissive.dat"),
                    options:opts)
                let irradianceTex=try texLoader.newTexture(
                    data:Self.verified("Sector01CarbonisIrradiance.dat"),
                    options:opts)
                let library=try device.makeDefaultLibrary(bundle:.main)
                // The original GpuPlanet.cs:175-225 builds this color+lava
                // texture once and only changes it when the lava slider
                // changes. Previous iOS evaluated all three source maps
                // and complex smoothsteps for each *planet fragment*.
                guard baseTex.width==emissionTex.width,
                      baseTex.height==emissionTex.height,
                      let baker=library.makeFunction(
                          name:"sector01SourceCarbonisBake469")
                else {throw SourceError.metal}
                let bakedDesc=MTLTextureDescriptor.texture2DDescriptor(
                    pixelFormat:.rgba8Unorm,width:baseTex.width,
                    height:baseTex.height,mipmapped:false)
                bakedDesc.usage=[.shaderRead,.shaderWrite]
                bakedDesc.storageMode = .private
                guard let baked=device.makeTexture(descriptor:bakedDesc),
                      let bakeCommand=q.makeCommandBuffer(),
                      let bakeEncoder=bakeCommand.makeComputeCommandEncoder()
                else {throw SourceError.metal}
                let bakeState=try device.makeComputePipelineState(
                    function:baker)
                bakeEncoder.setComputePipelineState(bakeState)
                bakeEncoder.setTexture(baseTex,index:0)
                bakeEncoder.setTexture(emissionTex,index:1)
                bakeEncoder.setTexture(irradianceTex,index:2)
                bakeEncoder.setTexture(baked,index:3)
                var boost287=SourceLavaLightSettings287.load().intensity
                bakeEncoder.setBytes(&boost287,length:MemoryLayout<Float>.stride,
                                     index:0)
                bakeEncoder.dispatchThreads(
                    MTLSize(width:baseTex.width,height:baseTex.height,depth:1),
                    threadsPerThreadgroup:MTLSize(width:8,height:8,depth:1))
                bakeEncoder.endEncoding()
                bakeCommand.commit()
                bakeCommand.waitUntilCompleted()
                guard bakeCommand.status == .completed else {
                    throw SourceError.metal
                }
                carbonisCombined469=baked
                carbonisBase469=baseTex
                carbonisEmissive469=emissionTex
                carbonisIrradiance469=irradianceTex
                carbonisBakePipeline469=bakeState
                guard let v=library.makeFunction(name:"sector01CarbonisVertex568"),
                      let f=library.makeFunction(name:"sector01CarbonisFragment568"),
                      let rockFragment=library.makeFunction(name:"sector01SourceRockFragment568"),
                      let rockVertexInstanced=library.makeFunction(name:"sector01RockInstancedVertex568"),
                      let rockFragmentInstanced=library.makeFunction(name:"sector01RockInstancedFragment568")
                else {throw SourceError.metal}
                let spec=MTLRenderPipelineDescriptor()
                spec.vertexFunction=v
                spec.fragmentFunction=f
                spec.colorAttachments[0].pixelFormat = .bgra8Unorm
                spec.depthAttachmentPixelFormat = .depth32Float
                // Original C279 vertex alpha is 1 for all 137067 points,
                // base is JPEG (opaque), and original GpuSphere67.cs:420
                // disables blending for the planet surface. Fragment shader
                // produces alpha=1. This planet pass never needs blending.
                spec.colorAttachments[0].isBlendingEnabled=false
                pipeline=try device.makeRenderPipelineState(descriptor:spec)
                // Exact GpuPlanet.cs Atmosphere47: source-alpha RGB,
                // depth tested with writes disabled after the terrain pass.
                guard let atmosphereVertex=library.makeFunction(
                        name:"sourcePlanetAtmosphereVertex568"),
                      let atmosphereFragment=library.makeFunction(
                        name:"sourcePlanetAtmosphereFragment568"),
                      let glowVertex=library.makeFunction(
                        name:"sourcePlanetGlowVertex568"),
                      let glowFragment=library.makeFunction(
                        name:"sourcePlanetGlowFragment568")
                else {throw SourceError.metal}
                let atmosphereSpec=MTLRenderPipelineDescriptor()
                atmosphereSpec.vertexFunction=atmosphereVertex
                atmosphereSpec.fragmentFunction=atmosphereFragment
                guard let atmBlend=atmosphereSpec.colorAttachments[0] else {
                    throw SourceError.metal
                }
                atmBlend.pixelFormat = .bgra8Unorm
                atmosphereSpec.depthAttachmentPixelFormat = .depth32Float
                atmBlend.isBlendingEnabled=true
                atmBlend.sourceRGBBlendFactor = .sourceAlpha
                atmBlend.destinationRGBBlendFactor = .oneMinusSourceAlpha
                atmBlend.sourceAlphaBlendFactor = .sourceAlpha
                atmBlend.destinationAlphaBlendFactor = .oneMinusSourceAlpha
                planetAtmospherePipeline=try device.makeRenderPipelineState(
                    descriptor:atmosphereSpec)
                let glowSpec=MTLRenderPipelineDescriptor()
                glowSpec.vertexFunction=glowVertex
                glowSpec.fragmentFunction=glowFragment
                guard let glowBlend=glowSpec.colorAttachments[0] else {
                    throw SourceError.metal
                }
                glowBlend.pixelFormat = .bgra8Unorm
                glowSpec.depthAttachmentPixelFormat = .depth32Float
                glowBlend.isBlendingEnabled=true
                glowBlend.sourceRGBBlendFactor = .one
                glowBlend.destinationRGBBlendFactor = .one
                glowBlend.sourceAlphaBlendFactor = .one
                glowBlend.destinationAlphaBlendFactor = .one
                planetGlowPipeline=try device.makeRenderPipelineState(
                    descriptor:glowSpec)
                let cap=SourcePlanetAtmosphere568.atmosphere(
                    tint:SourcePlanetAtmosphere568.carbonisTint)
                let halo=SourcePlanetAtmosphere568.glow(
                    tint:SourcePlanetAtmosphere568.carbonisTint)
                planetAtmosphereCount = cap.count /
                    SourcePlanetAtmosphere568.atmosphereVertexStride
                planetGlowCount = halo.count /
                    SourcePlanetAtmosphere568.glowVertexStride
                let capGPU=try Self.makeBuffer(cap,device:device)
                let haloGPU=try Self.makeBuffer(halo,device:device)
                planetAtmosphereBuffer=capGPU
                planetGlowBuffer=haloGPU
                let rockSpec=MTLRenderPipelineDescriptor()
                rockSpec.vertexFunction=rockVertexInstanced
                rockSpec.fragmentFunction=rockFragmentInstanced
                rockSpec.colorAttachments[0].pixelFormat = .bgra8Unorm
                rockSpec.depthAttachmentPixelFormat = .depth32Float
                rockPipeline=try device.makeRenderPipelineState(descriptor:rockSpec)
                // Preserve the exact old per-rock draw path if instance
                // buffer allocation fails; game objects never disappear.
                let rockFallbackSpec=MTLRenderPipelineDescriptor()
                rockFallbackSpec.vertexFunction=v
                rockFallbackSpec.fragmentFunction=rockFragment
                rockFallbackSpec.colorAttachments[0].pixelFormat = .bgra8Unorm
                rockFallbackSpec.depthAttachmentPixelFormat = .depth32Float
                rockFallbackPipeline=try device.makeRenderPipelineState(
                    descriptor:rockFallbackSpec)
                // Pre-create every source-reachable shape before the first
                // playable mission frame. Physics68 splitting must never
                // synthesize new geometry or create MTLBuffer while firing.
                // The W3 menu-only preview retains its original lazy scope.
                let initialShapes=Set(initialRocks.map {
                    CarbonisRockGeometry568.shape(for:$0)
                })
                let preloadShapes:Set<Int> = gameSession == nil
                    ? initialShapes
                    : Set(0..<CarbonisRockGeometry568.sourceShapeCount)
                for shape in preloadShapes.sorted() {
                    let values=CarbonisRockGeometry568.vertices(shape:shape)
                    rockBuffers[shape]=try Self.makeBuffer(values,device:device)
                }
                // Original playable Vanguard, not W3 lookalike geometry.
                // W3 and combat use the same SHA-locked source mesh and JPEG.
                if gameSession != nil {
                    let equipped=gameSession?.game.sourceMechanics.selectedShip ?? 1
                    let parsed:SourceBakedShipMesh
                    let craftJPEG:Data
                    if equipped==0 {
                        guard let kestrel=SourceKestrel603.load() else {
                            throw SourceError.invalid
                        }
                        parsed=kestrel.mesh
                        craftJPEG=kestrel.jpeg
                    } else if equipped==2 {
                        guard let bastion=SourceBastion606.load() else {
                            throw SourceError.invalid
                        }
                        parsed=bastion.mesh
                        craftJPEG=bastion.jpeg
                    } else {
                        guard equipped==1 else{throw SourceError.invalid}
                        parsed=try SourceBakedShipMesh(
                            data:Self.verified("Vanguard431Source.mesh"))
                        craftJPEG=try Self.verified("Vanguard431Base.jpg")
                    }
                    craftBuffer=try Self.makeBuffer(parsed.vertices,device:device)
                    craftVertexCount=parsed.vertexCount
                    craftEngineSockets491=parsed.engines
                    // One precompiled shell, size taken directly from the
                    // SHA-verified source Vanguard mesh (never a second ship).
                    // A missing visual pipeline must not prevent playing.
                    do {
                        shieldShell145=try SourceShieldShell145(
                            device:device,library:library,
                            sourceMesh:parsed.vertices)
                    } catch {
                        NSLog("TARCZA145: plasma shell renderer unavailable: %@",
                              String(describing:error))
                    }
                    craftTexture=try texLoader.newTexture(
                        data:craftJPEG,options:opts)
                    guard let fighterFragment=library.makeFunction(
                        name:"sector01SourceCraftFragment568") else {
                        throw SourceError.metal
                    }
                    let fighterSpec=MTLRenderPipelineDescriptor()
                    fighterSpec.vertexFunction=v
                    fighterSpec.fragmentFunction=fighterFragment
                    fighterSpec.colorAttachments[0].pixelFormat = .bgra8Unorm
                    fighterSpec.depthAttachmentPixelFormat = .depth32Float
                    craftPipeline=try device.makeRenderPipelineState(descriptor:fighterSpec)
                    // Source GpuShip.cs v491 uses the same 2 source sockets,
                    // 3 layers, 3 planes, 16 segments as Ship.metal.
                    guard let exhaustVertex=library.makeFunction(
                        name:"fighterPlasmaVertex491"),
                          let exhaustFragment=library.makeFunction(
                        name:"fighterPlasmaFragment491")
                    else {throw SourceError.metal}
                    let exhaustSpec=MTLRenderPipelineDescriptor()
                    exhaustSpec.vertexFunction=exhaustVertex
                    exhaustSpec.fragmentFunction=exhaustFragment
                    exhaustSpec.colorAttachments[0].pixelFormat = .bgra8Unorm
                    exhaustSpec.depthAttachmentPixelFormat = .depth32Float
                    exhaustSpec.colorAttachments[0].isBlendingEnabled=true
                    exhaustSpec.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
                    exhaustSpec.colorAttachments[0].destinationRGBBlendFactor = .one
                    exhaustSpec.colorAttachments[0].sourceAlphaBlendFactor = .sourceAlpha
                    exhaustSpec.colorAttachments[0].destinationAlphaBlendFactor = .one
                    craftEnginePipeline491=try device.makeRenderPipelineState(
                        descriptor:exhaustSpec)
                    // Original GpuRobot70: two unique source drone hulls.
                    // Level1 has four kind0 fighters; later missions use
                    // kind1. Each shape is uploaded once, never per actor.
                    for kind in 0...1 {
                        let mesh=kind==0 ? CarbonisShooterMesh71.typeZero()
                                         : CarbonisShooterMesh71.typeOne()
                        let buffer=try Self.makeBuffer(mesh.vertices,device:device)
                        sourceShooters[kind]=(buffer,mesh.ranges)
                    }
                    guard let shooterFragment=library.makeFunction(
                        name:"sector01ShooterFragment71") else {throw SourceError.metal}
                    let shooterSpec=MTLRenderPipelineDescriptor()
                    shooterSpec.vertexFunction=v
                    shooterSpec.fragmentFunction=shooterFragment
                    shooterSpec.colorAttachments[0].pixelFormat = .bgra8Unorm
                    shooterSpec.depthAttachmentPixelFormat = .depth32Float
                    shooterPipeline=try device.makeRenderPipelineState(
                        descriptor:shooterSpec)
                    // Optional original PC586 pickup resources. Failure
                    // retains the existing physical pickup + ring fallback,
                    // without breaking gameplay scene initialization.
                    if let pickupVertex=library.makeFunction(
                        name:"sector01PickupVertex586"),
                       let pickupFragment=library.makeFunction(
                        name:"sector01PickupFragment586") {
                        let originalSpec=MTLRenderPipelineDescriptor()
                        originalSpec.vertexFunction=pickupVertex
                        originalSpec.fragmentFunction=pickupFragment
                        originalSpec.colorAttachments[0].pixelFormat = .bgra8Unorm
                        originalSpec.depthAttachmentPixelFormat = .depth32Float
                        originalSpec.colorAttachments[0].isBlendingEnabled=false
                        pickupPipeline586=try? device.makeRenderPipelineState(
                            descriptor:originalSpec)
                        if pickupPipeline586 != nil {
                            let pickupTextures=MTKTextureLoader(device:device)
                            for kind in SourcePickupModels586.Kind.allCases {
                                if let loaded=SourcePickupMetal586(
                                    kind:kind,device:device,textures:pickupTextures) {
                                    pickupModels586[kind]=loaded
                                }
                            }
                        }
                    }
                    // Original Explosion524.InitExplosion524 catches an
                    // unavailable GPU volume path without hiding the
                    // playable planet. Keep impact sparks/3D metal debris.
                    do {
                        destructionRenderer=try CarbonisExplosion524Renderer(
                            device:device,library:library)
                    } catch {
                        destructionRenderer=nil
                        NSLog("CARBONIS Explosion524 volumetric Metal unavailable: %@",
                              String(describing:error))
                    }
                    if let tracer=library.makeFunction(name:"sector01CombatTracer568") {
                        let tracerSpec=MTLRenderPipelineDescriptor()
                        tracerSpec.vertexFunction=v
                        tracerSpec.fragmentFunction=tracer
                        tracerSpec.colorAttachments[0].pixelFormat = .bgra8Unorm
                        tracerSpec.depthAttachmentPixelFormat = .depth32Float
                        tracerSpec.colorAttachments[0].isBlendingEnabled=true
                        tracerSpec.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
                        tracerSpec.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
                        tracerPipeline=try device.makeRenderPipelineState(
                            descriptor:tracerSpec)
                        let fx=MTLRenderPipelineDescriptor()
                        fx.vertexFunction=v
                        fx.fragmentFunction=tracer
                        fx.colorAttachments[0].pixelFormat = .bgra8Unorm
                        fx.depthAttachmentPixelFormat = .depth32Float
                        fx.colorAttachments[0].isBlendingEnabled=true
                        fx.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
                        fx.colorAttachments[0].destinationRGBBlendFactor = .one
                        // Combat69 + GpuSphere67 use additive depth-tested
                        // blending for both projectiles and ground light.
                        projectilePipeline=try device.makeRenderPipelineState(
                            descriptor:fx)
                        projectileGroundPipeline=projectilePipeline
                    }
                }
                let ds=MTLDepthStencilDescriptor()
                ds.depthCompareFunction = .lessEqual
                ds.isDepthWriteEnabled=true
                guard let d=device.makeDepthStencilState(descriptor:ds)
                else {throw SourceError.metal}
                depth=d
                let effectsDepth=MTLDepthStencilDescriptor()
                effectsDepth.depthCompareFunction = .lessEqual
                effectsDepth.isDepthWriteEnabled=false
                guard let noWrite=device.makeDepthStencilState(
                    descriptor:effectsDepth) else {throw SourceError.metal}
                noDepthWrite=noWrite
                let hudDepth=MTLDepthStencilDescriptor()
                hudDepth.depthCompareFunction = .always
                hudDepth.isDepthWriteEnabled=false
                guard let hudDepthState=device.makeDepthStencilState(descriptor:hudDepth)
                else{throw SourceError.metal}
                hudIconDepth600=hudDepthState
                super.init()
                if gameSession != nil {
                    do {
                        hudPlanetariumMetal600=try HudPlanetariumMetal600(
                            device:device,
                            originalURL:HudPlanetariumAsset600.availableURL())
                        NSLog("HUD602: native Metal planetarium ready — exact original 159-channel scene")
                    } catch {
                        NSLog("HUD602: native Metal planetarium unavailable: %@",
                              String(describing:error))
                    }
                }
                hudIconsAvailable600 = pickupPipeline586 != nil && pickupModels586.count==4
                if hudIconsAvailable600 {
                    DispatchQueue.main.async { [weak gameSession] in
                        gameSession?.setHUD3DIconsReady600(true)
                    }
                }
            }
            /// Rebuild only when PLANETY → JASNOŚĆ EMISJI LAWY changes.
            /// A fresh texture avoids overwriting texels still being sampled
            /// by an in-flight frame; Metal command buffers retain textures
            /// until GPU completion. This command commits before this
            /// frame's render command on the same serial Metal queue.
            private func rebakeCarbonis469(_ newBrightness:Float) {
                let desc=MTLTextureDescriptor.texture2DDescriptor(
                    pixelFormat:.rgba8Unorm,width:carbonisBase469.width,
                    height:carbonisBase469.height,mipmapped:false)
                desc.storageMode = .private
                desc.usage=[.shaderRead,.shaderWrite]
                guard let next=gpu.makeTexture(descriptor:desc),
                      let command=queue.makeCommandBuffer(),
                      let encoder=command.makeComputeCommandEncoder() else {
                    NSLog("CARBONIS 469 live lava rebake unavailable; original texture retained")
                    return
                }
                encoder.setComputePipelineState(carbonisBakePipeline469)
                encoder.setTexture(carbonisBase469,index:0)
                encoder.setTexture(carbonisEmissive469,index:1)
                encoder.setTexture(carbonisIrradiance469,index:2)
                encoder.setTexture(next,index:3)
                var intensity=newBrightness
                encoder.setBytes(&intensity,length:MemoryLayout<Float>.stride,
                                 index:0)
                encoder.dispatchThreads(
                    MTLSize(width:next.width,height:next.height,depth:1),
                    threadsPerThreadgroup:MTLSize(width:8,height:8,depth:1))
                encoder.endEncoding()
                command.commit()
                carbonisCombined469=next
            }

            static func rotateY(_ angle:Float) -> simd_float4x4 {
                let c=cos(angle),s=sin(angle)
                return simd_float4x4(columns:(
                    SIMD4<Float>(c,0,-s,0),SIMD4<Float>(0,1,0,0),
                    SIMD4<Float>(s,0,c,0),SIMD4<Float>(0,0,0,1)))
            }
            static func rotateX(_ angle:Float) -> simd_float4x4 {
                let c=cos(angle),s=sin(angle)
                return simd_float4x4(columns:(
                    SIMD4<Float>(1,0,0,0),SIMD4<Float>(0,c,s,0),
                    SIMD4<Float>(0,-s,c,0),SIMD4<Float>(0,0,0,1)))
            }
            static func previewMVP(_ aspect:Float,_ model:simd_float4x4)
                -> simd_float4x4 {
                let h:Float=1.42,near:Float=0.5,far:Float=30
                let projection=simd_float4x4(columns:(
                    SIMD4<Float>(1/(h*max(aspect,0.35)),0,0,0),
                    SIMD4<Float>(0,1/h,0,0),
                    SIMD4<Float>(0,0,-1/(far-near),0),
                    SIMD4<Float>(0,0,-near/(far-near),1)))
                return projection*model
            }
            /// GpuSphere67.cs:8,63,133: source StampSphere67 placement
            /// and 41/23 degree rock spin rotations. CARBONIS C279 is
            /// already normalized to source outer radius in this renderer.
            static func sourceRockModel(_ rock:SphereAsteroid556)
                -> simd_float4x4 {
                sourceRockModel(rock,visualFactor:1)
            }
            static func sourceRockModel(_ rock:SphereAsteroid556,
                                        visualFactor:Float)
                -> simd_float4x4 {
                let n=Sphere67.normal(rock.position)
                let forward=Sphere67.vector(
                    rock.position,MissionWave568.direction(rock.angle)).normalized
                let right=SphereVector3.cross(forward,n).normalized
                let outer:Float=100*1.4419674
                let shell=outer+15
                let radius=rock.radius*visualFactor*(shell/Sphere67.radius)/outer
                let place=shell/outer
                let placement=simd_float4x4(columns:(
                    SIMD4<Float>(right.x*radius,right.y*radius,right.z*radius,0),
                    SIMD4<Float>(forward.x*radius,forward.y*radius,forward.z*radius,0),
                    SIMD4<Float>(n.x*radius,n.y*radius,n.z*radius,0),
                    SIMD4<Float>(n.x*place,n.y*place,n.z*place,1)))
                let degrees=Float.pi/180
                let spin=rotateX(rock.angle*41*degrees) *
                    rotateY(rock.angle*23*degrees)
                return placement*spin
            }

            /// Original SphereCamera67 / GpuSphere67:420 camera center follows
            /// the player's geodesic position, not an arbitrary spun globe.
            static func viewProjection(_ camera:SphereCamera67,
                                       aspect:Float)->simd_float4x4 {
                let v=SphereCameraView556(camera:camera).viewColumnMajor
                let view=simd_float4x4(columns:(
                    SIMD4<Float>(v[0],v[1],v[2],v[3]),
                    SIMD4<Float>(v[4],v[5],v[6],v[7]),
                    SIMD4<Float>(v[8],v[9],v[10],v[11]),
                    SIMD4<Float>(v[12],v[13],v[14],v[15])))
                let near=SphereProjection556.normalizedNear
                let far=SphereProjection556.normalizedFar
                let focal=SphereProjection556.sourceVerticalFocal
                // GpuIntro41.cs:455 uses 1280×720 (16:9). Keep exactly
                // its horizontal framing on narrower iPad landscape
                // viewports, so C279 terrain AND Atmosphere47 fit together.
                // iPhone viewports >= 16:9 retain the unchanged source
                // vertical focal length. All mission actors share this VP.
                let fitted=MissionViewportFraming568.focals(
                    aspect:aspect,sourceVerticalFocal:focal)
                let projection=simd_float4x4(columns:(
                    SIMD4<Float>(fitted.horizontal,0,0,0),
                    SIMD4<Float>(0,fitted.vertical,0,0),
                    SIMD4<Float>(0,0,far/(near-far),-1),
                    SIMD4<Float>(0,0,near*far/(near-far),0)))
                return projection*view
            }
            static func craftModel(_ flight:SphereFlight67)->simd_float4x4 {
                let stamp=SphereSurfaceStamp556(
                    point:flight.position,angle:flight.flight.visualHeading)
                let v=stamp.columnMajor(size:SphereSurfaceStamp556.sourceCraftRadius)
                let base=simd_float4x4(columns:(
                    SIMD4<Float>(v[0],v[1],v[2],v[3]),
                    SIMD4<Float>(v[4],v[5],v[6],v[7]),
                    SIMD4<Float>(v[8],v[9],v[10],v[11]),
                    SIMD4<Float>(v[12],v[13],v[14],v[15])))
                let attitude=rotateY(flight.flight.visualBank*Float.pi/180) *
                    rotateX(flight.flight.visualPitch*Float.pi/180)
                return base*attitude
            }
            /// EnemyTactics71.cs:84-85 DrawThreatWarnings71:
            /// RingSphere67(b.P,22,OrangeRed) and SphereLine67(b.P,
            /// Offset(b.P,Direction(Aim71)*100),rgba(160,255,100,70)).
            /// Actual surface points, depth tested against C279.
            static func warningVertices(
                _ fighters:[CarbonisCombat568.Shooter])->[Float] {
                let shell=SphereSurfaceStamp556.normalizedShellRadius+0.012
                let ringColor:[Float]=[1.0,0.28,0.12,0.9]
                let lineColor:[Float]=[1.0,0.39,0.27,160.0/255.0]
                var result:[Float]=[]
                func emit(_ at:Vec2,_ rgba:[Float]) {
                    let n=Sphere67.normal(at)
                    result.append(contentsOf:[
                        n.x*shell,n.y*shell,n.z*shell,
                        n.x,n.y,n.z,rgba[0],rgba[1],rgba[2],rgba[3],0,0])
                }
                func quad(_ a:Vec2,_ b:Vec2,_ c:Vec2,_ d:Vec2,
                          _ color:[Float]) {
                    emit(a,color);emit(b,color);emit(c,color)
                    emit(a,color);emit(c,color);emit(d,color)
                }
                for f in fighters where f.telegraph>0 {
                    let origin=f.core.position
                    // Original spherical radius 22. Thin ring with 32
                    // geodesic sections; on-screen source warning distance.
                    for i in 0..<32 {
                        let a=Float(i)*2*Float.pi/32
                        let b=Float(i+1)*2*Float.pi/32
                        let av=Vec2(x:cos(a),y:sin(a))
                        let bv=Vec2(x:cos(b),y:sin(b))
                        quad(Sphere67.offset(origin,by:av*21.3),
                             Sphere67.offset(origin,by:bv*21.3),
                             Sphere67.offset(origin,by:bv*22.7),
                             Sphere67.offset(origin,by:av*22.7),
                             ringColor)
                    }
                    let gun=Vec2(x:cos(f.aim),y:sin(f.aim))
                    let side=Vec2(x:-gun.y,y:gun.x)
                    for j in 0..<20 {
                        let start=Float(j)*5
                        let end=Float(j+1)*5
                        quad(Sphere67.offset(origin,by:gun*start+side*0.7),
                             Sphere67.offset(origin,by:gun*end+side*0.7),
                             Sphere67.offset(origin,by:gun*end-side*0.7),
                             Sphere67.offset(origin,by:gun*start-side*0.7),
                             lineColor)
                    }
                }
                return result
            }

            /// GpuSphere67.cs:438 first-level Supply.Token:
            /// RingSphere67(p.P,4.5f, Color.FromArgb(255,222,118)).
            /// Genuine collectible token locations, not decoration.
            /// Original PC GpuSphere67 legacy visual for tokens, or GLB
            /// fallback when the exact source file failed SHA verification.
            /// Source item GLBs are drawn separately in THIS Metal encoder,
            /// so one collectible is never rendered by both paths.
            /// PC v602 BossTunnelRenderer.DrawCoin: filled gold ellipse,
            /// dark side, bright rim and the original angular Z engraving.
            /// Draw on the same geodesic shell as the existing token ring;
            /// no new pickup instance, collision body or shader is created.
            private static func appendMoneyCoin568(
                _ token:CarbonisCombat568.TokenPickup,scale:Float,
                time:Float,shell:Float,into vertices:inout [Float]) {
                let radius:Float=4.5*scale
                let width=max(radius*0.13,
                              radius*abs(cos(token.angle+time*2.4)))
                let edge=max(radius*0.08,0.24*scale)
                let dark:[Float]=[107/255.0,66/255.0,19/255.0,1]
                let face:[Float]=[241/255.0,169/255.0,48/255.0,1]
                let rim:[Float]=[1,223/255.0,126/255.0,1]
                let recess:[Float]=[153/255.0,93/255.0,24/255.0,1]
                let engraved:[Float]=[1,235/255.0,169/255.0,1]
                func emit(_ x:Float,_ y:Float,_ h:Float,_ color:[Float]) {
                    let surface=Sphere67.offset(token.position,
                                                 by:Vec2(x:x,y:y))
                    let normal=Sphere67.normal(surface)
                    let radius=shell+h
                    vertices.append(contentsOf:[
                        normal.x*radius,normal.y*radius,normal.z*radius,
                        normal.x,normal.y,normal.z,
                        color[0],color[1],color[2],color[3],0,0])
                }
                func triangle(_ a:SIMD2<Float>,_ b:SIMD2<Float>,
                              _ c:SIMD2<Float>,_ h:Float,_ tint:[Float]) {
                    emit(a.x,a.y,h,tint);emit(b.x,b.y,h,tint)
                    emit(c.x,c.y,h,tint)
                }
                func ellipse(_ rx:Float,_ ry:Float,_ h:Float,
                             _ tint:[Float]) {
                    let center=SIMD2<Float>(repeating:0)
                    for i in 0..<24 {
                        let a=Float(i)*Float.pi/12
                        let b=Float(i+1)*Float.pi/12
                        triangle(center,SIMD2(rx*cos(a),ry*sin(a)),
                                 SIMD2(rx*cos(b),ry*sin(b)),h,tint)
                    }
                }
                func outline(_ rx:Float,_ ry:Float,_ stroke:Float,
                             _ h:Float,_ tint:[Float]) {
                    for i in 0..<24 {
                        let a=Float(i)*Float.pi/12
                        let b=Float(i+1)*Float.pi/12
                        let u=SIMD2(rx*cos(a),ry*sin(a))
                        let v=SIMD2(rx*cos(b),ry*sin(b))
                        let innerU=SIMD2((rx-stroke)*cos(a),
                                         (ry-stroke)*sin(a))
                        let innerV=SIMD2((rx-stroke)*cos(b),
                                         (ry-stroke)*sin(b))
                        triangle(u,innerU,v,h,tint)
                        triangle(v,innerU,innerV,h,tint)
                    }
                }
                func line(_ a:SIMD2<Float>,_ b:SIMD2<Float>,
                          _ thickness:Float,_ h:Float,_ tint:[Float]) {
                    let d=b-a
                    let length=simd_length(d)
                    guard length>0.0001 else{return}
                    let offset=SIMD2<Float>(-d.y,d.x)*(thickness/length)
                    triangle(a+offset,a-offset,b+offset,h,tint)
                    triangle(b+offset,a-offset,b-offset,h,tint)
                }
                ellipse(width+edge,radius+edge,0.010,dark)
                ellipse(width,radius,0.014,face)
                outline(width,radius,max(radius*0.10,0.22*scale),
                        0.017,rim)
                if width>radius*0.32 {
                    outline(width*0.70,radius*0.73,
                            max(0.12*scale,radius*0.06),0.020,recess)
                    let x=width*0.28
                    let y=radius*0.37
                    let t=max(0.17*scale,radius*0.085)
                    line(SIMD2(-x,-y),SIMD2(x,-y),t,0.023,engraved)
                    line(SIMD2(x,-y),SIMD2(-x,y),t,0.023,engraved)
                    line(SIMD2(-x,y),SIMD2(x,y),t,0.023,engraved)
                }
            }

            static func tokenVertices(
                _ tokens:[CarbonisCombat568.TokenPickup],
                settings:SourcePickupVisual586=SourcePickupVisual586(),
                time:Float=0)->[Float] {
                let shell=SphereSurfaceStamp556.normalizedShellRadius+0.014
                var result:[Float]=[]
                result.reserveCapacity(tokens.count*24*6*12)
                for token in tokens {
                    let color:[Float]
                    switch token.sourceKind {
                    case .shield?:color=[0.40,1.0,0.86,0.95]
                    case .boost?:color=[0.0,0.9,1.0,0.95]
                    case .energy?:color=[0.0,0.75,1.0,0.95]
                    case .bomb?:color=[1.0,0.27,0.14,0.95]
                    case nil:color=[1,Float(222)/255,Float(118)/255,0.95]
                    }
                    let scale=token.sourceKind.map{
                        settings.visualFactor($0)
                    } ?? settings.moneyFactor
                    let outside:Float=token.sourceKind == .shield
                        ? 17 : token.sourceKind == .boost ? 13 : 4.5
                    let inner=outside*scale*0.93
                    let outer=outside*scale*1.07
                    func emit(_ point:Vec2) {
                        let n=Sphere67.normal(point)
                        result.append(contentsOf:[
                            n.x*shell,n.y*shell,n.z*shell,
                            n.x,n.y,n.z,
                            color[0],color[1],color[2],color[3],0,0])
                    }
                    for i in 0..<24 {
                        let a=Float(i)*2*Float.pi/24
                        let b=Float(i+1)*2*Float.pi/24
                        let da=Vec2(x:cos(a),y:sin(a))
                        let db=Vec2(x:cos(b),y:sin(b))
                        let a1=Sphere67.offset(token.position,by:da*inner)
                        let b1=Sphere67.offset(token.position,by:db*inner)
                        let a2=Sphere67.offset(token.position,by:da*outer)
                        let b2=Sphere67.offset(token.position,by:db*outer)
                        emit(a1);emit(b1);emit(b2)
                        emit(a1);emit(b2);emit(a2)
                    }
                    if token.sourceKind == nil {
                        appendMoneyCoin568(token,scale:scale,time:time,
                                           shell:shell,into:&result)
                    }
                }
                return result
            }

            private func hasOriginalPickupMesh586(
                _ pickup:CarbonisCombat568.TokenPickup)->Bool {
                guard pickupPipeline586 != nil,let kind=pickup.sourceKind
                else{return false}
                return pickupModels586[kind] != nil
            }

            func mtkView(_ view:MTKView,drawableSizeWillChange size:CGSize) {}
            func draw(in view:MTKView) {
                #if NP1160_NATIVE_CORE
                if let nativePass {nativePass.draw(in:view,arena:fxStream568);return}
                #endif
                let entered=ProcessInfo.processInfo.systemUptime
                // A sustained 60->30 Hz drop during firing on iPhone
                // indicates missed draw deadlines. Reduce ONLY the phone
                // gameplay Metal drawable's pixel area (not source geometry,
                // shot SFX, gameplay physics, shader effects or SwiftUI HUD).
                // iPad and the non-gameplay menu preview never enter here.
                if adaptivePhoneCombat568,let session=gameSession {
                    // iPhone-only actual MTKView callbacks, before waiting
                    // for stream buffers, Metal drawable or CPU FX builds.
                    SourcePerformance568.shared.recordPhoneDrawCallback(at:entered)
                    let activeShot=session.shooting ||
                        !session.game.bullets.isEmpty ||
                        !session.game.hostileShots.isEmpty
                    phoneDrawable568.observe(at:entered,
                                             projectilesActive:activeShot)
                    if view.bounds.width>0 && view.bounds.height>0 {
                        // Keep the native UIKit content scale, so iPhone
                        // 15 Pro Max landscape and rotation use the exact
                        // current MTKView aspect rather than a fixed 16:9.
                        let px=phoneDrawable568.drawablePixels(
                            widthPoints:Double(view.bounds.width),
                            heightPoints:Double(view.bounds.height),
                            contentScale:Double(view.contentScaleFactor))
                        if px.width>0 && px.height>0 {
                            if view.autoResizeDrawable {
                                view.autoResizeDrawable=false
                            }
                            let wanted=CGSize(width:px.width,height:px.height)
                            if abs(view.drawableSize.width-wanted.width)>0.5 ||
                               abs(view.drawableSize.height-wanted.height)>0.5 {
                                view.drawableSize=wanted
                            }
                        }
                    }
                }
                // METAL iPhone only: finish the CPU simulation and build
                // source-exact shot/ground-light/explosion triangles BEFORE
                // acquiring a CAMetalDrawable. This avoids holding one of
                // the layer's limited drawable slots during expensive fire
                // geometry construction. iPad keeps the previous order.
                var phoneFX:PhonePreparedFX568?
                var phonePreCPUms:Double=0
                var phoneSimulationMs:Double=0
                if adaptivePhoneCombat568,let session=gameSession {
                    let preparationStart=ProcessInfo.processInfo.systemUptime
                    if preparationStart>=nextVisualReload {
                        visualSettings=CarbonisVisualSettings568.load()
                        fxBudget=CarbonisIOSFXBudget568.load()
                        pickupVisual586=SourcePickupVisual586.load()
                        let newLava=SourceLavaLightSettings287.load()
                        if newLava != lava287 {
                            rebakeCarbonis469(newLava.intensity)
                            lava287=newLava
                        }
                        nextVisualReload=preparationStart+0.25
                    }
                    let physicsStart=ProcessInfo.processInfo.systemUptime
                    session.frame(at:physicsStart)
                    activeRocks=session.game.rocks
                    previousRockFrame=physicsStart
                    phoneSimulationMs=(ProcessInfo.processInfo.systemUptime - physicsStart)*1000

                    let shots=session.game.bullets+session.game.hostileShots
                    let screenSize=view.drawableSize
                    let frameAspect=Float(max(1,screenSize.width) / max(1,screenSize.height))
                    let lightsStart=ProcessInfo.processInfo.systemUptime
                    let ground=CarbonisProjectileFX69.indexedGroundLights(
                        shots,settings:visualSettings,budget:fxBudget)
                    let lightMs=(ProcessInfo.processInfo.systemUptime - lightsStart)*1000

                    let projectileStart=ProcessInfo.processInfo.systemUptime
                    var projectiles=CarbonisProjectileFX69.indexedVertices(
                        shots,camera:session.game.flight.camera,
                        drawableHeight:Float(screenSize.height),
                        glow:fxBudget.drawBulletGlow)
                    let muzzles=CarbonisProjectileFX69.muzzleFlashes(
                        session.game.shooters,
                        camera:session.game.flight.camera,
                        drawableHeight:Float(screenSize.height))
                    if !muzzles.isEmpty {
                        let first=projectiles.vertexCount
                        projectiles.vertices.append(contentsOf:muzzles)
                        for i in first..<projectiles.vertexCount {
                            projectiles.indices.append(UInt32(i))
                        }
                    }
                    let projectileMs=(ProcessInfo.processInfo.systemUptime - projectileStart)*1000

                    var debris=Self.warningVertices(session.game.shooters)
                    debris.append(contentsOf:
                        Self.tokenVertices(
                            session.game.tokenPickups.filter{
                                !hasOriginalPickupMesh586($0)
                            },settings:pickupVisual586,
                             time:session.game.elapsed))
                    let destructionStart=ProcessInfo.processInfo.systemUptime
                    debris.append(contentsOf:
                        CarbonisExplosion524Meshes.vertices(
                            session.game.destruction,
                            time:session.game.elapsed,
                            camera:session.game.flight.camera,
                            aspect:frameAspect,
                            settings:visualSettings,budget:fxBudget))
                    let destructionMs=(ProcessInfo.processInfo.systemUptime - destructionStart)*1000
                    phoneFX=PhonePreparedFX568(
                        ground:ground,projectiles:projectiles,debris:debris,
                        projectileMs:lightMs+projectileMs,
                        destructionMs:destructionMs)
                    phonePreCPUms=(ProcessInfo.processInfo.systemUptime - preparationStart)*1000
                }

                // Wait for the three-in-flight GPU arena BEFORE taking a
                // drawable on iPhone. If drawable/encoder is unavailable,
                // abortFrame must return this acquired semaphore permit.
                // The previous iPad acquire-then-wait sequence is untouched.
                var phoneStreamWaitMs:Double=0
                if adaptivePhoneCombat568 {
                    let streamWaitStart=ProcessInfo.processInfo.systemUptime
                    fxStream568.beginFrame()
                    phoneStreamWaitMs=(ProcessInfo.processInfo.systemUptime - streamWaitStart)*1000
                }
                let drawableRequestStart=ProcessInfo.processInfo.systemUptime
                let requestedDrawable=view.currentDrawable
                let drawableReady=ProcessInfo.processInfo.systemUptime
                guard let drawable=requestedDrawable,
                      let pass=view.currentRenderPassDescriptor,
                      let command=queue.makeCommandBuffer(),
                      let encoder=command.makeRenderCommandEncoder(descriptor:pass)
                else {
                    if adaptivePhoneCombat568 {fxStream568.abortFrame()}
                    return
                }
                if !adaptivePhoneCombat568 {fxStream568.beginFrame()}
                let acquired=ProcessInfo.processInfo.systemUptime
                // Drawable wait excludes command/encoder CPU setup; otherwise
                // a 30 FPS cadence could be incorrectly blamed on drawable.
                let phoneDrawableWaitMs=(drawableReady-drawableRequestStart)*1000
                let phoneCommandSetupMs=(acquired-drawableReady)*1000
                let waitMs=adaptivePhoneCombat568
                    ? phoneStreamWaitMs+phoneDrawableWaitMs
                    : (acquired-entered)*1000
                let now=acquired
                if gameSession != nil && now>=nextVisualReload {
                    // One-shot snapshots previously made all effects
                    // sliders inert until a UIViewRepresentable rebuild.
                    // Reading UserDefaults 4x/s applies changes to the
                    // same live renderer without reloading 3D assets.
                    visualSettings=CarbonisVisualSettings568.load()
                    fxBudget=CarbonisIOSFXBudget568.load()
                    sourceMissionSize580=SourceMissionSize580.load()
                    pickupVisual586=SourcePickupVisual586.load()
                    let newLava=SourceLavaLightSettings287.load()
                    if newLava != lava287 {
                        rebakeCarbonis469(newLava.intensity)
                        lava287=newLava
                    }
                    nextVisualReload=now+0.25
                }
                let physicsStart=ProcessInfo.processInfo.systemUptime
                if let session=gameSession {
                    if !adaptivePhoneCombat568 {
                        session.frame(at:now)
                        activeRocks=session.game.rocks
                    }
                } else if let previous=previousRockFrame {
                    let dt=Float(min(0.05,max(0,now-previous)))
                    for index in activeRocks.indices {activeRocks[index].advance(dt:dt)}
                }
                previousRockFrame=now
                let simulationMs=adaptivePhoneCombat568 ? phoneSimulationMs :
                    (ProcessInfo.processInfo.systemUptime-physicsStart)*1000
                // The iPhone CPU-prepared FX use the same original meshes.
                // Count their actual build time in existing FX CPU metrics.
                var projectileMeshMs:Double=phoneFX?.projectileMs ?? 0
                var destructionMeshMs:Double=phoneFX?.destructionMs ?? 0
                let t=Float(now-started)
                var model=matrix_identity_float4x4
                if gameSession == nil {
                    model.columns.3.z = -5
                    let orbit=Self.rotateX(-0.24+pitchOffset) *
                        Self.rotateY(t*0.22+yawOffset)
                    model=model*orbit
                }
                let size=view.drawableSize
                let aspect=Float(max(1,size.width)/max(1,size.height))
                let visibilityFrame=gameSession.map {
                    SphereCameraView556(camera:$0.game.flight.camera)
                }
                let vp:simd_float4x4?=gameSession.map {
                    Self.viewProjection($0.game.flight.camera,aspect:aspect)
                }
                // Glow #2 and PLANETY #55-#57 changed in the mission pause
                // settings apply to this live renderer. Same integer
                // revision check as PC602HomeScene291; JSON is decoded only
                // after a save, never on unchanged frames.
                let planetFxRevision=UserDefaults.standard.integer(
                    forKey:SourcePlanetGraphicsSettings568.revisionKey)
                if planetFxRevision != planetFxRevision568 {
                    planetFx568=SourcePlanetGraphicsSettings568.load()
                    planetFxRevision568=planetFxRevision
                }
                // Original GpuSphere67.cs:420:
                // clear -> IntroSky(24 far clouds, three real distant
                // planets, black hole, 12 near clouds, 1500 stars and
                // 5 rays) -> DrawPlanetSolid -> DrawCombatResearchWreck214.
                // Sky has depth ALWAYS/no writes; source terrain has
                // normal depth test and occludes the distant objects.
                if let session=gameSession,let sourceVP=vp {
                    sourceSky568?.draw(
                        encoder:encoder,camera:session.game.flight.camera,
                        vp:sourceVP,time:session.game.elapsed,
                        aspect:aspect,drawableHeight:Float(size.height),
                        glow:planetFx568.glowEnabled,nebula:true,rays:true)
                }
                // Only the combat planet takes the v523 radius transform;
                // NewHome290 and the PlanetScreen preview are separate.
                let terrainModel=gameSession == nil ? model :
                    simd_float4x4(diagonal:SIMD4<Float>(
                        missionTerrainScale523,missionTerrainScale523,
                        missionTerrainScale523,1))
                var uniforms=Uniforms(mvp:vp.map{$0*terrainModel} ??
                                       Self.previewMVP(aspect,terrainModel),
                                       model:terrainModel)
                // PlanetScreen draws the additive ring BEFORE terrain,
                // while sphere combat draws only its 3D atmosphere cap.
                if gameSession == nil && planetFx568.glowEnabled {
                    let sourceRadius:Float = 1 / missionTerrainScale523
                    var haloCenterScale=SIMD4<Float>(
                        0,0,sourceRadius/(1.42*max(0.35,aspect)),
                        sourceRadius/1.42)
                    encoder.setRenderPipelineState(planetGlowPipeline)
                    encoder.setDepthStencilState(noDepthWrite)
                    encoder.setVertexBuffer(planetGlowBuffer,offset:0,index:0)
                    encoder.setVertexBytes(&haloCenterScale,
                        length:MemoryLayout<SIMD4<Float>>.stride,index:1)
                    encoder.drawPrimitives(type:.triangle,vertexStart:0,
                        vertexCount:planetGlowCount)
                }
                let sourceSun=planetFx568.sourceSun(
                    gameSession?.game.elapsed ?? t)
                uniforms.planetSunNight=SIMD4<Float>(
                    sourceSun.0,sourceSun.1,sourceSun.2,sourceSun.3)
                uniforms.lavaBoost287=lava287.intensity
                encoder.setRenderPipelineState(pipeline)
                encoder.setDepthStencilState(depth)
                // iOS-only optimization, NOT a Windows raster-state copy:
                // original Windows GpuPlanet.cs DrawCarbonis277:251 calls
                // disable(GL_CULL_FACE), preserving double-sided rendering.
                // Source C279: all 270249 triangles have outward winding.
                // We cull rear-facing surfaces on iOS to reduce the heavy
                // planet cost; visual parity on actual devices is NOT proven.
                // Restore .none for all other geometry.
                encoder.setFrontFacing(.counterClockwise)
                encoder.setCullMode(.back)
                encoder.setVertexBuffer(vertexBuffer,offset:0,index:0)
                // One sampled RGBA texture, as in source PC v469.
                // No recurring emission/irradiance fetches in gameplay.
                encoder.setFragmentTexture(carbonisCombined469,index:0)
                encoder.setVertexBytes(&uniforms,
                    length:MemoryLayout<Uniforms>.stride,index:1)
                encoder.setFragmentBytes(&uniforms,
                    length:MemoryLayout<Uniforms>.stride,index:1)
                encoder.drawIndexedPrimitives(type:.triangle,indexCount:803712,
                    indexType:.uint32,indexBuffer:indexBuffer,indexBufferOffset:0)
                uniforms.material=1
                encoder.setVertexBytes(&uniforms,
                    length:MemoryLayout<Uniforms>.stride,index:1)
                encoder.setFragmentBytes(&uniforms,
                    length:MemoryLayout<Uniforms>.stride,index:1)
                encoder.drawIndexedPrimitives(type:.triangle,indexCount:7035,
                    indexType:.uint32,indexBuffer:indexBuffer,
                    indexBufferOffset:803712*MemoryLayout<UInt32>.stride)
                // Remaining original mixed-winding procedural meshes and
                // camera-facing quads are independent of planet winding.
                encoder.setCullMode(.none)
                if planetFx568.glowEnabled {
                    let atmosphereModel:simd_float4x4
                    if let session=gameSession {
                        // Windows GpuPlanet.cs Atmosphere47 faces the eye.
                        // The source SphereCameraView556 already defines
                        // the normalized orbit camera's real local axes.
                        let f=SphereCameraView556(
                            camera:session.game.flight.camera)
                        atmosphereModel=simd_float4x4(columns:(
                            SIMD4<Float>(f.right.x,f.right.y,f.right.z,0),
                            SIMD4<Float>(f.up.x,f.up.y,f.up.z,0),
                            SIMD4<Float>(f.back.x,f.back.y,f.back.z,0),
                            SIMD4<Float>(0,0,0,1)))
                    } else {
                        var origin=matrix_identity_float4x4
                        origin.columns.3.z = -5
                        let sourceRadius:Float = 1 / missionTerrainScale523
                        atmosphereModel=origin*simd_float4x4(
                            diagonal:SIMD4<Float>(
                                sourceRadius,sourceRadius,sourceRadius,1))
                    }
                    var capMVP=vp.map{$0*atmosphereModel} ??
                        Self.previewMVP(aspect,atmosphereModel)
                    encoder.setRenderPipelineState(planetAtmospherePipeline)
                    encoder.setDepthStencilState(noDepthWrite)
                    encoder.setVertexBuffer(
                        planetAtmosphereBuffer,offset:0,index:0)
                    encoder.setVertexBytes(&capMVP,
                        length:MemoryLayout<simd_float4x4>.stride,index:1)
                    encoder.drawPrimitives(type:.triangle,vertexStart:0,
                        vertexCount:planetAtmosphereCount)
                    encoder.setDepthStencilState(depth)
                }

                // Windows GpuSphere67.cs:420: AFTER atmosphere and
                // BEFORE ground effects/rocks/ship, original detailed
                // station wreck is anchored 900 units along the ringed
                // sky-planet vector with camera right/up offsets 80/52.
                // The "drift" is camera-relative exactly as in source,
                // not a newly invented independent NPC or flying ship.
                if let session=gameSession,let cameraMatrix=vp {
                    sourceWreck214?.draw(encoder:encoder,
                        camera:session.game.flight.camera,
                        vp:cameraMatrix,time:session.game.elapsed,
                        sourceSun:SIMD4<Float>(
                            sourceSun.0,sourceSun.1,
                            sourceSun.2,sourceSun.3))
                }

                // Original GpuSphere67.DrawProjectileGroundLights170:
                // source four colored radial lights on the planet surface,
                // brightness/color/mixing follow the saved settings.
                if let session=gameSession,let cameraMatrix=vp,
                   let groundPipeline=projectileGroundPipeline {
                    let lightMesh:CarbonisIndexedFXMesh568
                    if let prepared=phoneFX {
                        lightMesh=prepared.ground
                    } else {
                        let groundMeshStarted=ProcessInfo.processInfo.systemUptime
                        lightMesh=CarbonisProjectileFX69.indexedGroundLights(
                            session.game.bullets+session.game.hostileShots,
                            settings:visualSettings,budget:fxBudget)
                        projectileMeshMs+=(ProcessInfo.processInfo.systemUptime -
                                           groundMeshStarted)*1000
                    }
                    if lightMesh.indexCount>0,
                       let verts=fxStream568.upload(
                           lightMesh.vertices,as:.groundVertices),
                       let index=fxStream568.upload(
                           lightMesh.indices,as:.groundIndices) {
                        uniforms=Uniforms(mvp:cameraMatrix,
                            model:matrix_identity_float4x4,
                            material:2,glow:1)
                        encoder.setDepthStencilState(noDepthWrite)
                        encoder.setRenderPipelineState(groundPipeline)
                        encoder.setVertexBuffer(verts,offset:0,index:0)
                        encoder.setVertexBytes(&uniforms,
                            length:MemoryLayout<Uniforms>.stride,index:1)
                        encoder.setFragmentBytes(&uniforms,
                            length:MemoryLayout<Uniforms>.stride,index:1)
                        encoder.drawIndexedPrimitives(type:.triangle,
                            indexCount:lightMesh.indexCount,indexType:.uint32,
                            indexBuffer:index,indexBufferOffset:0)
                        encoder.setDepthStencilState(depth)
                    }
                }

                // GpuRockInstancing75: one Metal draw per visible *shape*.
                // Individual source model/MVP and 960-vertex procedural
                // geometry are preserved; Physics68 and combat are untouched.
                if !activeRocks.isEmpty {
                    var groups:[Int:[Uniforms]]=[:]
                    for rock in activeRocks {
                        if let visibilityFrame,
                           !SourceVisibleSurface73.possiblyVisible(
                               rock.position,
                               worldRadius:SourceVisibleSurface73.rockWorldRadius(rock),
                               camera:visibilityFrame,aspect:aspect) {
                            continue
                        }
                        let shape=CarbonisRockGeometry568.shape(for:rock)
                        if rockBuffers[shape] == nil {
                            // Physics68 splits create new source shapes; cache once.
                            let mesh=CarbonisRockGeometry568.vertices(shape:shape)
                            rockBuffers[shape]=mesh.withUnsafeBytes { bytes in
                                bytes.baseAddress.flatMap {
                                    gpu.makeBuffer(bytes:$0,length:bytes.count,options:[])
                                }
                            }
                        }
                        guard rockBuffers[shape] != nil else {continue}
                        let rockMatrix=model*Self.sourceRockModel(
                            rock,visualFactor:sourceMissionSize580.rockFactor)
                        let rockUniforms=Uniforms(
                            mvp:vp.map{$0*rockMatrix} ??
                                Self.previewMVP(aspect,rockMatrix),
                            model:rockMatrix,material:2,glow:0)
                        groups[shape,default:[]].append(rockUniforms)
                    }
                    if !groups.isEmpty {
                        var instances:[Uniforms]=[]
                        instances.reserveCapacity(activeRocks.count)
                        var batches:[(shape:Int,start:Int,count:Int)]=[]
                        for shape in groups.keys.sorted() {
                            guard let records=groups[shape] else {continue}
                            batches.append((shape,instances.count,records.count))
                            instances.append(contentsOf:records)
                        }
                        if let gpuInstances=fxStream568.upload(
                            instances,as:.rockInstances) {
                            encoder.setRenderPipelineState(rockPipeline)
                            for batch in batches {
                                guard let vertex=rockBuffers[batch.shape] else {continue}
                                let offset=batch.start*MemoryLayout<Uniforms>.stride
                                encoder.setVertexBuffer(vertex,offset:0,index:0)
                                encoder.setVertexBuffer(gpuInstances,offset:offset,index:1)
                                encoder.setFragmentBuffer(gpuInstances,offset:offset,index:1)
                                encoder.drawPrimitives(type:.triangle,vertexStart:0,
                                    vertexCount:CarbonisRockGeometry568.sourceVertexCount,
                                    instanceCount:batch.count)
                            }
                        } else {
                            // The original render path remains available on
                            // allocation failure rather than dropping rocks.
                            encoder.setRenderPipelineState(rockFallbackPipeline)
                            for batch in batches {
                                guard let vertex=rockBuffers[batch.shape] else {continue}
                                encoder.setVertexBuffer(vertex,offset:0,index:0)
                                for i in batch.start..<(batch.start+batch.count) {
                                    var original=instances[i]
                                    encoder.setVertexBytes(&original,
                                        length:MemoryLayout<Uniforms>.stride,index:1)
                                    encoder.setFragmentBytes(&original,
                                        length:MemoryLayout<Uniforms>.stride,index:1)
                                    encoder.drawPrimitives(type:.triangle,
                                        vertexStart:0,
                                        vertexCount:CarbonisRockGeometry568.sourceVertexCount)
                                }
                            }
                        }
                    }
                }
                // GpuRobot70.DrawShooter71: kind0/1 independently authored
                // original source meshes. Unported kinds2–5 are not faked.
                if let session=gameSession,let worldView=vp,
                   let shooterPipeline=shooterPipeline {
                    encoder.setRenderPipelineState(shooterPipeline)
                    for enemy in session.game.shooters {
                        if let visibilityFrame,
                           !SourceVisibleSurface73.possiblyVisible(
                               enemy.core.position,
                               worldRadius:SourceVisibleSurface73.shooterWorldRadius(),
                               camera:visibilityFrame,aspect:aspect) {
                            continue
                        }
                        guard let shooter=sourceShooters[enemy.core.type] else {
                            continue
                        }
                        encoder.setVertexBuffer(shooter.buffer,offset:0,index:0)
                        let stamp=SphereSurfaceStamp556(
                            point:enemy.core.position,angle:enemy.aim)
                        let pose=stamp.columnMajor(
                            size:9*sourceMissionSize580.enemyFactor)
                        let matrix=simd_float4x4(columns:(
                            SIMD4<Float>(pose[0],pose[1],pose[2],pose[3]),
                            SIMD4<Float>(pose[4],pose[5],pose[6],pose[7]),
                            SIMD4<Float>(pose[8],pose[9],pose[10],pose[11]),
                            SIMD4<Float>(pose[12],pose[13],pose[14],pose[15])))
                        // GpuRobot70.ShooterMesh71: a telegraphed shot
                        // enlarges ONLY emissive cores material 5/6 by 15%.
                        // The rest of the original hull remains unchanged.
                        let brightCore=matrix * simd_float4x4(
                            diagonal:SIMD4<Float>(1.15,1.15,1.15,1))
                        for (material,range) in shooter.ranges.enumerated()
                            where !range.isEmpty {
                            let showWarning=enemy.telegraph>0 &&
                                (material==5 || material==6)
                            let partMatrix=showWarning ? brightCore : matrix
                            uniforms=Uniforms(
                                mvp:worldView*partMatrix,model:partMatrix,
                                material:UInt32(material),glow:0)
                            encoder.setVertexBytes(&uniforms,
                                length:MemoryLayout<Uniforms>.stride,index:1)
                            encoder.setFragmentBytes(&uniforms,
                                length:MemoryLayout<Uniforms>.stride,index:1)
                            encoder.drawPrimitives(
                                type:.triangle,vertexStart:range.lowerBound,
                                vertexCount:range.count)
                        }
                    }
                }
                // Render the exact default VANGUARD v568 craft alongside
                // its moving CARBONIS sphere; use real source mesh and UV.
                if let session=gameSession,
                   let buffer=craftBuffer,
                   let texture=craftTexture,
                   let fighterPipeline=craftPipeline,
                   let worldView=vp {
                    // Windows/src/GpuSphere67.cs CraftSphere67 applies the
                    // visual MissionShipScale472 AFTER source StampSphere67.
                    // Reuse this very same model for exhaust sockets 491,
                    // without touching collision size or geodesic movement.
                    let revision=UserDefaults.standard.integer(
                        forKey:SourceShipScale472.revisionKey)
                    if revision != shipScaleRevision472 {
                        shipScale472=SourceShipScale472.load()
                        shipScaleRevision472=revision
                    }
                    let pct=shipScale472.missionFactor
                    let shipMatrix=Self.craftModel(session.game.flight) *
                        simd_float4x4(diagonal:SIMD4<Float>(pct,pct,pct,1))
                    uniforms=Uniforms(mvp:worldView*shipMatrix,
                                      model:shipMatrix,material:2,glow:0)
                    encoder.setRenderPipelineState(fighterPipeline)
                    encoder.setVertexBuffer(buffer,offset:0,index:0)
                    encoder.setVertexBytes(&uniforms,
                        length:MemoryLayout<Uniforms>.stride,index:1)
                    encoder.setFragmentBytes(&uniforms,
                        length:MemoryLayout<Uniforms>.stride,index:1)
                    encoder.setFragmentTexture(texture,index:0)
                    encoder.drawPrimitives(type:.triangle,vertexStart:0,
                                           vertexCount:craftVertexCount)
                    // GpuSphere67.CraftSphere67 draws v491 exhaust at the
                    // exact craft transform, with max(.12, VisualPower298).
                    if let enginePipeline=craftEnginePipeline491 {
                        let engines=craftEngineSockets491
                        var exhaust=EngineUniforms491(
                            mvp:worldView*shipMatrix,
                            engine0:SIMD4<Float>(engines[0].x,
                                engines[0].y,engines[0].z,0),
                            engine1:SIMD4<Float>(engines[1].x,
                                engines[1].y,engines[1].z,0),
                            frame:SIMD4<Float>(session.game.elapsed,
                                max(0.12,session.game.flight.flight.visualPower),
                                IntroEnginePlasma491.visualSize,0))
                        encoder.setRenderPipelineState(enginePipeline)
                        encoder.setDepthStencilState(noDepthWrite)
                        encoder.setVertexBytes(&exhaust,
                            length:MemoryLayout<EngineUniforms491>.stride,index:0)
                        encoder.drawPrimitives(type:.triangle,vertexStart:0,
                            vertexCount:IntroEnginePlasma491.vertexCount)
                        encoder.setDepthStencilState(depth)
                    }
                    // Only genuine manually held Tarcza145: no passive
                    // shield charge, no HUD impostor and no simulation
                    // change. Draw a transparent world-space plasma dome
                    // around the ACTUAL Vanguard on the same draw encoder.
                    if session.game.tarcza145.active,
                       let shieldShell145 {
                        let source=session.game.tarcza145
                        let eye=SphereCameraView556(
                            camera:session.game.flight.camera).eye
                        encoder.setDepthStencilState(noDepthWrite)
                        shieldShell145.draw(
                            encoder:encoder,
                            viewProjection:worldView,
                            shipMatrix:shipMatrix,
                            cameraEye:eye,
                            time:session.game.elapsed,
                            energy:source.energy,
                            flash:source.flash)
                        encoder.setDepthStencilState(depth)
                    }
                }
                // Windows PC586 PickupGlbModels.cs: one original mesh and
                // texture per Supply kind, drawn in the existing CARBONIS
                // Metal pass with the same sphere projection/depth as actors.
                // Do not change the native coin renderer or touch HUD.
                if let session=gameSession,let worldView=vp,
                   let pickupPipeline=pickupPipeline586,
                   !pickupModels586.isEmpty {
                    encoder.setDepthStencilState(depth)
                    encoder.setRenderPipelineState(pickupPipeline)
                    // All four original GLB materials are doubleSided.
                    encoder.setCullMode(.none)
                    for pickup in session.game.tokenPickups {
                        guard let kind=pickup.sourceKind,
                              let model=pickupModels586[kind] else{continue}
                        let size = kind.sourceBaseSize * pickupVisual586.visualFactor(kind)
                        if let visibilityFrame,
                           !SourceVisibleSurface73.possiblyVisible(
                            pickup.position,
                            worldRadius: size * SphereSurfaceStamp556.normalizedScalePerArcUnit * 1.8,
                            camera:visibilityFrame,aspect:aspect) {
                            continue
                        }
                        let stamp=SphereSurfaceStamp556(
                            point:pickup.position,angle:pickup.angle)
                        let pose=stamp.columnMajor(size:size)
                        let placement=simd_float4x4(columns:(
                            SIMD4<Float>(pose[0],pose[1],pose[2],pose[3]),
                            SIMD4<Float>(pose[4],pose[5],pose[6],pose[7]),
                            SIMD4<Float>(pose[8],pose[9],pose[10],pose[11]),
                            SIMD4<Float>(pose[12],pose[13],pose[14],pose[15])))
                        // Original GpuRenderer.DrawItemGlbs uses local
                        // shipTranslate(0,-.5,0) for upright centered GLB.
                        var shift=matrix_identity_float4x4
                        shift.columns.3.y = -0.5
                        let instance=placement*shift
                        uniforms=Uniforms(
                            mvp:worldView*instance,model:instance,
                            material:2,glow:pickupVisual586.addedFill)
                        encoder.setVertexBuffer(model.triangles,offset:0,index:0)
                        encoder.setVertexBytes(&uniforms,
                            length:MemoryLayout<Uniforms>.stride,index:1)
                        encoder.setFragmentTexture(model.skin,index:0)
                        encoder.drawPrimitives(type:.triangle,vertexStart:0,
                            vertexCount:model.vertexCount)
                    }
                }

                // Windows GpuSphere67.cs:433 calls volume explosion
                // immediately before projectile/debris visual effects.
                if let session=gameSession,let worldView=vp,
                   let explosion=destructionRenderer {
                    explosion.render(session.game.destruction,
                        time:session.game.elapsed,
                        camera:session.game.flight.camera,
                        vp:worldView,settings:visualSettings,
                        aspect:aspect,
                        budget:fxBudget,into:encoder)
                }
                if let session=gameSession,let tracer=tracerPipeline,
                   let cameraMatrix=vp {
                    let shots=session.game.bullets+session.game.hostileShots
                    // Combat69: source player/hostile projectiles are six
                    // segment, three-layer geodesic luminous ribbons
                    // with true constant-pixel round 3D projectile cores.
                    if let fxPipeline=projectilePipeline {
                        let fx:CarbonisIndexedFXMesh568
                        if let prepared=phoneFX {
                            fx=prepared.projectiles
                        } else {
                            let projectileMeshStarted=ProcessInfo.processInfo.systemUptime
                            var original=CarbonisProjectileFX69.indexedVertices(
                                shots,camera:session.game.flight.camera,
                                drawableHeight:Float(view.drawableSize.height),
                                glow:fxBudget.drawBulletGlow)
                            // Source enemy muzzle flashes retain all 24 slices.
                            let muzzles=CarbonisProjectileFX69.muzzleFlashes(
                                session.game.shooters,
                                camera:session.game.flight.camera,
                                drawableHeight:Float(view.drawableSize.height))
                            if !muzzles.isEmpty {
                                let first=original.vertexCount
                                original.vertices.append(contentsOf:muzzles)
                                for i in first..<original.vertexCount {
                                    original.indices.append(UInt32(i))
                                }
                            }
                            projectileMeshMs+=(ProcessInfo.processInfo.systemUptime -
                                               projectileMeshStarted)*1000
                            fx=original
                        }
                        if fx.indexCount>0,
                           let verts=fxStream568.upload(
                               fx.vertices,as:.projectileVertices),
                           let indices=fxStream568.upload(
                               fx.indices,as:.projectileIndices) {
                            uniforms=Uniforms(mvp:cameraMatrix,
                                model:matrix_identity_float4x4,
                                material:2,glow:1)
                            encoder.setRenderPipelineState(fxPipeline)
                            encoder.setDepthStencilState(noDepthWrite)
                            encoder.setVertexBuffer(verts,offset:0,index:0)
                            encoder.setVertexBytes(&uniforms,
                                length:MemoryLayout<Uniforms>.stride,index:1)
                            encoder.setFragmentBytes(&uniforms,
                                length:MemoryLayout<Uniforms>.stride,index:1)
                            encoder.drawIndexedPrimitives(type:.triangle,
                                indexCount:fx.indexCount,indexType:.uint32,
                                indexBuffer:indices,indexBufferOffset:0)
                            encoder.setDepthStencilState(depth)
                        }
                    }
                    let values:[Float]
                    if let prepared=phoneFX {
                        values=prepared.debris
                    } else {
                        var original=Self.warningVertices(session.game.shooters)
                        original.append(contentsOf:Self.tokenVertices(
                            session.game.tokenPickups.filter{
                                !hasOriginalPickupMesh586($0)
                            },settings:pickupVisual586,
                             time:session.game.elapsed))
                        // Original particle bursts, CombatPieces125 and
                        // Explosion524 shards on unchanged iPad path.
                        let destructionMeshStarted=ProcessInfo.processInfo.systemUptime
                        original.append(contentsOf:
                            CarbonisExplosion524Meshes.vertices(
                                session.game.destruction,
                                time:session.game.elapsed,
                                camera:session.game.flight.camera,
                                aspect:aspect,
                                settings:visualSettings,budget:fxBudget))
                        destructionMeshMs=(ProcessInfo.processInfo.systemUptime -
                                             destructionMeshStarted)*1000
                        values=original
                    }
                    if !values.isEmpty,
                       let buffer=fxStream568.upload(
                           values,as:.debrisVertices) {
                        uniforms=Uniforms(mvp:cameraMatrix,
                                          model:matrix_identity_float4x4,
                                          material:2,glow:1)
                        encoder.setRenderPipelineState(tracer)
                        encoder.setVertexBuffer(buffer,offset:0,index:0)
                        encoder.setVertexBytes(&uniforms,
                            length:MemoryLayout<Uniforms>.stride,index:1)
                        encoder.setFragmentBytes(&uniforms,
                            length:MemoryLayout<Uniforms>.stride,index:1)
                        encoder.drawPrimitives(type:.triangle,vertexStart:0,
                                               vertexCount:values.count/12)
                    }
                }
                // PC v602 HudGlbAssets animated models and the four
                // native icon GLBs sample ONE monotonic render clock.
                // The separate plasma ribbon retains Game.Elapsed.
                let hudRenderTime600=ProcessInfo.processInfo.systemUptime-started
                // 4 HUD GLBs reuse existing resident world-pickup geometry,
                // textures and pipeline. No second GPU upload or drawables.
                if let session=gameSession,
                   hudIconsAvailable600,
                   let pickupPipeline=pickupPipeline586 {
                    let width=Float(view.drawableSize.width)
                    let height=Float(view.drawableSize.height)
                    if width>1 && height>1 {
                        let screen=session.currentHudRenderState600()
                        let hudLayout600=screen.layout
                        let viewport=CombatHUDViewport568(
                            width:Double(view.bounds.width),
                            height:Double(view.bounds.height),
                            safeLeft:screen.insets.left,
                            safeRight:screen.insets.right,
                            safeTop:screen.insets.top,
                            safeBottom:screen.insets.bottom)
                        encoder.setDepthStencilState(hudIconDepth600)
                        encoder.setRenderPipelineState(pickupPipeline)
                        encoder.setCullMode(.none)
                        for (index,kind) in HudPickupTransform600.order.enumerated() {
                            let id=HudPickupTransform600.widgetIDs[index]
                            guard let widget=hudLayout600.widget(id),
                                  widget.visible,
                                  let asset=pickupModels586[kind],
                                  let animation=hudIconMotion600.evaluate(
                                      index:index,seconds:hudRenderTime600,
                                      motion:screen.pose),
                                  let icon=HudPickupTransform600.sample(
                                    index:index,time:Float(hudRenderTime600.truncatingRemainder(dividingBy:3600)),
                                    pose:screen.pose,
                                    drawableWidth:width,drawableHeight:height,
                                    widget:widget,viewport:viewport,
                                    animation:animation)
                            else{continue}
                            var settings=Uniforms(
                                mvp:HudPickupTransform600.mvp(
                                    icon,width:width,height:height),
                                model:HudPickupTransform600.model(icon),
                                material:2,glow:pickupVisual586.addedFill)
                            encoder.setVertexBuffer(asset.triangles,offset:0,index:0)
                            encoder.setVertexBytes(&settings,
                                length:MemoryLayout<Uniforms>.stride,index:1)
                            encoder.setFragmentTexture(asset.skin,index:0)
                            encoder.drawPrimitives(type:.triangle,vertexStart:0,
                                                   vertexCount:asset.vertexCount)
                        }
                    }
                }
                encoder.endEncoding()
                // The planetarium owns a NEW depth-isolated *HUD* pass over
                // the already-rendered Metal drawable. World camera, actors,
                // pickups and their 4 HUD icons are NOT moved or modified.
                if let session=gameSession,
                   let planetarium=hudPlanetariumMetal600 {
                    let snapshot=session.currentHudRenderState600()
                    let visual=session.currentHudVisual600()
                    let screen=CombatHUDViewport568(
                        width:Double(view.bounds.width),
                        height:Double(view.bounds.height),
                        safeLeft:snapshot.insets.left,
                        safeRight:snapshot.insets.right,
                        safeTop:snapshot.insets.top,
                        safeBottom:snapshot.insets.bottom)
                    planetarium.render(
                        command:command,drawable:drawable,
                        depthTexture:view.depthStencilTexture,
                        layout:snapshot.layout,viewport:screen,
                        pose:snapshot.pose,
                        seconds:hudRenderTime600,capsules:visual.capsules)
                }
                command.present(drawable)
                if !proofScheduled &&
                    ProcessInfo.processInfo.environment["ASTEROIDY_W3_MENU_VERIFY"]=="1" {
                    proofScheduled=true
                    command.addCompletedHandler { completed in
                        let proof:[String:Any] = [
                            "source":"v568-C279-CARBONIS-L1-original-indexed",
                            "gpuCommandBufferCompleted":completed.status == .completed,
                            "triangles":270249,"sourceUniqueVertices":137067,
                            "sourceIndices":810747,
                            "sourceMaterialGroups":2,
                            "sourceRockMeshes":self.activeRocks.count,
                            "sourceRockMeshVerticesPerObject":CarbonisRockGeometry568.sourceVertexCount,
                            "sourceRockUpdateRoutine":"SphereAsteroid556.advance",
                            "enemyAIIntegrated":true,
                            "sourceShooterType0Geometry":"ShipMesh0-BossMesh65-drone",
                            "nativeMissionPlayable":false
                        ]
                        OriginalRenderProofWriter568.save(
                            proof,filename:"ASTEROIDY_CARBONIS_L1_GPUProof.json")
                    }
                }
                if gameSession != nil {
                    SourcePerformance568.shared.recordCPU(
                        workMs:(ProcessInfo.processInfo.systemUptime-acquired)*1000 +
                            (adaptivePhoneCombat568 ? phonePreCPUms+phoneCommandSetupMs : 0),
                        simulationMs:simulationMs,waitMs:waitMs,
                        projectileMeshMs:projectileMeshMs,
                        destructionMeshMs:destructionMeshMs,
                        // Only iPhone sends separated observable waits.
                        drawableWaitMs:adaptivePhoneCombat568
                            ? phoneDrawableWaitMs : nil,
                        streamWaitMs:adaptivePhoneCombat568
                            ? phoneStreamWaitMs : nil)
                    SourcePerformance568.shared.watch(command)
                }
                fxStream568.completeFrame(command)
                command.commit()
            }
        }
    }
}
