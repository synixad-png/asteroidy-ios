#if NP1160_NATIVE_CORE
import Foundation
import MetalKit
import ImageIO
import CoreGraphics

/// One native image path. Keep the original encoded texture and exact direct
/// Metal path when supported; fall back to ImageIO, then a lossless RGBA upload
/// for image formats that MetalKit's encoded-data decoder rejects.
enum NP1160TextureLoader{
    struct Failure:Error,CustomStringConvertible{
        let description:String
    }
    static func load(_ device:MTLDevice,_ data:Data,_ options:[MTKTextureLoader.Option:Any],label:String)throws->MTLTexture{
        try autoreleasepool{
            let loader=MTKTextureLoader(device:device)
            do{return try loader.newTexture(data:data,options:options)}catch{
                let original=String(describing:error)
                let signature=data.prefix(12).map{String(format:"%02x",$0)}.joined()
                guard let source=CGImageSourceCreateWithData(data as CFData,nil),
                      let image=CGImageSourceCreateImageAtIndex(source,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary)else{
                    throw Failure(description:"Texture \(label), \(data.count) B, signature \(signature): ImageIO decoding failed; \(original)")
                }
                do{return try loader.newTexture(cgImage:image,options:options)}catch{
                    let width=image.width,height=image.height
                    guard width>0,height>0,width<=16384,height<=16384,width<=Int.max/4/height else{throw Failure(description:"Texture \(label): invalid dimensions \(width)x\(height)")}
                    let rowBytes=width*4
                    var rgba=[UInt8](repeating:0,count:rowBytes*height)
                    let space=CGColorSpaceCreateDeviceRGB()
                    let alpha=image.alphaInfo
                    let opaque=alpha == .none || alpha == .noneSkipFirst || alpha == .noneSkipLast
                    let info=CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
                    let decoded=rgba.withUnsafeMutableBytes{raw -> Bool in
                        guard let ctx=CGContext(data:raw.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:rowBytes,space:space,bitmapInfo:info)else{return false}
                        ctx.interpolationQuality = .none;ctx.setBlendMode(.copy)
                        ctx.draw(image,in:CGRect(x:0,y:0,width:CGFloat(width),height:CGFloat(height)));return true
                    }
                    guard decoded else{throw Failure(description:"Texture \(label): RGBA decode failed (\(width)x\(height))")}
                    if !opaque{for i in stride(from:0,to:rgba.count,by:4){let a=Int(rgba[i+3]);if a>0 && a<255{for c in 0..<3{rgba[i+c]=UInt8(min(255,(Int(rgba[i+c])*255+a/2)/a))}}}}
                    let mip=(options[.generateMipmaps] as? Bool) ?? false
                    let srgb=(options[.SRGB] as? Bool) ?? false
                    let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:srgb ? .rgba8Unorm_srgb:.rgba8Unorm,width:width,height:height,mipmapped:mip)
                    desc.storageMode = .shared;desc.usage = .shaderRead
                    guard let texture=device.makeTexture(descriptor:desc)else{throw Failure(description:"Texture \(label): allocation failed (\(width)x\(height))")}
                    rgba.withUnsafeBytes{raw in texture.replace(region:MTLRegionMake2D(0,0,width,height),mipmapLevel:0,withBytes:raw.baseAddress!,bytesPerRow:rowBytes)}
                    if mip{guard let queue=device.makeCommandQueue(),let command=queue.makeCommandBuffer(),let blit=command.makeBlitCommandEncoder()else{throw Failure(description:"Texture \(label): mipmap queue failed")};blit.generateMipmaps(for:texture);blit.endEncoding();command.commit();command.waitUntilCompleted();guard command.status == .completed else{throw Failure(description:"Texture \(label): mipmap failed \(String(describing:command.error))")}}
                    return texture
                }
            }
        }
    }
}
#endif
