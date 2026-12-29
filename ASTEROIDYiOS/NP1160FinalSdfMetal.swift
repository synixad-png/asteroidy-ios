#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Original M24 SDF planet-boss; uses the current camera and shared arena.
final class NP1160FinalSdfMetal {
    enum Failure:Error {case malformed,metal}
    private struct Uniforms {var vp,inverseVP,inverseView,view:simd_float4x4}
    private let pipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    private var frameBuffer:MTLBuffer?
    var active:Bool {frameBuffer != nil}
    init(device:MTLDevice)throws{
        let lib=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=lib.makeFunction(name:"np1160FinalSdfVertex")
        d.fragmentFunction=lib.makeFunction(name:"np1160FinalSdfFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=state
    }
    func prepare(core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568)throws{
        try core.withBossFrame{try prepare(values:$0,arena:arena)}
    }
    func prepare(values a:UnsafeBufferPointer<Float>,arena:CarbonisFXStreamingBuffers568)throws{
        frameBuffer=nil
        if a.isEmpty{return}
        guard a.count==104,a[2]>0,a[15]==1,a.allSatisfy({$0.isFinite}),
              let b=arena.upload(a,as:.bossParts) else{throw Failure.malformed}
        frameBuffer=b
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,root:simd_float4x4=matrix_identity_float4x4,lights:NP1160TrophyBossLights=NP1160TrophyBossLights()){
        guard let frameBuffer else{return}
        let view=matrices.view*root,vp=matrices.projection*view
        var u=Uniforms(vp:vp,inverseVP:simd_inverse(vp),inverseView:simd_inverse(view),view:view)
        var lighting=lights
        e.setFragmentBytes(&lighting,length:MemoryLayout<NP1160TrophyBossLights>.stride,index:6)
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:0)
        e.setFragmentBuffer(frameBuffer,offset:0,index:1)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
    }
}
#endif
