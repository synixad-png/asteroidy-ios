#if NP1160_NATIVE_CORE
import MetalKit
final class NP1160FilmHandoffMetal{
    private let device:MTLDevice,pipeline:MTLRenderPipelineState
    private var sky:MTLTexture?
    init(device:MTLDevice,format:MTLPixelFormat)throws{
        self.device=device
        guard let l=device.makeDefaultLibrary()else{throw NP1160SolarFilmMetal.Failure.metal("handoff library")}
        let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:"np1160FilmHandoffVertex");d.fragmentFunction=l.makeFunction(name:"np1160FilmHandoffFragment")
        let a=d.colorAttachments[0]!;a.pixelFormat=format;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .sourceAlpha;a.destinationRGBBlendFactor = .oneMinusSourceAlpha;a.sourceAlphaBlendFactor = .sourceAlpha;a.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        pipeline=try device.makeRenderPipelineState(descriptor:d)
    }
    static func mix(_ seconds:Double)->Float{let t=Float(max(0,min(1,seconds/1.4)));return t*t*(3-2*t)}
    func render(_ c:MTLCommandBuffer,drawable:MTLTexture,startup:NP1160StartupMetal,film:NP1160SolarFilmMetal,dt:Double,seconds:Double,station:NP1160SolarFilmMetal.Objects,escorts:NP1160SolarFilmMetal.Objects)throws{
        let mix=Self.mix(seconds)
        if mix<1{
            if sky?.width != drawable.width || sky?.height != drawable.height{
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:drawable.pixelFormat,width:drawable.width,height:drawable.height,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget];sky=device.makeTexture(descriptor:d)
            }
            guard let sky else{throw NP1160SolarFilmMetal.Failure.metal("handoff sky")}
            try startup.renderHandoff(c,target:sky,dt:dt,seconds:seconds)
        }
        try film.render(c,drawable:drawable,seconds:seconds,handoff:true,station:station,escorts:escorts)
        if mix<1,let sky{
            let p=MTLRenderPassDescriptor();p.colorAttachments[0].texture=drawable;p.colorAttachments[0].loadAction = .load;p.colorAttachments[0].storeAction = .store
            guard let e=c.makeRenderCommandEncoder(descriptor:p)else{throw NP1160SolarFilmMetal.Failure.metal("handoff encoder")}
            var opacity=1-mix;e.setRenderPipelineState(pipeline);e.setFragmentBytes(&opacity,length:4,index:0);e.setFragmentTexture(sky,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
        }else{sky=nil}
    }
}
#endif
