#if NP1160_NATIVE_CORE
import Foundation
import OSLog
import MetalKit
import GLTFKit2
import simd
import NP1160Core

/// Indexed, opaque GLB input adapter using the existing GLTFKit2 decoder.
/// The native source asset IDs are verified before GLTFKit2 import; no
/// persistent duplicate mesh files. The PC H55 primitive vertex ABI is
/// position/normal/UV (8 floats), with authored material and node transforms.
final class NP1160StaticGLBMetal {
    enum Failure:Error {case malformed(String),unsupported(String),metal}
    struct Material {
        var color=SIMD4<Float>(repeating:1)
        var emission=SIMD4<Float>(repeating:0)
        var parameters=SIMD4<Float>(1,1,1,1)
        var coatPolish=SIMD4<Float>(0,0.1,0,0)
        var maps0=SIMD4<Float>(repeating:0)
        var maps1=SIMD4<Float>(repeating:0)
    }
    struct SourceMaterialSettings{
        var ferro=SIMD4<Float>(0.38,0.65,0.65,0.20),env:Float=0.40,gloss:Float=0.40
        init(){}
        init(core:NP1160NativeSession)throws{ferro=SIMD4(Float(try core.settings(.raw,id:85))*0.01,Float(try core.settings(.raw,id:86))*0.01,Float(try core.settings(.raw,id:87))*0.01,Float(try core.settings(.raw,id:88))*0.01);env=Float(try core.settings(.raw,id:89))*0.01;gloss=Float(try core.settings(.raw,id:47))*0.01}
    }
    var sourceMaterial=SourceMaterialSettings()
    private struct Frame {
        var view,projection,node,nodeNormal,shadowViewProjection:simd_float4x4
        var sunEye,centerRadius,settings,flags,morph0,morph1:SIMD4<Float>
        var walker=SIMD4<Float>.zero
        var materialControls=SIMD4<Float>(0.38,0.65,0.65,0.20),materialEnv=SIMD4<Float>(0.40,0,0,0)
    }
    private struct Primitive {
        var vertices,indices:MTLBuffer
        let morphDeltas:MTLBuffer
        let vertexCount,morphCount:Int
        let count:Int
        var indexType:MTLIndexType
        var indexOffset:Int=0
        let material:Material
        let maps:[MTLTexture]
        let doubleSided:Bool
        let boundsCenter:SIMD3<Float>,boundsRadius:Float
    }
    private struct Draw {
        let node:Int
        let matrix,normal:simd_float4x4
        let primitive:Primitive
    }
    private let draws:[Draw]
    // Static pickup primitives have no animated pose; their authored node
    // transform plus mesh sphere is a conservative origin-centered bound.
    let staticOriginBound:Float
    private let source:NP1160NativeAssets.Source
    private let pose:NP1160NativePlanetPose?
    private var tunnelCoinPose:NP1160NativePlanetPose?
    let isPlanet:Bool
    private var isOrbital:Bool{source == .cargo || source == .carrier || source == .station}
    var sourceBound:Float{guard let b=pose?.bounds else{return 0};return b.w+simd_length(SIMD3(b.x,b.y,b.z))}
    private let pipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    private var morphTrail:NP1160MorphTrailHistory?
    private var morphTrailPass:(MTLRenderPipelineState,MTLDepthStencilState)?
    // Immutable indexed meshes; authored morph deltas are uploaded once.
    // Actual H55 CPU pose evaluation is read from the native core.
    init(asset:GLTFAsset,source:NP1160NativeAssets.Source,device:MTLDevice,
         pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState,enableEclipseSharedBatch:Bool=false) throws {
        self.source=source;self.pipeline=pipeline;self.depth=depth
        let planet=source == .boreas || source == .mirror || source == .eclipse || source == .morph
        isPlanet=planet
        if source == .morph{morphTrail=NP1160MorphTrailHistory();morphTrailPass=try Self.makePipeline(device:device,format:.bgra8Unorm,additiveTrail:true)}
        let nativePose:NP1160NativePlanetPose?
        if planet || source == .ferrofluidRocks || source == .cargo || source == .carrier || source == .station || source.isRelay {
            nativePose=try NP1160NativePlanetPose(source:source.rawValue)
            guard nativePose?.nodeCount == asset.nodes.count else{throw Failure.malformed("H55 pose node count")}
            try nativePose?.update(seconds:0,animated:false)
        }else{
            // The checked NP1160 burrow GLB has an authored articulation preview.
            // PC DrawBurrowRig1078 never plays that clip: the native game supplies
            // the 18 authoritative world matrices (including reflected draws).
            // All other unhandled animation routes remain rejected.
            if source == .burrowSerpent{
                guard asset.animations.count==1,asset.animations.first?.name=="Articulation_preview" else{
                    throw Failure.malformed("burrow preview clip")
                }
            }else{
                guard asset.animations.isEmpty else{throw Failure.unsupported("unmapped animated route")}
            }
            nativePose=nil
        }
        pose=nativePose
        guard let scene=asset.defaultScene ?? asset.scenes.first else{throw Failure.malformed("GLB scene")}
        var zero:Float=0
        guard let neutralMorph=device.makeBuffer(bytes:&zero,length:4,options:[]) else{throw Failure.metal}
        let loader=MTKTextureLoader(device:device)
        let opts:[MTKTextureLoader.Option:Any]=[.SRGB:false,.generateMipmaps:true,.origin:MTKTextureLoader.Origin.topLeft]
        let neutralDesc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:1,height:1,mipmapped:false)
        neutralDesc.storageMode = .shared;neutralDesc.usage = .shaderRead
        guard let white=device.makeTexture(descriptor:neutralDesc) else {throw Failure.metal}
        var pixel:UInt32=0xffffffff
        white.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,withBytes:&pixel,bytesPerRow:4)
        var textures:[ObjectIdentifier:MTLTexture]=[:]
        func texture(_ info:GLTFTextureParams?)throws->MTLTexture? {
            guard let info else{return nil}
            guard info.texCoord==0,info.transform==nil else {throw Failure.unsupported("GLB UV transform")}
            guard let image=info.texture.source,let bv=image.bufferView,let data=bv.buffer.data,
                  bv.offset>=0,bv.length>0,bv.offset<=data.count,bv.length<=data.count-bv.offset else {
                throw Failure.malformed("image buffer view")
            }
            let key=ObjectIdentifier(image)
            if let cached=textures[key]{return cached}
            let imageBytes=data.subdata(in:bv.offset..<(bv.offset+bv.length))
            let tex=try NP1160TextureLoader.load(device,imageBytes,opts,label:"GLB \(source) image \(bv.offset)")
            textures[key]=tex;return tex
        }
        func material(_ input:GLTFMaterial?)throws->(Material,[MTLTexture],Bool) {
            var out=Material()
            var maps=[MTLTexture](repeating:white,count:5)
            if let input{
                guard input.alphaMode.rawValue==0 else {throw Failure.unsupported("alpha mode")}
                if let pbr=input.metallicRoughness {
                    out.color=pbr.baseColorFactor;out.parameters.x=pbr.metallicFactor;out.parameters.y=pbr.roughnessFactor
                    if let b=try texture(pbr.baseColorTexture){maps[0]=b;out.maps0.x=1}
                    if let o=try texture(pbr.metallicRoughnessTexture){maps[1]=o;out.maps0.y=1}
                }
                if let n=input.normalTexture,let t=try texture(n){maps[2]=t;out.maps0.z=1;out.parameters.z=n.scale}
                if let ao=input.occlusionTexture,let t=try texture(ao){maps[3]=t;out.maps0.w=1;out.parameters.w=ao.scale}
                if let e=input.emissive{
                    // H55 uses KHR_emissive_strength only for these profiles.
                    let strength=(source == .station && (input.name ?? "").hasPrefix("Navigation beacon")) ? 6 : (source == .eclipse || source == .eclipseRocks || source == .newHomeRocks || source == .ferrofluidRocks) ? e.emissiveStrength:1
                    let v=e.emissiveFactor*strength
                    out.emission=SIMD4(v.x,v.y,v.z,0)
                    if let t=try texture(e.emissiveTexture){maps[4]=t;out.maps1.x=1}
                }
                if let cc=input.clearcoat {
                    out.coatPolish.x=cc.clearcoatFactor
                    out.coatPolish.y=cc.clearcoatRoughnessFactor
                }
                out.coatPolish.z=NP1160GLBGlossPolicy.eligible(source:source,blended:input.alphaMode == .blend,emission:out.emission.x+out.emission.y+out.emission.z) ? 1:0
                // MirrorChrome source material name selects the true reflecting panel.
                out.maps1.y=(input.name ?? "").uppercased().hasPrefix("MIRROR_CHROME") ? 1:0
                return (out,maps,input.isDoubleSided)
            }
            out.coatPolish.z=NP1160GLBGlossPolicy.eligible(source:source,blended:false,emission:0) ? 1:0
            return (out,maps,false)
        }
        func floats(_ accessor:GLTFAccessor,components:Int)throws->[Float] {
            let count=accessor.count*components
            let raw=GLTFPackedDataForAccessor(accessor)
            let transformed=GLTFTransformPackedDataToFloat(raw,accessor)
            guard transformed.count==count*4 else{throw Failure.malformed("accessor float width")}
            return transformed.withUnsafeBytes { bytes in
                (0..<count).map{Float(bitPattern:UInt32(littleEndian:bytes.loadUnaligned(fromByteOffset:$0*4,as:UInt32.self)))}
            }
        }
        func primitive(_ p:GLTFPrimitive)throws->Primitive {
            guard p.primitiveType.rawValue==5,p.targets.count<=6,
                  p.targets.isEmpty || nativePose != nil,
                  let pos=p.attributes.first(where:{$0.name=="POSITION"})?.accessor else {
                throw Failure.unsupported("primitive/morph")
            }
            let count=pos.count
            let xyz=try floats(pos,components:3)
            let norm=try p.attributes.first(where:{$0.name=="NORMAL"}).map{try floats($0.accessor,components:3)}
            let uv=try p.attributes.first(where:{$0.name=="TEXCOORD_0"}).map{try floats($0.accessor,components:2)}
            var packed=[Float]();packed.reserveCapacity(count*8)
            for i in 0..<count{
                packed.append(contentsOf:xyz[i*3..<i*3+3])
                // H55Renderer.CreatePrimitive absent-normal default (0,1,0).
                if let norm{packed.append(contentsOf:norm[i*3..<i*3+3])}else{packed.append(contentsOf:[0,1,0])}
                if let uv{packed.append(contentsOf:uv[i*2..<i*2+2])}else{packed.append(contentsOf:[0,0])}
            }
            guard packed.allSatisfy({$0.isFinite}),
                  let vb=packed.withUnsafeBytes({device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:[])}) else{
                throw Failure.malformed("vertices")
            }
            var indices:[UInt32]
            if let a=p.indices {
                let raw=GLTFPackedDataForAccessor(a)
                let size=Int(GLTFBytesPerComponentForComponentType(a.componentType))
                guard [1,2,4].contains(size),raw.count==a.count*size else{throw Failure.malformed("indices")}
                indices=raw.withUnsafeBytes{b in (0..<a.count).map{i in
                    switch size {case 1:return UInt32(b[i]);case 2:return UInt32(UInt16(littleEndian:b.loadUnaligned(fromByteOffset:i*2,as:UInt16.self)));default:return UInt32(littleEndian:b.loadUnaligned(fromByteOffset:i*4,as:UInt32.self))}
                }}
            }else{indices=(0..<count).map(UInt32.init)}
            guard !indices.isEmpty,indices.count%3==0,indices.allSatisfy({Int($0)<count}) else{throw Failure.malformed("index bounds")}
            let ib:MTLBuffer?,type:MTLIndexType
            if count<=65536 {
                let small=indices.map(UInt16.init)
                ib=small.withUnsafeBytes{device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:[])};type = .uint16
            }else{
                ib=indices.withUnsafeBytes{device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:[])};type = .uint32
            }
            guard let ib else{throw Failure.metal}
            // MORPH's PC v768 path samples only seven ambient transform tracks.
            // Every authored morph is at zero bind weight. Avoid uploading
            // unused 5-target arrays for the 20 volume meshes (still draw all geometry).
            var morphCount=p.targets.count
            if source == .morph{morphCount=0}
            var morphBuffer=neutralMorph
            if morphCount>0{
                var all=[Float]();all.reserveCapacity(count*6*morphCount)
                for target in p.targets{
                    guard let a=target.first(where:{$0.name=="POSITION"})?.accessor,a.count==count else{
                        throw Failure.malformed("morph POSITION")
                    }
                    let dp=try floats(a,components:3)
                    let dn=try target.first(where:{$0.name=="NORMAL"}).map{try floats($0.accessor,components:3)}
                    if let dn, dn.count != dp.count{throw Failure.malformed("morph NORMAL")}
                    for i in 0..<count{
                        all.append(contentsOf:dp[i*3..<i*3+3])
                        if let dn{all.append(contentsOf:dn[i*3..<i*3+3])}else{all.append(contentsOf:[0,0,0])}
                    }
                }
                guard all.allSatisfy({$0.isFinite}),
                      let b=all.withUnsafeBytes({device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:[])}) else{
                    throw Failure.metal
                }
                morphBuffer=b
            }
            let m=try material(p.material)
            var lo=SIMD3<Float>(repeating:Float.greatestFiniteMagnitude),hi = -lo
            for i in 0..<count{
                let q=SIMD3(xyz[i*3],xyz[i*3+1],xyz[i*3+2])
                lo=simd_min(lo,q);hi=simd_max(hi,q)
            }
            let center=(lo+hi)*0.5,radius=simd_length(hi-center)+0.002
            return Primitive(vertices:vb,indices:ib,morphDeltas:morphBuffer,vertexCount:count,morphCount:morphCount,
                            count:indices.count,indexType:type,material:m.0,maps:m.1,doubleSided:m.2,boundsCenter:center,boundsRadius:radius)
        }
        var meshCache:[ObjectIdentifier:[Primitive]]=[:]
        var result:[Draw]=[]
        func walk(_ node:GLTFNode,_ parent:simd_float4x4)throws {
            guard node.skin==nil,let index=asset.nodes.firstIndex(where:{$0 === node}) else{throw Failure.unsupported("skin/node")}
            let world=parent*node.matrix
            if let mesh=node.mesh {
                let key=ObjectIdentifier(mesh)
                if meshCache[key]==nil{meshCache[key]=try mesh.primitives.map(primitive)}
                for p in meshCache[key] ?? []{
                    let drawIndex:Int
                    if source == .burrowSerpent{
                        guard let name=node.name,name.hasPrefix("Part_"),let part=Int(name.dropFirst(5)),(0..<18).contains(part) else{throw Failure.malformed("burrow rig")}
                        drawIndex=part
                    }else{drawIndex=index}
                    result.append(Draw(node:drawIndex,matrix:world,normal:simd_transpose(simd_inverse(world)),primitive:p))
                }
            }
            for child in node.childNodes{try walk(child,world)}
        }
        for node in scene.nodes {try walk(node,matrix_identity_float4x4)}
        guard !result.isEmpty else {throw Failure.malformed("scene")}
        if source == .burrowSerpent{guard result.count==18,Set(result.map{$0.node}).count==18 else{throw Failure.malformed("burrow rig inventory")}}
        if enableEclipseSharedBatch && source == .eclipse{
            do{
                eclipseSharedBatch=try Self.prepareEclipseSharedBatch(device:device,draws:&result)
                if eclipseSharedBatch==nil{Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("NP1160_ECLIPSE_SHARED_INELIGIBLE: preserved original draws")}
            }
            catch{Logger(subsystem:"com.synixad.nebulance",category:"performance").error("NP1160_ECLIPSE_SHARED_SETUP_FAILED \(String(describing:error),privacy:.public)")}
            // No individual tile buffer references kept after setup returns.
            meshCache.removeAll()
        }
        draws=result
        var bound:Float=0
        if nativePose==nil && source != .burrowSerpent && !source.isRigidRobot{
            for d in result{
                let p=d.primitive,c=p.boundsCenter,m=d.matrix
                let t=m*SIMD4(c.x,c.y,c.z,1)
                let a=SIMD3(m.columns.0.x,m.columns.0.y,m.columns.0.z)
                let b=SIMD3(m.columns.1.x,m.columns.1.y,m.columns.1.z)
                let z=SIMD3(m.columns.2.x,m.columns.2.y,m.columns.2.z)
                let r=NP1160ConservativeBounds.radius(p.boundsRadius,a,b,z)
                if !t.x.isFinite || !t.y.isFinite || !t.z.isFinite || r<=0{bound=0;break}
                bound=max(bound,simd_length(SIMD3(t.x,t.y,t.z))+r)
            }
        }
        staticOriginBound=bound
    }
    func prepare(seconds:Float)throws{
        if source.isRelay{return}
        try pose?.update(seconds:seconds)
    }
    func captureMorphTrail(seconds:Float,wall:Double,percent:Int,animated:Bool,mission:Int32){
        guard let morphTrail,let pose,pose.nodeCount>=9 else{return}
        morphTrail.capture(time:seconds,wall:wall,percent:percent,animated:animated,mission:mission){pose[$0]}
    }
    func encodeMorphTrail(_ encoder:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                          instances:MTLBuffer,offset:Int,shadow:NP1160HomeTerrainMetal.Shadow,environment:NP1160FilmSkyMetal.Environment,
                          relayLight:NP1160RelayLight,burrowCut:NP1160BurrowCut,portalCut:NP1160PortalCut,wall:Double,percent:Int){
        guard let morphTrail else{return}
        morphTrail.encode(wall:wall,percent:percent){node,rows,alpha in
            let m=simd_float4x4(columns:(SIMD4(rows[0],rows[1],rows[2],rows[3]),SIMD4(rows[4],rows[5],rows[6],rows[7]),
                  SIMD4(rows[8],rows[9],rows[10],rows[11]),SIMD4(rows[12],rows[13],rows[14],rows[15])))
            return self.encode(encoder,frame:frame,matrices:matrices,instances:instances,offset:offset,count:1,variant:node,
                    shadow:shadow,environment:environment,relayLight:relayLight,burrowCut:burrowCut,portalCut:portalCut,
                    ghostMatrix:m,ghostAlpha:alpha)
        }
    }
    func prepareRelay(seconds:Float,clip:Int32)throws{
        try pose?.updateClip(seconds:seconds,clip:clip)
    }
    func transitionCoinBound()throws->SIMD4<Float>{
        guard source == .itemCoins else{throw Failure.malformed("transition coin owner")}
        if tunnelCoinPose==nil{
            tunnelCoinPose=try NP1160NativePlanetPose(source:source.rawValue)
            try tunnelCoinPose?.update(seconds:0,animated:false)
        }
        guard let b=tunnelCoinPose?.bounds,b.w>0 else{throw Failure.malformed("transition coin bound")}
        return SIMD4(b.x,b.y,b.z,b.w+0.001)
    }
    private var hudIconBound:SIMD4<Float>?
    func hudIconMatrix(radius:Float)throws->simd_float4x4{
        if hudIconBound==nil{
            let sourcePose=try NP1160NativePlanetPose(source:source.rawValue)
            hudIconBound=sourcePose.bounds
        }
        guard let b=hudIconBound,b.w>0 else{throw Failure.malformed("HUD icon bound")}
        let scale=radius/b.w
        return simd_float4x4(columns:(SIMD4(scale,0,0,0),SIMD4(0,scale,0,0),SIMD4(0,0,scale,0),SIMD4(-b.x*scale,-b.y*scale,-b.z*scale,1)))
    }
    func modelMatrix(radius:Float)->simd_float4x4?{
        guard isPlanet,let b=pose?.bounds,b.w>0 else{return nil}
        let scale=radius/b.w
        return simd_float4x4(columns:(SIMD4(scale,0,0,0),SIMD4(0,scale,0,0),SIMD4(0,0,scale,0),
                                     SIMD4(-b.x*scale,-b.y*scale,-b.z*scale,1)))
    }
    private func resolvedDraw(_ d:Draw,robotPose:ArraySlice<Float>?=nil,tunnel:Bool=false)->(simd_float4x4,simd_float4x4,SIMD4<Float>,SIMD4<Float>)?{
        if let robotPose{
            guard source.isRigidRobot || source == .burrowSerpent else{return nil}
            let k=robotPose.startIndex+d.node*17
            guard k+16<robotPose.endIndex,robotPose[k+16]>0 else{return nil}
            let m=simd_float4x4(columns:(SIMD4(robotPose[k],robotPose[k+1],robotPose[k+2],robotPose[k+3]),
                SIMD4(robotPose[k+4],robotPose[k+5],robotPose[k+6],robotPose[k+7]),
                SIMD4(robotPose[k+8],robotPose[k+9],robotPose[k+10],robotPose[k+11]),
                SIMD4(robotPose[k+12],robotPose[k+13],robotPose[k+14],robotPose[k+15])))
            guard abs(simd_determinant(m))>1e-20 else{return nil}
            return(m,simd_transpose(simd_inverse(m)),.zero,.zero)
        }
        // The procedural burrow rig must never fall back to its authored bind pose.
        if source == .burrowSerpent{return nil}
        guard let pose=pose ?? (tunnel ? tunnelCoinPose:nil) else{return(d.matrix,d.normal,.zero,.zero)}
        let r=pose[d.node]
        guard r.active != 0 else{return nil}
        let m=simd_float4x4(columns:(SIMD4(r.m0,r.m1,r.m2,r.m3),SIMD4(r.m4,r.m5,r.m6,r.m7),
                                     SIMD4(r.m8,r.m9,r.m10,r.m11),SIMD4(r.m12,r.m13,r.m14,r.m15)))
        // Authored glint bind pose may have zero scale. No triangles are
        // visible, and inverting a singular transform would produce NaNs.
        guard abs(simd_determinant(m))>1e-20 else{return nil}
        let p=d.primitive
        let weights=SIMD4(r.w0,r.w1,r.w2,r.w3)
        let rest=SIMD4(r.w4,r.w5,Float(p.morphCount),Float(p.vertexCount))
        precondition(p.morphCount==0 ? (r.w0==0 && r.w1==0 && r.w2==0 && r.w3==0 && r.w4==0 && r.w5==0):p.morphCount==r.weight_count)
        return(m,simd_transpose(simd_inverse(m)),weights,rest)
    }
    static func makePipeline(device:MTLDevice,reflection:Bool=false,format:MTLPixelFormat = .bgra8Unorm,additiveTrail:Bool=false)throws->(MTLRenderPipelineState,MTLDepthStencilState){
        let library=try device.makeDefaultLibrary(bundle:.main)
        let desc=MTLRenderPipelineDescriptor()
        desc.vertexFunction=library.makeFunction(name:"np1160StaticVertex")
        desc.fragmentFunction=library.makeFunction(name:"np1160StaticFragment")
        guard desc.vertexFunction != nil,desc.fragmentFunction != nil else{throw Failure.metal}
        desc.colorAttachments[0].pixelFormat = reflection ? .bgra8Unorm:format;desc.depthAttachmentPixelFormat = reflection ? .depth32Float_stencil8:.depth32Float
        if reflection{desc.stencilAttachmentPixelFormat = .depth32Float_stencil8}
        if additiveTrail{
            desc.colorAttachments[0].isBlendingEnabled=true
            desc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
            desc.colorAttachments[0].destinationRGBBlendFactor = .one
            desc.colorAttachments[0].writeMask = [.red,.green,.blue]
        }
        let state=try device.npMakeRenderPipelineState(descriptor:desc)
        let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled = !additiveTrail
        guard let depth=device.makeDepthStencilState(descriptor:d) else{throw Failure.metal}
        return(state,depth)
    }
    func encodeDepth(_ encoder:MTLRenderCommandEncoder,pipeline:MTLRenderPipelineState,
                     vp:simd_float4x4,instances:MTLBuffer,offset:Int,count:Int,variant:Int) {
        guard count>0 else{return}
        encoder.npSetRenderPipelineState(pipeline)
        encoder.setVertexBuffer(instances,offset:offset,index:2)
        for draw in draws where draw.node==variant {
            let p=draw.primitive
            guard let resolved=resolvedDraw(draw) else{continue}
            var uniforms=(vp,resolved.0,resolved.2,resolved.3)
            encoder.setVertexBuffer(p.vertices,offset:0,index:0)
            encoder.setVertexBuffer(p.morphDeltas,offset:0,index:4)
            encoder.setVertexBytes(&uniforms,length:MemoryLayout.size(ofValue:uniforms),index:1)
            encoder.drawIndexedPrimitives(type:.triangle,indexCount:p.count,indexType:p.indexType,
                indexBuffer:p.indices,indexBufferOffset:p.indexOffset,instanceCount:count)
        }
    }
    // The caller has uploaded a single ordered frame arena of instance matrices.
    // Rock variants choose the original H55 Draw.Node index; pickups draw scene.
    var searchlights=NP1160SearchlightUniforms()
    @discardableResult
    func encode(_ encoder:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                instances:MTLBuffer?,offset:Int,count:Int,variant:Int?,shadow:NP1160HomeTerrainMetal.Shadow,environment:NP1160FilmSkyMetal.Environment,
                reflected:(MTLRenderPipelineState,MTLDepthStencilState)?=nil,itemFill:Float?=nil,relayLight:NP1160RelayLight=NP1160RelayLight(),robotPose:ArraySlice<Float>?=nil,robotRoot:simd_float4x4?=nil,robotPane:NP1160MirrorPlanarMetal.ViewPlan?=nil,walkerCurve:ArraySlice<Float>?=nil,burrowCut:NP1160BurrowCut=NP1160BurrowCut(),portalCut:NP1160PortalCut=NP1160PortalCut(),skyMatrix:simd_float4x4?=nil,skyPipeline:MTLRenderPipelineState?=nil,tunnel:Bool=false,filmMatrix:simd_float4x4?=nil,atlasMatrix:simd_float4x4?=nil,filmInstances:Bool=false,hudIcon:Bool=false,ghostMatrix:simd_float4x4?=nil,ghostAlpha:Float=0,eclipseBatch:Bool=false) -> Int{
        guard count>0 else{return 0}
        relayLight.bind(encoder);burrowCut.bind(encoder);portalCut.bind(encoder);searchlights.bind(encoder)
        if ghostMatrix != nil{
            guard let morphTrailPass else{return 0}
            encoder.npSetRenderPipelineState(morphTrailPass.0);encoder.setDepthStencilState(morphTrailPass.1)
        }else{encoder.npSetRenderPipelineState(reflected?.0 ?? skyPipeline ?? pipeline);encoder.setDepthStencilState(reflected?.1 ?? depth)}
        if var skyMatrix{encoder.setVertexBytes(&skyMatrix,length:64,index:2)}else if var filmMatrix{encoder.setVertexBytes(&filmMatrix,length:64,index:2)}else if var atlasMatrix{encoder.setVertexBytes(&atlasMatrix,length:64,index:2)}else if let instances{encoder.setVertexBuffer(instances,offset:offset,index:2)}else{return 0}
        let sun=matrices.view*SIMD4<Float>(frame.sun_x,frame.sun_y,frame.sun_z,0)
        let film = filmMatrix != nil || filmInstances
        let center=matrices.view*SIMD4<Float>(0,0,film ? -94.5:0,1)
        let home=source == .newHomeRocks,ferro=source == .ferrofluidRocks
        let rock=home || source == .eclipseRocks || ferro
        let fill:Float=itemFill ?? (source == .cargo ? 1.30 : (source == .carrier || source == .station) ? 0.52 : home ? 0.32 : (rock || isPlanet) ? 0 : 1.17)
        let planetProfile:Float=isOrbital ? 8 : source == .boreas ? 2 : source == .mirror ? 3 : source == .morph ? 4 : source == .eclipse ? 7 : 0
        let secondary:Float=film ? 0:skyMatrix != nil ? 0.36 : source == .boreas ? 0.36*0.025 : frame.level>=9 && frame.level<=12 ? 0.48:0.36
        if let walkerCurve,walkerCurve.count==63{
            walkerCurve.withUnsafeBufferPointer{raw in
                encoder.setVertexBytes(raw.baseAddress!,length:63*4,index:5)
            }
        }else{var dummy:Float=0;encoder.setVertexBytes(&dummy,length:4,index:5)}
        let activeEclipseBatch = eclipseBatch && source == .eclipse && count==1 && variant==nil &&
            reflected==nil && skyMatrix==nil && skyPipeline==nil && filmMatrix==nil && !filmInstances &&
            atlasMatrix==nil && !tunnel && !hudIcon && ghostMatrix==nil && robotPose==nil &&
            robotRoot==nil && robotPane==nil && walkerCurve==nil ? eclipsePalette:nil
        var encoded=0
        for (drawIndex,draw) in draws.enumerated() where variant==nil || draw.node==variant{
            if activeEclipseBatch != nil && drawIndex>=2 && drawIndex<738{continue}
            let p=draw.primitive
            guard var resolved=resolvedDraw(draw,robotPose:robotPose,tunnel:tunnel) else{continue}
            if let ghostMatrix{
                guard abs(simd_determinant(ghostMatrix))>1e-20 else{continue}
                resolved.0=ghostMatrix;resolved.1=simd_transpose(simd_inverse(ghostMatrix))
            }
            if let robotRoot,let robotPane{
                let model=robotRoot*resolved.0,c=p.boundsCenter
                let world=model*SIMD4(c.x,c.y,c.z,1)
                let x=SIMD3(model.columns.0.x,model.columns.0.y,model.columns.0.z)
                let y=SIMD3(model.columns.1.x,model.columns.1.y,model.columns.1.z)
                let z=SIMD3(model.columns.2.x,model.columns.2.y,model.columns.2.z)
                let ab=abs(simd_dot(x,y)),ac=abs(simd_dot(x,z)),bc=abs(simd_dot(y,z))
                let stretch=sqrt(max(simd_dot(x,x)+ab+ac,max(simd_dot(y,y)+ab+bc,simd_dot(z,z)+ac+bc)))
                if !robotPane.visible(SIMD3(world.x,world.y,world.z),radius:p.boundsRadius*stretch+0.01){continue}
            }
            var uniforms=Frame(view:matrices.view,projection:matrices.projection,node:resolved.0,nodeNormal:resolved.1,shadowViewProjection:shadow.viewProjection,
                               sunEye:sun,centerRadius:SIMD4(center.x,center.y,center.z,frame.shell_radius-15),
                               settings:SIMD4(fill,secondary,environment.mirrorReady ? (environment.objectsReady ? 2:1):0,frame.clock),flags:SIMD4(home ? 1:0,rock ? 1:0,ferro ? 1:0,planetProfile),
                               morph0:resolved.2,morph1:resolved.3)
            uniforms.materialControls=sourceMaterial.ferro;uniforms.materialEnv.x=sourceMaterial.env
            if skyMatrix != nil{uniforms.walker.y=1}
            if tunnel || hudIcon{uniforms.walker.z=1;uniforms.settings.y=0;uniforms.settings.z=0;uniforms.flags.w=0}
            if source == .walker629,let robotPose,let walkerCurve,walkerCurve.count==63{
                let k=robotPose.startIndex+draw.node*17+16
                if k<robotPose.endIndex && robotPose[k]==2{uniforms.walker.x=1}
            }
            var material=p.material
            // Material stores source eligibility. Set the live value before encoding.
            material.coatPolish.z*=sourceMaterial.gloss
            if ghostMatrix != nil{
                // Source RenderDraw ghost alpha and shell emission override.
                material.color.w=max(0,min(1,ghostAlpha*material.color.w))
                material.emission=SIMD4(0.62,0.67,0.73,0);uniforms.walker.w=1
            }
            if isOrbital{material.coatPolish.w=source == .cargo ? 1 : source == .carrier ? 0.44:(film ? 0.64:0.58)}
            encoder.setCullMode((tunnel || hudIcon || source.isRelay || source.isRigidRobot || source == .burrowSerpent || p.doubleSided) ? .none:.back);encoder.setFrontFacing(reflected==nil && !film && atlasMatrix==nil ? .counterClockwise:.clockwise)
            encoder.setVertexBuffer(p.vertices,offset:0,index:0)
            encoder.setVertexBuffer(p.morphDeltas,offset:0,index:4)
            encoder.setVertexBytes(&uniforms,length:MemoryLayout<Frame>.stride,index:1)
            encoder.setFragmentBytes(&uniforms,length:MemoryLayout<Frame>.stride,index:1)
            encoder.setFragmentBytes(&material,length:MemoryLayout<Material>.stride,index:3)
            for i in 0..<5{encoder.setFragmentTexture(p.maps[i],index:i)}
            encoder.setFragmentTexture(shadow.map,index:5)
            encoder.setFragmentTexture(environment.panorama,index:6)
            encoder.setFragmentTexture(environment.cube,index:7)
            encoder.setFragmentTexture(environment.objects,index:8)
            encoder.setFragmentTexture(environment.cargoEnvironment,index:9)
            encoder.setFragmentTexture(environment.cargoBrdf,index:10)
            if drawIndex==1,let (batch,nodes,mats)=activeEclipseBatch{
                encoder.npSetRenderPipelineState(batch.pipeline)
                encoder.setVertexBuffer(batch.vertices,offset:0,index:0)
                encoder.setVertexBuffer(nodes,offset:0,index:6)
                encoder.setVertexBuffer(batch.slots,offset:0,index:7)
                encoder.setFragmentBuffer(mats,offset:0,index:3)
                encoder.drawIndexedPrimitives(type:.triangle,indexCount:batch.indexCount,indexType:.uint32,
                    indexBuffer:batch.indices,indexBufferOffset:0,instanceCount:1)
                encoder.npSetRenderPipelineState(pipeline)
                encoded+=1;continue
            }
            encoder.drawIndexedPrimitives(type:.triangle,indexCount:p.count,indexType:p.indexType,
                                          indexBuffer:p.indices,indexBufferOffset:p.indexOffset,instanceCount:count)
            encoded+=1
        }
        encoder.setCullMode(.none)
        return encoded
    }
    // Ordered ECLIPSE armor tiles share one immutable vertex/index store.
    private struct EclipseBatch {
        let vertices,indices,slots:MTLBuffer
        let indexCount:Int
        let pipeline:MTLRenderPipelineState
    }
    private struct EclipseBatchPose { var node,nodeNormal:simd_float4x4 }
    private var eclipseSharedBatch:EclipseBatch?
    private var eclipsePalette:(EclipseBatch,MTLBuffer,MTLBuffer)?
    private var eclipsePoses=[EclipseBatchPose](),eclipseMaterials=[Material]()
    private static func prepareEclipseSharedBatch(device:MTLDevice,draws:inout [Draw])throws->EclipseBatch?{
        guard draws.count==741 else{return nil}
        let start=ProcessInfo.processInfo.systemUptime
        let reference=draws[1].primitive
        let tiles=draws[1..<738]
        guard tiles.allSatisfy({d in
            let p=d.primitive
            return p.morphCount==0 && p.doubleSided && p.maps.count==reference.maps.count &&
                zip(p.maps,reference.maps).allSatisfy({ObjectIdentifier($0.0)==ObjectIdentifier($0.1)}) &&
                p.vertices.storageMode != .private && p.indices.storageMode != .private
        }) else{return nil}
        // No other draw may retain a tile buffer; meshCache is cleared at init exit.
        let tileVB=Set(tiles.map{ObjectIdentifier($0.primitive.vertices)})
        let tileIB=Set(tiles.map{ObjectIdentifier($0.primitive.indices)})
        let others=draws.enumerated().filter{$0.offset<1 || $0.offset>=738}.map{$0.element}
        guard tileVB.count==737,tileIB.count==737,
              others.allSatisfy({!tileVB.contains(ObjectIdentifier($0.primitive.vertices)) && !tileIB.contains(ObjectIdentifier($0.primitive.indices))}) else{return nil}
        let oldBytes=tiles.reduce(0){$0+$1.primitive.vertices.length+$1.primitive.indices.length}
        var indexStarts=[Int]()
        var vertices=[Float](),indices=[UInt32](),slots=[UInt16]()
        vertices.reserveCapacity(195881*8);indices.reserveCapacity(277281);slots.reserveCapacity(195881)
        for (slot,d) in tiles.enumerated(){
            let p=d.primitive,base=UInt32(vertices.count/8)
            guard p.vertexCount>0,p.vertices.length>=p.vertexCount*32 else{throw Failure.malformed("batch vertices")}
            let source=UnsafeBufferPointer(start:p.vertices.contents().assumingMemoryBound(to:Float.self),count:p.vertexCount*8)
            vertices.append(contentsOf:source)
            slots.append(contentsOf:repeatElement(UInt16(slot),count:p.vertexCount))
            indexStarts.append(indices.count*4)
            if p.indexType == .uint16{
                guard p.indices.length>=p.count*2 else{throw Failure.malformed("batch index16")}
                let ix=UnsafeBufferPointer(start:p.indices.contents().assumingMemoryBound(to:UInt16.self),count:p.count)
                for q in ix{guard Int(q)<p.vertexCount else{throw Failure.malformed("batch index")};indices.append(base+UInt32(q))}
            } else {
                guard p.indices.length>=p.count*4 else{throw Failure.malformed("batch index32")}
                let ix=UnsafeBufferPointer(start:p.indices.contents().assumingMemoryBound(to:UInt32.self),count:p.count)
                for q in ix{guard Int(q)<p.vertexCount else{throw Failure.malformed("batch index")};indices.append(base+q)}
            }
        }
        // Pin source geometry inventory; do not silently batch another revision.
        guard vertices.count==195881*8,indices.count==277281,slots.count==195881,indexStarts.count==737 else{return nil}
        guard let vb=vertices.withUnsafeBytes({device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)}),
              let ib=indices.withUnsafeBytes({device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)}),
              let sb=slots.withUnsafeBytes({device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:.storageModeShared)})else{throw Failure.metal}
        let library=try device.makeDefaultLibrary(bundle:.main),desc=MTLRenderPipelineDescriptor()
        desc.vertexFunction=library.makeFunction(name:"np1160EclipseBatchVertex")
        desc.fragmentFunction=library.makeFunction(name:"np1160EclipseBatchFragment")
        guard desc.vertexFunction != nil,desc.fragmentFunction != nil else{throw Failure.metal}
        desc.colorAttachments[0].pixelFormat = .bgra8Unorm;desc.depthAttachmentPixelFormat = .depth32Float
        let pipeline=try device.npMakeRenderPipelineState(descriptor:desc)
        // Fallback draw order/count/material/node/vertex values are unchanged.
        // Global indices are safe: every tile has zero morph targets and the
        // original vertex body uses vertex_id only for position and morph.
        for i in 1..<738{
            let d=draws[i];var p=d.primitive
            p.vertices=vb;p.indices=ib;p.indexType = .uint32;p.indexOffset=indexStarts[i-1]
            draws[i]=Draw(node:d.node,matrix:d.matrix,normal:d.normal,primitive:p)
        }
        let bytes=vb.length+ib.length+sb.length
        Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("NP1160_ECLIPSE_SHARED_SETUP ms=\((ProcessInfo.processInfo.systemUptime-start)*1000,privacy:.public) old_bytes=\(oldBytes,privacy:.public) new_bytes=\(bytes,privacy:.public) duplicate_bytes=0")
        return EclipseBatch(vertices:vb,indices:ib,slots:sb,indexCount:indices.count,pipeline:pipeline)
    }
    func prepareEclipseSharedPalette(arena:CarbonisFXStreamingBuffers568){
        eclipsePalette=nil
        guard let batch=eclipseSharedBatch else{return}
        eclipsePoses.removeAll(keepingCapacity:true);eclipseMaterials.removeAll(keepingCapacity:true)
        eclipsePoses.reserveCapacity(737);eclipseMaterials.reserveCapacity(737)
        for d in draws[1..<738]{
            guard let r=resolvedDraw(d),r.2 == .zero,r.3.x==0,r.3.y==0,r.3.z==0 else{return}
            eclipsePoses.append(EclipseBatchPose(node:r.0,nodeNormal:r.1))
            var m=d.primitive.material;m.coatPolish.z*=sourceMaterial.gloss
            eclipseMaterials.append(m)
        }
        guard MemoryLayout<EclipseBatchPose>.stride==128,MemoryLayout<Material>.stride==96 else{return}
        guard let nodes=arena.upload(eclipsePoses,as:.eclipseNodePalette),
              let mats=arena.upload(eclipseMaterials,as:.eclipseMaterialPalette)else{return}
        eclipsePalette=(batch,nodes,mats)
    }


}
#endif

