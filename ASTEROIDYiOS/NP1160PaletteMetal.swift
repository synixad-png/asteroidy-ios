#if NP1160_NATIVE_CORE
import MetalKit
/// Source EndFrame ApplyPalette62: RGB multiplies encoded destination color,
/// before presentation, no second texture and no shader pass for original.
final class NP1160PaletteMetal{
    enum Failure:Error{case render}
    private let pipeline:MTLRenderPipelineState
    init(device:MTLDevice)throws{
        let l=try device.makeDefaultLibrary(bundle:.main),d=MTLRenderPipelineDescriptor()
        d.vertexFunction=l.makeFunction(name:"np1160PaletteVertex");d.fragmentFunction=l.makeFunction(name:"np1160PaletteFragment")
        let a=d.colorAttachments[0]!;a.pixelFormat = .bgra8Unorm;a.isBlendingEnabled=true
        a.sourceRGBBlendFactor = .destinationColor;a.destinationRGBBlendFactor = .zero
        a.sourceAlphaBlendFactor = .destinationAlpha;a.destinationAlphaBlendFactor = .zero
        pipeline=try device.makeRenderPipelineState(descriptor:d)
    }
    func encode(_ command:MTLCommandBuffer,drawable:MTLTexture,core:NP1160NativeSession)throws{
        let choice=try core.activePalette()
        guard choice>0 else{return}
        let b=NP1160PalettePolicy.color(choice)
        var tint=SIMD4<Float>(Float(b.x)/255,Float(b.y)/255,Float(b.z)/255,1)
        let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=drawable
        pass.colorAttachments[0].loadAction = .load;pass.colorAttachments[0].storeAction = .store
        guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.render}
        e.setRenderPipelineState(pipeline);e.setCullMode(.none)
        e.setFragmentBytes(&tint,length:16,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
    }
}
#endif
