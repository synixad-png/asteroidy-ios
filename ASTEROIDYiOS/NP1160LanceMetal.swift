#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core
/// The actual source LANCE rocket mesh and shared fracture/LANCE cloud pipeline.
final class NP1160LanceMetal {
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{var view,projection:simd_float4x4;var light:SIMD4<Float>}
    private let mesh:MTLBuffer
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    private let cloudPipe:MTLRenderPipelineState,cloudDepth:MTLDepthStencilState
    init(device:MTLDevice,fracture:NP1160FractureMetal,format:MTLPixelFormat = .bgra8Unorm)throws{
        mesh=try NP1160NativeAssets.withBytes(.lanceMesh){a in
            guard a.count>0,a.count%120==0,
                let b=device.makeBuffer(bytes:a.baseAddress!,length:a.count,options:[]) else{throw Failure.malformed}
            return b
        }
        cloudPipe=fracture.cloudPipe;cloudDepth=fracture.cloudDepth
        let lib=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=lib.makeFunction(name:"np1160LanceVertex")
        d.fragmentFunction=lib.makeFunction(name:"np1160LanceFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.depthAttachmentPixelFormat = .depth32Float;d.colorAttachments[0].pixelFormat = format
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=state
    }
    func encode(_ e:MTLRenderCommandEncoder,core:NP1160NativeSession,frame:NPRenderFrame,matrices:NP1160FrameMatrices,arena:CarbonisFXStreamingBuffers568)throws{
        try core.withLanceFrame{a in
            if a.isEmpty{return}
            guard a.allSatisfy({$0.isFinite}),let stream=arena.upload(a,as:.lanceRows) else{throw Failure.malformed}
            let count=Int(a[0]),clouds=Int(a[1]);e.setCullMode(.none)
            if count>0{
                var u=Uniforms(view:matrices.view,projection:matrices.projection,light:matrices.view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0))
                e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth)
                e.setVertexBuffer(mesh,offset:0,index:0);e.setVertexBuffer(stream,offset:16,index:2)
                e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
                e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
                e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:mesh.length/40,instanceCount:count)
            }
            if clouds>0{
                var u=(matrices.view,matrices.projection,SIMD4<Float>(a[2],0,0,0))
                e.npSetRenderPipelineState(cloudPipe);e.setDepthStencilState(cloudDepth)
                e.setVertexBuffer(stream,offset:(4+count*16)*4,index:0)
                e.setVertexBytes(&u,length:144,index:1)
                e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:6,instanceCount:clouds)
            }
        }
    }
}
#endif
