#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Source neutral vortex: GPU-evaluated trajectories/streaks, exact ground
/// envelope and view LOD. Frame data carries HUD vitality and local light.
final class NP1160VortexMetal{
    enum Failure:Error{case metal}
    private struct Uniforms{var vp:simd_float4x4;var n,east,w,settings,res:SIMD4<Float>}
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    private(set) var rows=[Float]()
    init(device:MTLDevice)throws{
        let l=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:"np1160VortexVertex");d.fragmentFunction=l.makeFunction(name:"np1160VortexFragment")
        d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
        d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .one;d.colorAttachments[0].destinationRGBBlendFactor = .one
        d.colorAttachments[0].sourceAlphaBlendFactor = .one;d.colorAttachments[0].destinationAlphaBlendFactor = .one
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=false
        guard let dd=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};depth=dd
    }
    func prepare(core:NP1160NativeSession)throws{
        rows.removeAll(keepingCapacity:true);try core.withVortexFrame{rows.append(contentsOf:$0)}
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,width:Int,height:Int){
        guard rows.count==56,rows[0]>0 else{return}
        var u=Uniforms(vp:matrices.projection*matrices.view,n:SIMD4(rows[4],rows[5],rows[6],0),east:SIMD4(rows[7],rows[8],rows[9],0),
            w:SIMD4(rows[10],rows[11],rows[12],0),settings:SIMD4(rows[1],rows[2],rows[3],0),res:SIMD4(Float(width),Float(height),0,0))
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:0)
        rows.withUnsafeBufferPointer{e.setVertexBytes($0.baseAddress!.advanced(by:24),length:32*4,index:1)}
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:Int(rows[0])*6)
    }
}
#endif
