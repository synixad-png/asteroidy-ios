#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Original MIT source optical map, 960-square emission and four levels of
/// separable bloom. No legacy bitmap approximation, WebView or video.
final class NP1160BlackHoleMetal{
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{var res,centerTilt:SIMD4<Float>}
    private let emissionPipeline,blurPipeline,compositePipeline:MTLRenderPipelineState
    private let maps:[MTLTexture],bloom:[MTLTexture],hdr:MTLTexture
    let result:MTLTexture
    private var lastTime:Float?
    init(device:MTLDevice)throws{
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ fragment:String,_ format:MTLPixelFormat)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:"np1160SolarQuad");d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat=format
            return try device.makeRenderPipelineState(descriptor:d)
        }
        emissionPipeline=try pipeline("np1160BlackEmission",.rgba16Float)
        blurPipeline=try pipeline("np1160BlackBlur",.rgba16Float)
        compositePipeline=try pipeline("np1160BlackComposite",.bgra8Unorm)
        maps=try NP1160NativeAssets.withBytes(.blackOptical){raw in
            guard raw.count==12+3*960*960*16,String(decoding:raw.prefix(8),as:UTF8.self)=="BH779MAP",
                  raw.loadUnaligned(fromByteOffset:8,as:Int32.self)==960 else{throw Failure.malformed}
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:960,height:960,mipmapped:false);d.storageMode = .shared;d.usage = .shaderRead
            var list=[MTLTexture]()
            for i in 0..<3{guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal}
                t.replace(region:MTLRegionMake2D(0,0,960,960),mipmapLevel:0,withBytes:raw.baseAddress!.advanced(by:12+i*960*960*16),bytesPerRow:960*16);list.append(t)}
            return list
        }
        func target(_ size:Int,_ format:MTLPixelFormat)throws->MTLTexture{
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:size,height:size,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
            guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal};return t
        }
        hdr=try target(960,.rgba16Float);result=try target(960,.bgra8Unorm)
        var levels=[MTLTexture]()
        for size in [480,240,80,40]{levels.append(try target(size,.rgba16Float));levels.append(try target(size,.rgba16Float))}
        bloom=levels
    }
    func prepare(_ command:MTLCommandBuffer,clock:Float)throws{
        let time=clock.truncatingRemainder(dividingBy:8)
        guard lastTime != time else{return}
        lastTime=time
        var u=Uniforms(res:SIMD4(960,960,0,0),centerTilt:SIMD4(0.5152,0.4529,0.2157,time))
        func encoder(_ texture:MTLTexture,_ pipeline:MTLRenderPipelineState)throws->MTLRenderCommandEncoder{
            let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=texture
            pass.colorAttachments[0].loadAction = .dontCare;pass.colorAttachments[0].storeAction = .store
            guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
            e.setRenderPipelineState(pipeline);e.setCullMode(.none);return e
        }
        let e=try encoder(hdr,emissionPipeline);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        for i in 0..<3{e.setFragmentTexture(maps[i],index:i)}
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
        var source=hdr
        for i in 0..<4{
            let first=bloom[i*2],second=bloom[i*2+1],step=1/Float(first.width)
            let h=try encoder(first,blurPipeline);var dx=SIMD2<Float>(step,0);h.setFragmentBytes(&dx,length:8,index:1);h.setFragmentTexture(source,index:0)
            h.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);h.endEncoding()
            let v=try encoder(second,blurPipeline);var dy=SIMD2<Float>(0,step);v.setFragmentBytes(&dy,length:8,index:1);v.setFragmentTexture(first,index:0)
            v.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);v.endEncoding();source=second
        }
        let c=try encoder(result,compositePipeline);c.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);c.setFragmentTexture(hdr,index:0)
        for i in 0..<4{c.setFragmentTexture(bloom[i*2+1],index:i+1)}
        c.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);c.endEncoding()
    }
}
#endif
