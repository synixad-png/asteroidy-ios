import Foundation
import CryptoKit
import MetalKit
import simd
#if NP1160_NATIVE_CORE
import NP1160Core
#endif

/// REAL original PC v602 Vanguard431 ShipType=1 in HomeScene291.
/// Source proof: original v602 Vanguard431.Mesh gzip decompresses to
/// SHA256 f5d6d0107437fa54c3e8505f9adfbf6143cc877cb970eef687603609e26f9f4a;
/// its BaseColor JPEG SHA256 is 2945f711a6b559bfb5fdfb79750a2f2f77e2071aa5f3f4173eb450bce81b8b95.
/// The same two authentic assets were already staged for native W3 preview;
/// no replacement/GLB copy or second vertex decoder is added.
///
/// PC Vanguard431.TryApply puts *all* GPU vertices in material group 0.
/// Therefore the exact existing sourceVanguardVertex431 and
/// sourceVanguardTexturedToonFragment431 cover the full original hull.
///
/// Current scope: actual geometry/UV/baseColor/toon and game-driven pose.
/// The original GpuShip.DrawFighterMesh plasma jets and
/// DrawCraftModules95 remain separate, explicitly unported passes.
final class SourceHomeVanguard431 {
    enum SourceError:Error {case missing,checksum,metal}
    private struct Uniforms {
        var mvp:simd_float4x4
        var model:simd_float4x4
        var eyeView:simd_float4x4
    }
    private struct PlasmaUniforms491 {
        var mvp:simd_float4x4
        var engine0:SIMD4<Float>
        var engine1:SIMD4<Float>
        var timePowerSideSize:SIMD4<Float>
    }
    let shipType:Int
    private let pipeline:MTLRenderPipelineState
    private let plasmaPipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    private let plasmaDepth:MTLDepthStencilState
    private let engine0:SIMD4<Float>
    private let engine1:SIMD4<Float>
    private let buffer:MTLBuffer
    private let texture:MTLTexture
    private let count:Int
    #if NP1160_NATIVE_CORE
    private var nativePBR:NP1160PilotMetal?
    private var reflectedPlasma,tunnelPlasma:MTLRenderPipelineState?
    private var portalHull,portalMirrorHull,portalTunnelHull,startupHull:MTLRenderPipelineState?
    #if NP1160_NATIVE_CORE
    var sourceLighting=NP1160SourceLightingSettings()
    #endif
    private struct PortalCraftU{var shadowModel:simd_float4x4;var centerRadius,settings:SIMD4<Float>}
    var nativeRock:MTLTexture?{nativePBR?.rock}
    #endif

    private static func verified(_ name:String,_ ext:String,
                                 _ expected:String) throws->(Data,URL) {
        guard let url=Bundle.main.url(forResource:name,withExtension:ext)
            ?? Bundle.main.url(forResource:name,withExtension:ext,
                               subdirectory:"Assets"),
              let bytes=try? Data(contentsOf:url)
        else {throw SourceError.missing}
        let hash=SHA256.hash(data:bytes).map {
            String(format:"%02x",$0)
        }.joined()
        guard hash==expected else {throw SourceError.checksum}
        return (bytes,url)
    }

