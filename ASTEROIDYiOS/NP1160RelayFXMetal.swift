#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Reuse generic seven-float source vertices; original SRC_ALPHA, ONE
/// interpolation and a single frame buffer shared by main/reflected passes.
final class NP1160RelayFXMetal {
    enum Failure:Error{case metal}
    private let pipeline:MTLRenderPipelineState,reflectedPipeline:MTLRenderPipelineState?,depth:MTLDepthStencilState
    private var packed=[Float](),ranges:[Int:Range<Int>]=[:]
    private var buffer:MTLBuffer?
    init(device:MTLDevice,reflection:Bool,format:MTLPixelFormat = .bgra8Unorm)throws{
        let l=try device.makeDefaultLibrary(bundle:.main)
        func make(_ reflection:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=l.makeFunction(name:"np1160ProjectileVertex")
            d.fragmentFunction=l.makeFunction(name:"np1160ProjectileFragment")
            guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
            d.depthAttachmentPixelFormat = reflection ? .depth32Float_stencil8:.depth32Float
            if reflection{d.stencilAttachmentPixelFormat = .depth32Float_stencil8}
            d.colorAttachments[0].pixelFormat = reflection ? .bgra8Unorm:format
            d.colorAttachments[0].isBlendingEnabled=true
            d.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
            d.colorAttachments[0].destinationRGBBlendFactor = .one
            d.colorAttachments[0].sourceAlphaBlendFactor = .sourceAlpha
            d.colorAttachments[0].destinationAlphaBlendFactor = .one
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        pipeline=try make(false);reflectedPipeline=reflection ? try make(true):nil
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=false
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal}
        depth=state
    }
    func prepare(core:NP1160NativeSession,matrices:NP1160FrameMatrices,plans:[NP1160MirrorPlanarMetal.ViewPlan],arena:CarbonisFXStreamingBuffers568)throws{
        packed.removeAll(keepingCapacity:true);ranges.removeAll(keepingCapacity:true);buffer=nil
        let eye=simd_inverse(matrices.view).columns.3
        try core.withRelayFX(eyeX:eye.x,eyeY:eye.y,eyeZ:eye.z){rows in
            packed.append(contentsOf:rows);ranges[-1]=0..<packed.count
        }
        // No live relays means no reflected beacon or transfer path.
        if !packed.isEmpty{
            for pane in plans{
                let m=pane.matrices.view,ey=simd_inverse(m).columns.3,n=pane.normal,s=pane.slopes
                let planes=[m.columns.0.x,m.columns.0.y,m.columns.0.z,m.columns.0.w,
                            m.columns.1.x,m.columns.1.y,m.columns.1.z,m.columns.1.w,
                            m.columns.2.x,m.columns.2.y,m.columns.2.z,m.columns.2.w,
                            m.columns.3.x,m.columns.3.y,m.columns.3.z,m.columns.3.w,
                            n.x,n.y,n.z,pane.distance,s.x,s.y,s.z,s.w]
                let first=packed.count
                try core.withRelayFXReflected(eyeX:ey.x,eyeY:ey.y,eyeZ:ey.z,planes:planes){packed.append(contentsOf:$0)}
                if packed.count>first{ranges[pane.id]=first..<packed.count}
            }
        }
        if !packed.isEmpty{
            guard let stream=arena.upload(packed,as:.relayFXRows) else{throw Failure.metal};buffer=stream
        }
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,pane:Int = -1,reflectedDepth:MTLDepthStencilState?=nil){
        guard let buffer,let range=ranges[pane],!range.isEmpty else{return}
        if reflectedDepth != nil{
            guard let reflectedPipeline else{return}
            e.npSetRenderPipelineState(reflectedPipeline);e.setDepthStencilState(reflectedDepth!)
        }else{e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth)}
        var vp=matrices.projection*matrices.view
        e.setCullMode(.none)
        e.setVertexBuffer(buffer,offset:range.lowerBound*4,index:0)
        e.setVertexBytes(&vp,length:64,index:1)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:range.count/7)
    }
}
#endif
