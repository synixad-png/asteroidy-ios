#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Experimental planet dome (source OFF by default). Source core owns all
/// 16 animation modes and original settings; no extra per-frame GPU buffers.
final class NP1160DomeMetal{
    enum Failure:Error{case metal,malformed}
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    init(device:MTLDevice,format:MTLPixelFormat)throws{
        let l=try device.makeDefaultLibrary(bundle:.main),d=MTLRenderPipelineDescriptor()
        d.vertexFunction=l.makeFunction(name:"np1160ProjectileVertex");d.fragmentFunction=l.makeFunction(name:"np1160ProjectileFragment")
        d.colorAttachments[0].pixelFormat=format;d.depthAttachmentPixelFormat = .depth32Float
        d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        d.colorAttachments[0].destinationRGBBlendFactor = .one
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=false
        guard let state=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};depth=state
    }
    func encode(_ e:MTLRenderCommandEncoder,core:NP1160NativeSession,matrices:NP1160FrameMatrices,arena:CarbonisFXStreamingBuffers568)throws{
        try core.withDomeFrame{r in
            if r.isEmpty{return}
            guard r.allSatisfy({$0.isFinite}),(1...4).contains(Int(r[0])),let b=arena.upload(r,as:.domeRows)else{throw Failure.malformed}
            e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
            e.setVertexBuffer(b,offset:13*4,index:0);var vp=matrices.projection*matrices.view
            e.setVertexBytes(&vp,length:64,index:1)
            for i in 0..<Int(r[0]){
                let mode=Int(r[1+i*3]),start=Int(r[2+i*3]),count=Int(r[3+i*3])
                guard (mode==4||mode==1),start>=0,count>0,start+count<=(r.count-13)/7 else{throw Failure.malformed}
                e.drawPrimitives(type:mode==4 ? .triangle:.line,vertexStart:start,vertexCount:count)
            }
        }
    }
}
#endif