    init(device:MTLDevice,shipType:Int=1,nativeSource:Bool=false,nativeQueue:MTLCommandQueue?=nil,nativeReflection:Bool=false,nativeFormat:MTLPixelFormat = .bgra8Unorm,cinematicOnly:Bool=false) throws {
        guard (0...2).contains(shipType) else{throw SourceError.missing}
        self.shipType=shipType
        let baked:SourceBakedShipMesh
        let skinURL:URL?
        let skinData:Data
        let resolved: (SourceBakedShipMesh,Data,URL?) = try {
        #if NP1160_NATIVE_CORE
        if nativeSource {
            guard let kind=NP1160NativeShipSource.Kind(rawValue:shipType) else{throw SourceError.missing}
            let native=try NP1160NativeShipSource.load(kind)
            return (native.mesh,native.texture,nil)
        }
        #endif
        if shipType==0 {
            guard let kestrel=SourceKestrel603.load() else {
                throw SourceError.missing
            }
            return (kestrel.mesh,kestrel.jpeg,nil)
        } else if shipType==2 {
            guard let bastion=SourceBastion606.load() else {
                throw SourceError.missing
            }
            return (bastion.mesh,bastion.jpeg,nil)
        } else {
            let (originalMesh,_)=try Self.verified(
                "Vanguard431Source","mesh",
                SourceVanguardMesh431.exactMeshSHA256)
            let (originalSkin,originalSkinURL)=try Self.verified(
                "Vanguard431Base","jpg",
                SourceVanguardMesh431.exactBaseJPEG_SHA256)
            return (try SourceVanguardMesh431(data:originalMesh),originalSkin,originalSkinURL)
        }
        }()
        baked=resolved.0;skinData=resolved.1;skinURL=resolved.2
        guard !skinData.isEmpty else{throw SourceError.missing}
        guard baked.engines.count==2 else {throw SourceError.missing}
        engine0=SIMD4(baked.engines[0].x,baked.engines[0].y,
                      baked.engines[0].z,0)
        engine1=SIMD4(baked.engines[1].x,baked.engines[1].y,
                      baked.engines[1].z,0)
        count=baked.vertexCount
        guard let vertex=baked.vertices.withUnsafeBytes({ raw in
            raw.baseAddress.flatMap {
                device.makeBuffer(bytes:$0,length:raw.count,options:[])
            }
        }) else {throw SourceError.metal}
        buffer=vertex
        let loader=MTKTextureLoader(device:device)
        let opts:[MTKTextureLoader.Option:Any]=[
            .SRGB:false,.generateMipmaps:nativeSource,
            .origin:MTKTextureLoader.Origin.topLeft
        ]
        if let skinURL {
            texture=try loader.newTexture(URL:skinURL,options:opts)
        } else {
            #if NP1160_NATIVE_CORE
            if nativeSource{texture=try NP1160TextureLoader.load(device,skinData,opts,label:"player hull \(shipType)")}else{texture=try loader.newTexture(data:skinData,options:opts)}
            #else
            texture=try loader.newTexture(data:skinData,options:opts)
            #endif
        }
        let library=try device.makeDefaultLibrary(bundle:.main)
        guard let vert=library.makeFunction(name:"sourceVanguardVertex431"),
              let frag=library.makeFunction(
                name:"sourceVanguardTexturedToonFragment431")
        else {throw SourceError.metal}
        let descriptor=MTLRenderPipelineDescriptor()
        descriptor.vertexFunction=vert
        descriptor.fragmentFunction=frag
        descriptor.colorAttachments[0].pixelFormat = nativeFormat
        descriptor.depthAttachmentPixelFormat = .depth32Float
        descriptor.colorAttachments[0].isBlendingEnabled=false
        pipeline=try device.npMakeRenderPipelineState(descriptor:descriptor)
        guard let plasmaVertex=library.makeFunction(
                name:"pc602HomePlasmaVertex491"),
              let plasmaFragment=library.makeFunction(
                name:"pc602HomePlasmaFragment491")
        else {throw SourceError.metal}
        let exhaust=MTLRenderPipelineDescriptor()
        exhaust.vertexFunction=plasmaVertex
        exhaust.fragmentFunction=plasmaFragment
        exhaust.colorAttachments[0].pixelFormat = nativeFormat
        exhaust.depthAttachmentPixelFormat = .depth32Float
        exhaust.colorAttachments[0].isBlendingEnabled=true
        exhaust.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        exhaust.colorAttachments[0].destinationRGBBlendFactor = .one
        exhaust.colorAttachments[0].sourceAlphaBlendFactor = .one
        exhaust.colorAttachments[0].destinationAlphaBlendFactor = .one
        plasmaPipeline=try device.npMakeRenderPipelineState(descriptor:exhaust)
        let noWrite=MTLDepthStencilDescriptor()
        noWrite.depthCompareFunction = .lessEqual
        noWrite.isDepthWriteEnabled=false
        guard let shallow=device.makeDepthStencilState(descriptor:noWrite)
        else {throw SourceError.metal}
        plasmaDepth=shallow
        let stencil=MTLDepthStencilDescriptor()
        stencil.depthCompareFunction = .lessEqual
        stencil.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:stencil)
        else {throw SourceError.metal}
        depth=state
        #if NP1160_NATIVE_CORE
        if nativeSource {
            guard let nativeQueue else{throw SourceError.metal}
            if !cinematicOnly{nativePBR=try NP1160PilotMetal(device:device,queue:nativeQueue,base:texture,ship:shipType,mesh:baked,reflection:nativeReflection,format:nativeFormat)}
            func portal(_ format:MTLPixelFormat,_ reflected:Bool)throws->MTLRenderPipelineState{
                let p=MTLRenderPipelineDescriptor();p.vertexFunction=vert;p.fragmentFunction=library.makeFunction(name:"np1160PortalCraftFragment")
                p.colorAttachments[0].pixelFormat=format;p.depthAttachmentPixelFormat=reflected ? .depth32Float_stencil8:.depth32Float
                if reflected{p.stencilAttachmentPixelFormat = .depth32Float_stencil8}
                return try device.npMakeRenderPipelineState(descriptor:p)
            }
            let startup=MTLRenderPipelineDescriptor()
            startup.vertexFunction=library.makeFunction(name:"np1160StartupCraftVertex");startup.fragmentFunction=library.makeFunction(name:"np1160StartupCraftFragment")
            startup.colorAttachments[0].pixelFormat = nativeFormat;startup.depthAttachmentPixelFormat = .depth32Float
            startupHull=try device.npMakeRenderPipelineState(descriptor:startup)
            let nativePortal=try portal(nativeFormat,false);portalHull=nativePortal
            portalTunnelHull=nativeFormat == .bgra8Unorm ? nativePortal:try portal(.bgra8Unorm,false)
            if nativeFormat == .bgra8Unorm{tunnelPlasma=plasmaPipeline}
            else{exhaust.colorAttachments[0].pixelFormat = .bgra8Unorm;tunnelPlasma=try device.npMakeRenderPipelineState(descriptor:exhaust)}
            if nativeReflection{
                portalMirrorHull=try portal(.bgra8Unorm,true)
                exhaust.colorAttachments[0].pixelFormat = .bgra8Unorm
                exhaust.depthAttachmentPixelFormat = .depth32Float_stencil8
                exhaust.stencilAttachmentPixelFormat = .depth32Float_stencil8
                reflectedPlasma=try device.npMakeRenderPipelineState(descriptor:exhaust)
            }
        }
        #endif
    }

    private static func matrix(_ m:[Float])->simd_float4x4? {
        guard m.count==16 && m.allSatisfy({$0.isFinite}) else{return nil}
        return simd_float4x4(columns:(
            SIMD4(m[0],m[1],m[2],m[3]),
            SIMD4(m[4],m[5],m[6],m[7]),
            SIMD4(m[8],m[9],m[10],m[11]),
            SIMD4(m[12],m[13],m[14],m[15])))
    }
    private static func rotateX(_ a:Float)->simd_float4x4 {
        let c=cos(a),s=sin(a)
        return simd_float4x4(columns:(
            SIMD4(1,0,0,0),SIMD4(0,c,s,0),
            SIMD4(0,-s,c,0),SIMD4(0,0,0,1)))
    }
    private static func rotateY(_ a:Float)->simd_float4x4 {
        let c=cos(a),s=sin(a)
        return simd_float4x4(columns:(
            SIMD4(c,0,-s,0),SIMD4(0,1,0,0),
            SIMD4(s,0,c,0),SIMD4(0,0,0,1)))
    }

    /// Source: sphereMatrix67 * RY(VisualBank) * RX(VisualPitch81).
    /// All actual physical controls continue to live in HomeFlight291.
    /// If the equipped craft is not the SHA-proven type 1, the source
    /// requires its OWN model; never show a Vanguard as Kestrel/Titan.
    func draw(encoder:MTLRenderCommandEncoder,
              flight:PC602HomeFlight291,
              projection:simd_float4x4,
              view:simd_float4x4,
              orbitScale:Float) {
        guard flight.equipment.craft.rawValue==shipType,
              let pose=PC602HomeShipPose291.active(
                  flight,orbitScale:orbitScale),
              let basis=Self.matrix(pose.basis) else{return}
        let bank=pose.bankDegrees*Float.pi/180
        let pitch=pose.pitchDegrees*Float.pi/180
        let model=basis*Self.rotateY(bank)*Self.rotateX(pitch)
        encode(encoder:encoder,model:model,projection:projection,view:view,
               time:flight.orbitTime,power:max(0.12,flight.flight.flight.visualPower),sideThrust:flight.sideThrust)
    }
    #if NP1160_NATIVE_CORE
    /// Reuse the exact existing Metal hull pass, without advancing an old
    /// Swift flight simulation. PBR and engine shader parity are still pending.
    func draw(encoder:MTLRenderCommandEncoder,frame:NPRenderFrame,
              matrices:NP1160FrameMatrices,hullOnly:Bool=false,shadow:NP1160HomeTerrainMetal.Shadow?=nil,searchlights:NP1160SearchlightUniforms=NP1160SearchlightUniforms()) {
        guard frame.ship_type==shipType,frame.pilot_visible != 0 else{return}
        if hullOnly{if let shadow{encodePortalCraft(encoder,frame:frame,matrices:matrices,shadow:shadow,searchlights:searchlights)};return}
        nativePBR?.hull(encoder,frame:frame,matrices:matrices,mesh:buffer,count:count)
        nativePlume(encoder,frame:frame,matrices:matrices)
        nativePBR?.glow(encoder,frame:frame,matrices:matrices)
    }
    /// Same current NP1160 metallic hull and blue engine passes as combat.
    /// Source menu uses its original orthographic camera, not an old preview skin.
    func encodeHomeCraft(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices)throws{
        guard let nativePBR else{throw SourceError.metal}
        nativePBR.hull(e,frame:frame,matrices:matrices,mesh:buffer,count:count)
        nativePlume(e,frame:frame,matrices:matrices)
        nativePBR.glow(e,frame:frame,matrices:matrices)
    }
    func encodeReflectedHull(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                             hullDepth:MTLDepthStencilState,fxDepth:MTLDepthStencilState,hullOnly:Bool=false,shadow:NP1160HomeTerrainMetal.Shadow?=nil,searchlights:NP1160SearchlightUniforms=NP1160SearchlightUniforms()){
        if hullOnly{if let shadow{encodePortalCraft(e,frame:frame,matrices:matrices,shadow:shadow,searchlights:searchlights,reflectedDepth:hullDepth)};return}
        nativePBR?.hull(e,frame:frame,matrices:matrices,mesh:buffer,count:count,refDepth:hullDepth)
        nativePlume(e,frame:frame,matrices:matrices,reflectedDepth:fxDepth)
        nativePBR?.glow(e,frame:frame,matrices:matrices,refDepth:fxDepth)
    }
    func encodePortalCraft(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                           shadow:NP1160HomeTerrainMetal.Shadow,searchlights:NP1160SearchlightUniforms=NP1160SearchlightUniforms(),
                           reflectedDepth:MTLDepthStencilState?=nil,tunnel:Bool=false,hit:Bool=false){
        guard let pipe=tunnel ? portalTunnelHull:(reflectedDepth==nil ? portalHull:portalMirrorHull)else{return}
        var geometry=Uniforms(mvp:matrices.projection*matrices.view*matrices.pilot,model:matrices.pilot,eyeView:matrices.view)
        let center=matrices.view.columns.3
        var style=PortalCraftU(shadowModel:shadow.viewProjection*matrices.pilot,
            centerRadius:SIMD4(center.x,center.y,center.z,frame.shell_radius-15),
            settings:SIMD4(tunnel ? 0:1,tunnel ? 0:1,reflectedDepth==nil ? 0.36:0.48,hit ? 1:0))
        e.npSetRenderPipelineState(pipe);e.setDepthStencilState(reflectedDepth ?? depth);e.setCullMode(.none)
        e.setVertexBuffer(buffer,offset:0,index:0);e.setVertexBytes(&geometry,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentBytes(&style,length:MemoryLayout<PortalCraftU>.stride,index:2)
        var lightOptions=sourceLighting.uniform;e.setFragmentBytes(&lightOptions,length:16,index:15)
        searchlights.bind(e);e.setFragmentTexture(texture,index:0);e.setFragmentTexture(shadow.map,index:1)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count)
    }
    /// v909 non-solar hull and warm sustained engine plasma from DrawFighterMesh.
    /// Source tunnel boost is 1.3, not the old preview clamp of 1.0.
    func encodeTransitionCraft(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                               shadow:NP1160HomeTerrainMetal.Shadow,time:Float,boost:Bool,hit:Bool)throws{
        guard frame.ship_type==shipType,let tunnelPlasma,portalTunnelHull != nil else{throw SourceError.metal}
        encodePortalCraft(e,frame:frame,matrices:matrices,shadow:shadow,tunnel:true,hit:hit)
        var warmEngine=engine0;warmEngine.w=1
        var u=PlasmaUniforms491(mvp:matrices.projection*matrices.view*matrices.pilot,engine0:warmEngine,engine1:engine1,
            timePowerSideSize:SIMD4(time,boost ? 1.3:1,0,1.06))
        e.npSetRenderPipelineState(tunnelPlasma);e.setDepthStencilState(plasmaDepth);e.setCullMode(.none)
        e.setVertexBytes(&u,length:MemoryLayout<PlasmaUniforms491>.stride,index:0)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:1728)
    }
    /// DrawStartupEscortCore970 uses unmodified source hull material with
    /// legacy per-vertex lighting and warm, sustained exhaust (no PBR override).
    func encodeStartupCraft(_ e:MTLRenderCommandEncoder,projection:simd_float4x4,model:simd_float4x4,
                            light:SIMD4<Float>,time:Float,power:Float)throws{
        guard let startupHull,let tunnelPlasma else{throw SourceError.metal}
        var geometry=Uniforms(mvp:projection*model,model:model,eyeView:matrix_identity_float4x4),key=light
        e.npSetRenderPipelineState(startupHull);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBuffer(buffer,offset:0,index:0);e.setVertexBytes(&geometry,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setVertexBytes(&key,length:16,index:2);e.setFragmentTexture(texture,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count)
        var warmEngine=engine0;warmEngine.w=1
        var u=PlasmaUniforms491(mvp:projection*model,engine0:warmEngine,engine1:engine1,timePowerSideSize:SIMD4(time,power,0,1.06))
        e.npSetRenderPipelineState(tunnelPlasma);e.setDepthStencilState(plasmaDepth);e.setCullMode(.none)
        e.setVertexBytes(&u,length:MemoryLayout<PlasmaUniforms491>.stride,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:1728)
    }
    /// Solar Flare uses the existing original craft geometry/material and 3D
    /// blue exhaust. The model is the source escort camera-space transform;
    /// depth is the film's exact infinite perspective.
    func encodeSolarEscort(_ e:MTLRenderCommandEncoder,projection:simd_float4x4,model:simd_float4x4,
                           light:SIMD4<Float>,time:Float,power:Float)throws{
        guard let startupHull else{throw SourceError.metal}
        var geometry=Uniforms(mvp:projection*model,model:model,eyeView:matrix_identity_float4x4),key=light
        e.npSetRenderPipelineState(startupHull);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBuffer(buffer,offset:0,index:0);e.setVertexBytes(&geometry,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setVertexBytes(&key,length:16,index:2);e.setFragmentTexture(texture,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count)
        if power>0{
            var u=PlasmaUniforms491(mvp:projection*model,engine0:engine0,engine1:engine1,timePowerSideSize:SIMD4(time,power,0,-1.06))
            e.npSetRenderPipelineState(plasmaPipeline);e.setDepthStencilState(plasmaDepth);e.setCullMode(.none)
            e.setVertexBytes(&u,length:MemoryLayout<PlasmaUniforms491>.stride,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:1728)
        }
    }
    private func nativePlume(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,reflectedDepth:MTLDepthStencilState?=nil){
        guard let pipeline:MTLRenderPipelineState=reflectedDepth==nil ? plasmaPipeline:reflectedPlasma else{return}
        var u=PlasmaUniforms491(mvp:matrices.projection*matrices.view*matrices.pilot,engine0:engine0,engine1:engine1,
            timePowerSideSize:SIMD4(frame.clock,frame.pilot_flame_power,0,-1.06))
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(reflectedDepth ?? plasmaDepth);e.setCullMode(.none)
        e.setVertexBytes(&u,length:MemoryLayout<PlasmaUniforms491>.stride,index:0)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:1728)
    }
    func encodeDepth(_ e:MTLRenderCommandEncoder,pipeline:MTLRenderPipelineState,
                     vp:simd_float4x4,instance:MTLBuffer,offset:Int) {
        var uniforms=(vp,matrix_identity_float4x4)
        e.npSetRenderPipelineState(pipeline)
        e.setVertexBuffer(buffer,offset:0,index:0)
        e.setVertexBytes(&uniforms,length:MemoryLayout.size(ofValue:uniforms),index:1)
        e.setVertexBuffer(instance,offset:offset,index:2)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count,instanceCount:1)
    }
    #endif
    private func encode(encoder:MTLRenderCommandEncoder,model:simd_float4x4,
                        projection:simd_float4x4,view:simd_float4x4,
                        time:Float,power:Float,sideThrust:Float) {
        var data=Uniforms(mvp:projection*view*model,model:model,
                          eyeView:view)
        encoder.npSetRenderPipelineState(pipeline)
        encoder.setDepthStencilState(depth)
        encoder.setCullMode(.none)
        encoder.setVertexBuffer(buffer,offset:0,index:0)
        encoder.setVertexBytes(&data,length:MemoryLayout<Uniforms>.stride,
                               index:1)
        encoder.setFragmentTexture(texture,index:0)
        encoder.drawPrimitives(type:.triangle,vertexStart:0,
                               vertexCount:count)

        // Original GpuShip.cs:19-63, not a billboard approximation:
        // two source-authenticated engine sockets, three independently
        // travelling layers and three crossing planes in each plume.
        // Vertex positions are generated by the Metal vertex program
        // from the current source time/power, NEVER on the Swift CPU.
        var plasma=PlasmaUniforms491(
            mvp:projection*view*model,
            engine0:engine0,engine1:engine1,
            timePowerSideSize:SIMD4(time,power,sideThrust,1.06))
        encoder.npSetRenderPipelineState(plasmaPipeline)
        encoder.setDepthStencilState(plasmaDepth)
        encoder.setVertexBytes(&plasma,
            length:MemoryLayout<PlasmaUniforms491>.stride,index:0)
        encoder.drawPrimitives(type:.triangle,vertexStart:0,
                               vertexCount:1728)
        if abs(sideThrust)>0.0001 {
            encoder.drawPrimitives(type:.triangle,vertexStart:1728,
                                   vertexCount:24)
        }
    }
}
