#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core
/// Depth tested original tetrahedron stream on drawable after world post.
/// Isolated HUD depth, no effect on game render depth/physics.
final class NP1160HudStatusMetal{
    enum Failure:Error{case metal}
    private let device:MTLDevice,mesh,pulse,flatMesh:MTLRenderPipelineState
    private let depth,flatDepth:MTLDepthStencilState
    private var target:MTLTexture?
    private var planetarium:HudPlanetariumMetal600?
    private var worldHUD:NP1160WorldHUDMetal?
    private var iconsPipeline:(MTLRenderPipelineState,MTLDepthStencilState)?
    init(device:MTLDevice)throws{
        self.device=device
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ v:String,_ f:String,blend:Bool,premultiplied:Bool=false)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:v);d.fragmentFunction=l.makeFunction(name:f)
            d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
            if blend{let a=d.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = premultiplied ? .one:.sourceAlpha;a.destinationRGBBlendFactor = .oneMinusSourceAlpha;a.sourceAlphaBlendFactor = .one;a.destinationAlphaBlendFactor = .oneMinusSourceAlpha}
            return try device.makeRenderPipelineState(descriptor:d)
        }
        mesh=try pipeline("np1160HudStatusVertex","np1160HudStatusFragment",blend:false)
        pulse=try pipeline("np1160HudPulseVertex","np1160HudPulseFragment",blend:true)
        flatMesh=try pipeline("np1160HudStatusVertex","np1160HudStatusFragment",blend:true,premultiplied:true)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let d=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};depth=d
        ds.depthCompareFunction = .always;ds.isDepthWriteEnabled=false
        guard let fd=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};flatDepth=fd
    }
    func encodeTunnelPlasma(_ command:MTLCommandBuffer,drawable:MTLTexture,core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568,aspect:Float)throws{
        try core.withTunnelPlasma(aspect:Double(aspect)){a in
            if a.isEmpty{return}
            if target?.width != drawable.width || target?.height != drawable.height{
                let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:drawable.width,height:drawable.height,mipmapped:false);desc.storageMode = .private;desc.usage = [.renderTarget];target=device.makeTexture(descriptor:desc)
            }
            guard let target,let stream=arena.upload(a,as:.tunnelPlasmaHUD)else{throw Failure.metal}
            let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=drawable;pass.colorAttachments[0].loadAction = .load;pass.colorAttachments[0].storeAction = .store
            pass.depthAttachment.texture=target;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .dontCare
            guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal};defer{e.endEncoding()}
            let source:Float=16/9;var fit=SIMD2(min(1,source/aspect),min(1,aspect/source))
            e.setCullMode(.none);e.setRenderPipelineState(flatMesh);e.setDepthStencilState(flatDepth);e.setVertexBuffer(stream,offset:0,index:0);e.setVertexBytes(&fit,length:8,index:1);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:a.count/7)
        }
    }
    func encode(_ command:MTLCommandBuffer,drawable:MTLTexture,core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568,frame:NPRenderFrame,icons:[NP1160ActorBatchPlan.Family:NP1160StaticGLBMetal],shadow:NP1160HomeTerrainMetal.Shadow,environment:NP1160FilmSkyMetal.Environment)throws{
        let r=core.cachedHudRows
        guard r.count==392,r[0]>0 else{return}
        if target?.width != drawable.width || target?.height != drawable.height{
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:drawable.width,height:drawable.height,mipmapped:false)
            d.storageMode = .private;d.usage = [.renderTarget];target=device.makeTexture(descriptor:d)
        }
        guard let target else{throw Failure.metal}
        let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=drawable;pass.colorAttachments[0].loadAction = .load;pass.colorAttachments[0].storeAction = .store
        pass.depthAttachment.texture=target;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .dontCare
        do{
        guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal};defer{e.endEncoding()}
        e.setCullMode(.none)
        if r[14]>0{
            var rgba=SIMD4(r[15],r[16],r[17],r[14])
            e.setRenderPipelineState(pulse);e.setDepthStencilState(flatDepth);e.setFragmentBytes(&rgba,length:16,index:0)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        }
        // The labels and their bars follow the same presented world camera
        // in this command buffer, never a separate SwiftUI frame.
        try core.withWorldMarks{rows in
            if !rows.isEmpty{
                if worldHUD==nil{worldHUD=try NP1160WorldHUDMetal(device:device)}
                let aspect=Float(drawable.width)/Float(drawable.height),source:Float=16/9
                try worldHUD?.encode(e,rows:rows,core:core,arena:arena,fit:SIMD2(min(1,source/aspect),min(1,aspect/source)),depth:flatDepth)
            }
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
        let models=try core.hudModels()
        // The four HUD icons reuse the world pickup GPU buffers and materials.
        // Screen-space projection, original source icon pose, isolated depth.
        let families:[NP1160ActorBatchPlan.Family]=[.energy,.bomb,.shield,.boost]
        let aspect=Float(drawable.width)/Float(drawable.height),source:Float=16/9
        let fit=SIMD2(min(1,source/aspect),min(1,aspect/source))
        let ortho=simd_float4x4(columns:(SIMD4(fit.x/640,0,0,0),SIMD4(0,-fit.y/360,0,0),SIMD4(0,0,-1/4000,0),SIMD4(-fit.x,fit.y,0.5,1)))
        let matrices=NP1160FrameMatrices(view:matrix_identity_float4x4,projection:ortho,pilot:matrix_identity_float4x4)
        let fill=Float(try core.settings(.choice,id:148))*0.0065
        func rot(_ x:Float,_ axis:SIMD3<Float>)->simd_float4x4{simd_float4x4(simd_quatf(angle:x*Float.pi/180,axis:axis))}
        for i in families.indices{
            let o=i*12
            guard models[o]>0,let icon=icons[families[i]]else{continue}
            if iconsPipeline==nil{iconsPipeline=try NP1160StaticGLBMetal.makePipeline(device:device)}
            guard let pipeline=iconsPipeline else{throw Failure.metal}
            let normalization=try icon.hudIconMatrix(radius:models[o+3])
            var translation=matrix_identity_float4x4;translation.columns.3=SIMD4(models[o+1],models[o+2],0,1)
            let model=translation*rot(models[o+4],SIMD3(0,1,0))*rot(models[o+5],SIMD3(1,0,0))*rot(models[o+6],SIMD3(0,0,1))*simd_float4x4(diagonal:SIMD4(1,-1,1,1))*normalization
            guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
            _=icon.encode(e,frame:frame,matrices:matrices,instances:nil,offset:0,count:1,variant:nil,shadow:shadow,environment:environment,reflected:pipeline,itemFill:fill,atlasMatrix:model,hudIcon:true)
            e.endEncoding()
        }
        if models[48]>0{
            if planetarium==nil{planetarium=try HudPlanetariumMetal600(device:device,nativeSource:true)}
            try planetarium?.renderNative(command:command,drawable:drawable,depthTexture:target,model:models,seconds:Double(r[32]))
        }
    }
}
#endif
