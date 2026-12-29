#if NP1160_NATIVE_CORE
import MetalKit
/// Original GDI/GPU atlas cells for the live percentage. No pre-rendered
/// percentage video and no fake progress; source workers provide units.
final class NP1160StartupDigitsMetal{
    enum Failure:Error{case source,metal}
    private let atlas:MTLTexture,pipe:MTLRenderPipelineState
    private let W,H,cell:Float,raster:Float,advances:[Float]
    init(device:MTLDevice,library:MTLLibrary)throws{
        let raw=try NP1160NativeAssets.withBytes(.startupDigits){r -> (Int,Int,Int,Float,[Float],MTLTexture) in
            guard r.count>=68 else{throw Failure.source}
            func i(_ off:Int)->Int{Int(r.loadUnaligned(fromByteOffset:off,as:Int32.self))}
            let w=i(0),h=i(4),c=i(8),raster=r.loadUnaligned(fromByteOffset:12,as:Float.self),n=i(16)
            guard w==c*12,h>0,c>0,n==12,raster>0,r.count==20+n*4+w*h else{throw Failure.source}
            let a=(0..<n).map{r.loadUnaligned(fromByteOffset:20+4*$0,as:Float.self)}
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r8Unorm,width:w,height:h,mipmapped:false);d.storageMode = .shared;d.usage = .shaderRead
            guard let t=device.makeTexture(descriptor:d),let p=r.baseAddress else{throw Failure.metal}
            t.replace(region:MTLRegionMake2D(0,0,w,h),mipmapLevel:0,withBytes:p+20+n*4,bytesPerRow:w)
            return (w,h,c,raster,a,t)
        }
        W=Float(raw.0);H=Float(raw.1);cell=Float(raw.2);raster=raw.3;advances=raw.4;atlas=raw.5
        let d=MTLRenderPipelineDescriptor();d.vertexFunction=library.makeFunction(name:"np1160StartupDigitVertex");d.fragmentFunction=library.makeFunction(name:"np1160StartupDigitFragment")
        let a=d.colorAttachments[0]!;a.pixelFormat = .bgra8Unorm;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .one;a.destinationRGBBlendFactor = .oneMinusSourceAlpha
        pipe=try device.makeRenderPipelineState(descriptor:d)
    }
    func encode(_ e:MTLRenderCommandEncoder,text:String,left:Float,width:Float,outputWidth:Int,outputHeight:Int){
        let vertices=NP1160StartupDigitsPlan.vertices(text:text,left:left,width:width,outputWidth:outputWidth,outputHeight:outputHeight,W:W,H:H,cell:cell,raster:raster,advances:advances)
        guard !vertices.isEmpty else{return}
        e.setRenderPipelineState(pipe);e.setFragmentTexture(atlas,index:0)
        vertices.withUnsafeBytes{r in e.setVertexBytes(r.baseAddress!,length:r.count,index:0)};e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:vertices.count)
    }
}
#endif
