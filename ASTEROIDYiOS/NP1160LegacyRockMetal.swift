#if NP1160_NATIVE_CORE
import CryptoKit
import MetalKit
import Foundation
import simd
import NP1160Core

/// Original PC's 10-float coloured vertex streams, shared by AMIGA and
/// MORPH's short-lived fragments. A single immutable buffer per needed bank.
final class NP1160LegacyRockMetal {
    enum Failure:Error {case malformed,metal}
    var sourceLighting=NP1160SourceLightingSettings()
    private struct Uniforms{var view,projection,shadowProjection,model:simd_float4x4;var sun,settings:SIMD4<Float>}
    private let terrain,amiga,legacy:MTLBuffer?
    private let pipeline,shadowPipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    init(device:MTLDevice,mission:Int32,format:MTLPixelFormat = .bgra8Unorm)throws{
        func bank(_ source:NP1160NativeAssets.Source,_ bytes:Int,_ digest:String)throws->MTLBuffer{
            try NP1160NativeAssets.withData(source){d in
                guard d.count==bytes,SHA256.hash(data:d).map({String(format:"%02x",$0)}).joined()==digest,
                      let b=d.withUnsafeBytes({device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:[])}) else{throw Failure.malformed}
                return b
            }
        }
        terrain=mission==25 ? try bank(.amigaTerrain,758400,"c96ac4db5e02edc8bdadb1083dee04a112c4ddc1705cd202f255a210224dbfa2"):nil
        amiga=mission==25 ? try bank(.amigaRock,171120,"6ad939c40d26db7a8371aab2586d47690382de5467690edf4467f0da69cd0f44"):nil
        legacy=(17...19).contains(mission) ? try bank(.legacyRocks,3072000,"bfc38aa4c43a830a429e0928100685a2fe90aae03e5cf1631fadbf45c9845fa9"):nil
        let library=try device.makeDefaultLibrary(bundle:.main)
        func make(_ shadow:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=library.makeFunction(name:shadow ? "np1160LegacyShadow":"np1160LegacyVertex")
            if !shadow{d.fragmentFunction=library.makeFunction(name:"np1160LegacyFragment");d.colorAttachments[0].pixelFormat = format}
            guard d.vertexFunction != nil,shadow || d.fragmentFunction != nil else{throw Failure.metal}
            d.depthAttachmentPixelFormat = .depth32Float
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        pipeline=try make(false);shadowPipeline=try make(true)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=state
    }
    private func render(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                        shadow:NP1160HomeTerrainMetal.Shadow,environment:NP1160FilmSkyMetal.Environment,
                        mesh:MTLBuffer,meshOffset:Int,vertices:Int,instances:MTLBuffer?,offset:Int,count:Int,coat:Bool,model:simd_float4x4,burrowCut:NP1160BurrowCut=NP1160BurrowCut(),film:Bool=false){
        burrowCut.bind(e)
        var u=Uniforms(view:matrices.view,projection:matrices.projection,shadowProjection:shadow.viewProjection,model:model,
                       sun:matrices.view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0),
                       settings:SIMD4(frame.clock,coat ? 1:0,frame.shell_radius-15,instances == nil ? 0:1))
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.back);e.setFrontFacing(film ? .clockwise:.counterClockwise)
        e.setVertexBuffer(mesh,offset:meshOffset,index:0)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        if let instances{e.setVertexBuffer(instances,offset:offset,index:2)}
        else{var identity=matrix_identity_float4x4;e.setVertexBytes(&identity,length:64,index:2)}
        var lightOptions=sourceLighting.uniform;e.setFragmentBytes(&lightOptions,length:16,index:15)
        e.setFragmentTexture(shadow.map,index:5);e.setFragmentTexture(environment.panorama,index:6)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:vertices,instanceCount:count)
        e.setCullMode(.none)
    }
    func planet(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                shadow:NP1160HomeTerrainMetal.Shadow,environment:NP1160FilmSkyMetal.Environment,burrowCut:NP1160BurrowCut=NP1160BurrowCut(),filmModel:simd_float4x4?=nil){
        guard let terrain else{return}
        let scale=(frame.shell_radius-15)/1.00200009
        render(e,frame:frame,matrices:matrices,shadow:shadow,environment:environment,mesh:terrain,meshOffset:0,
               vertices:18960,instances:nil,offset:0,count:1,coat:environment.modernGalaxy,model:filmModel ?? simd_float4x4(diagonal:SIMD4(scale,scale,scale,1)),burrowCut:burrowCut,film:filmModel != nil)
    }
    private func rockMesh(_ family:NP1160ActorBatchPlan.Family,_ variant:Int)->(MTLBuffer,Int,Int)?{
        if family == .amigaRock,let amiga{return(amiga,0,4278)}
        if family == .legacyRock,let legacy,(0..<80).contains(variant){return(legacy,variant*960*40,960)}
        return nil
    }
    func rock(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
              shadow:NP1160HomeTerrainMetal.Shadow,environment:NP1160FilmSkyMetal.Environment,instances:MTLBuffer,offset:Int,count:Int,
              family:NP1160ActorBatchPlan.Family,variant:Int){
        guard let (mesh,o,n)=rockMesh(family,variant),count>0 else{return}
        render(e,frame:frame,matrices:matrices,shadow:shadow,environment:environment,mesh:mesh,meshOffset:o,vertices:n,
               instances:instances,offset:offset,count:count,coat:false,model:matrix_identity_float4x4)
    }
    func shadow(_ e:MTLRenderCommandEncoder,vp:simd_float4x4,instances:MTLBuffer,offset:Int,count:Int,
                family:NP1160ActorBatchPlan.Family,variant:Int){
        guard let (mesh,o,n)=rockMesh(family,variant),count>0 else{return}
        var m=vp;e.npSetRenderPipelineState(shadowPipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBuffer(mesh,offset:o,index:0);e.setVertexBytes(&m,length:64,index:1);e.setVertexBuffer(instances,offset:offset,index:2)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:n,instanceCount:count)
    }
}
#endif
