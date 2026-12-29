#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Native original Gold Melter body. Original 135 Hz history and refined
/// centerline are in C#; Metal draws the same four additive material layers.
final class NP1160GoldMetal{
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{var vp:simd_float4x4;var settings,layer:SIMD4<Float>}
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    private let projectile:NP1160ProjectileMetal
    init(device:MTLDevice,projectile:NP1160ProjectileMetal,format:MTLPixelFormat = .bgra8Unorm)throws{
        self.projectile=projectile
        let lib=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=lib.makeFunction(name:"np1160GoldVertex");d.fragmentFunction=lib.makeFunction(name:"np1160GoldFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.depthAttachmentPixelFormat = .depth32Float;d.colorAttachments[0].pixelFormat = format
        d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        d.colorAttachments[0].destinationRGBBlendFactor = .one
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .always;ds.isDepthWriteEnabled=false
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=state
    }
    func encode(_ e:MTLRenderCommandEncoder,core:NP1160NativeSession,matrices:NP1160FrameMatrices,arena:CarbonisFXStreamingBuffers568)throws{
        try core.withGoldFrame{a in
            if a.isEmpty{return}
            guard a.allSatisfy({$0.isFinite}),let stream=arena.upload(a,as:.goldRows) else{throw Failure.malformed}
            e.setCullMode(.none);e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth)
            e.setVertexBuffer(stream,offset:516*4,index:0)
            let vp=matrices.projection*matrices.view
            for i in 0..<Int(a[0]){
                let k=4+i*8,start=Int(a[k]),count=Int(a[k+1])
                guard start>=0,count>0,count%3==0,start+count<=Int(a[1]) else{throw Failure.malformed}
                var u=Uniforms(vp:vp,settings:SIMD4(a[k+2],a[k+4],a[k+5],a[k+6]),layer:SIMD4(a[k+7],a[k+3],0,0))
                e.setVertexBytes(&u,length:96,index:1);e.setFragmentBytes(&u,length:96,index:1)
                e.drawPrimitives(type:.triangle,vertexStart:start,vertexCount:count)
            }
            if a[2]>0{
                var transform=vp
                e.npSetRenderPipelineState(projectile.pipeline);e.setDepthStencilState(projectile.depth)
                e.setVertexBuffer(stream,offset:(516+Int(a[1])*5)*4,index:0)
                e.setVertexBytes(&transform,length:64,index:1)
                e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:Int(a[2])/7)
            }
        }
    }
}
#endif
