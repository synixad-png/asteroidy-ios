#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Source BOREAS searchlights: two 3D crossed ribbons plus the same
/// directional illumination uniforms for fighters/ferrofluid rock surfaces.
struct NP1160SearchlightUniforms{
    var a=SIMD4<Float>.zero,ad=SIMD4<Float>.zero,b=SIMD4<Float>.zero,bd=SIMD4<Float>.zero
    var active:Bool{a.w>0.5}
    func inView(_ view:simd_float4x4)->NP1160SearchlightUniforms{
        guard active else{return self}
        return NP1160SearchlightUniforms(a:view*a,ad:view*ad,b:view*b,bd:view*bd)
    }
    func bind(_ e:MTLRenderCommandEncoder){var u=self;e.setFragmentBytes(&u,length:64,index:13)}
}
final class NP1160SearchlightMetal{
    enum Failure:Error{case metal}
    private struct Uniforms{var vp:simd_float4x4;var world:NP1160SearchlightUniforms}
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    private(set) var world=NP1160SearchlightUniforms()
    init(device:MTLDevice)throws{
        let l=try device.makeDefaultLibrary(bundle:.main),d=MTLRenderPipelineDescriptor()
        d.vertexFunction=l.makeFunction(name:"np1160SearchlightVertex");d.fragmentFunction=l.makeFunction(name:"np1160SearchlightFragment")
        d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
        d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        d.colorAttachments[0].destinationRGBBlendFactor = .one
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=false
        guard let state=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};depth=state
    }
    func prepare(core:NP1160NativeSession)throws{
        world=NP1160SearchlightUniforms()
        try core.withSearchlights{r in
            if r.count==12{world=NP1160SearchlightUniforms(a:SIMD4(r[0],r[1],r[2],1),ad:SIMD4(r[3],r[4],r[5],0),b:SIMD4(r[6],r[7],r[8],1),bd:SIMD4(r[9],r[10],r[11],0))}
        }
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices){
        guard world.active else{return}
        var u=Uniforms(vp:matrices.projection*matrices.view,world:world)
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:0)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:156)
    }
}
#endif
