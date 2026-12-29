#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Depth tested original tetrahedron stream on drawable after world post.
/// Isolated HUD depth, no effect on game render depth/physics.
final class NP1160HudStatusMetal{
    enum Failure:Error{case metal}
    private let device:MTLDevice,mesh,pulse:MTLRenderPipelineState
    private let depth,flatDepth:MTLDepthStencilState
    private var target:MTLTexture?
    init(device:MTLDevice)throws{
        self.device=device
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ v:String,_ f:String,blend:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:v);d.fragmentFunction=l.makeFunction(name:f)
            d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
            if blend{let a=d.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .sourceAlpha;a.destinationRGBBlendFactor = .oneMinusSourceAlpha;a.sourceAlphaBlendFactor = .one;a.destinationAlphaBlendFactor = .oneMinusSourceAlpha}
            return try device.makeRenderPipelineState(descriptor:d)
        }
        mesh=try pipeline("np1160HudStatusVertex","np1160HudStatusFragment",blend:false)
        pulse=try pipeline("np1160HudPulseVertex","np1160HudPulseFragment",blend:true)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let d=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};depth=d
        ds.depthCompareFunction = .always;ds.isDepthWriteEnabled=false
        guard let fd=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};flatDepth=fd
    }
    func encode(_ command:MTLCommandBuffer,drawable:MTLTexture,core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568)throws{
        let r=core.cachedHudRows
        guard r.count==392,r[0]>0 else{return}
        if target?.width != drawable.width || target?.height != drawable.height{
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:drawable.width,height:drawable.height,mipmapped:false)
            d.storageMode = .private;d.usage = [.renderTarget];target=device.makeTexture(descriptor:d)
        }
        guard let target else{throw Failure.metal}
        let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=drawable;pass.colorAttachments[0].loadAction = .load;pass.colorAttachments[0].storeAction = .store
        pass.depthAttachment.texture=target;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .dontCare
        guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal};defer{e.endEncoding()}
        e.setCullMode(.none)
        if r[14]>0{
            var rgba=SIMD4(r[15],r[16],r[17],r[14])
            e.setRenderPipelineState(pulse);e.setDepthStencilState(flatDepth);e.setFragmentBytes(&rgba,length:16,index:0)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        }
        try core.withHudStatus{a in
            if a.isEmpty{return}
            guard let stream=arena.upload(a,as:.hudStatusVertices)else{throw Failure.metal}
            let aspect=Float(drawable.width)/Float(drawable.height),source:Float=16/9
            var fit=SIMD2(min(1,source/aspect),min(1,aspect/source))
            e.setRenderPipelineState(mesh);e.setDepthStencilState(depth);e.setVertexBuffer(stream,offset:0,index:0)
            e.setVertexBytes(&fit,length:8,index:1);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:a.count/7)
        }
    }
}
#endif
