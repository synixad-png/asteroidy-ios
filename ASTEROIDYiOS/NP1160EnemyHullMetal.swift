#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Instanced current source hulls, using the old port's existing material
/// evaluator. NP1160 combat-specific PBR, engines and hit effects still pending.
final class NP1160EnemyHullMetal {
    enum Failure:Error {case metal}
    private struct Uniforms {var view,projection:simd_float4x4}
    let mesh:MTLBuffer
    let texture:MTLTexture
    let count:Int
    private let pipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    var searchlights=NP1160SearchlightUniforms()
    var sourceLighting=NP1160SourceLightingSettings(),sourceSun=SIMD4<Float>(0,0,0,0)
    init(device:MTLDevice,kind:NP1160NativeShipSource.Kind,
         pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState)throws {
        self.pipeline=pipeline;self.depth=depth
        let source=try NP1160NativeShipSource.load(kind)
        guard let buffer=source.mesh.vertices.withUnsafeBytes({ b in
            b.baseAddress.flatMap{device.makeBuffer(bytes:$0,length:b.count,options:[])}
        }) else {throw Failure.metal}
        mesh=buffer;count=source.mesh.vertexCount
        texture=try MTKTextureLoader(device:device).newTexture(data:source.texture,
            options:[.SRGB:false,.generateMipmaps:false,.origin:MTKTextureLoader.Origin.topLeft])
    }
    static func makePipeline(device:MTLDevice,reflection:Bool=false,format:MTLPixelFormat = .bgra8Unorm)throws->(MTLRenderPipelineState,MTLDepthStencilState){
        let library=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=library.makeFunction(name:"np1160EnemyHullVertex")
        d.fragmentFunction=library.makeFunction(name:"np1160EnemyHullFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.colorAttachments[0].pixelFormat = reflection ? .bgra8Unorm:format;d.depthAttachmentPixelFormat = reflection ? .depth32Float_stencil8:.depth32Float
        if reflection{d.stencilAttachmentPixelFormat = .depth32Float_stencil8}
        let p=try device.npMakeRenderPipelineState(descriptor:d)
        let desc=MTLDepthStencilDescriptor()
        desc.depthCompareFunction = .lessEqual;desc.isDepthWriteEnabled=true
        guard let depth=device.makeDepthStencilState(descriptor:desc) else{throw Failure.metal}
        return(p,depth)
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,
                instances:MTLBuffer,offset:Int,instanceCount:Int,reflected:(MTLRenderPipelineState,MTLDepthStencilState)?=nil,relayProgress:Float=0){
        guard instanceCount>0 else{return}
        var u=Uniforms(view:matrices.view,projection:matrices.projection)
        e.npSetRenderPipelineState(reflected?.0 ?? pipeline);e.setDepthStencilState(reflected?.1 ?? depth);e.setCullMode(.none)
        e.setVertexBuffer(mesh,offset:0,index:0)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setVertexBuffer(instances,offset:offset,index:2)
        var progress=relayProgress;e.setFragmentBytes(&progress,length:4,index:3)
        var lightOptions=sourceLighting.uniform;var sun=matrices.view*SIMD4(sourceSun.x,sourceSun.y,sourceSun.z,0);sun.w=sourceSun.w
        e.setFragmentBytes(&lightOptions,length:16,index:15);e.setFragmentBytes(&sun,length:16,index:16)
        searchlights.bind(e);e.setFragmentTexture(texture,index:0)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count,instanceCount:instanceCount)
    }
    func encodeDepth(_ e:MTLRenderCommandEncoder,pipeline:MTLRenderPipelineState,
                     vp:simd_float4x4,instances:MTLBuffer,offset:Int,instanceCount:Int) {
        guard instanceCount>0 else{return}
        var u=(vp,matrix_identity_float4x4)
        e.npSetRenderPipelineState(pipeline)
        e.setVertexBuffer(mesh,offset:0,index:0)
        e.setVertexBytes(&u,length:MemoryLayout.size(ofValue:u),index:1)
        e.setVertexBuffer(instances,offset:offset,index:2)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count,instanceCount:instanceCount)
    }

}
#endif
