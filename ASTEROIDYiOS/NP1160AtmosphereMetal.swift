#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core
/// Source v737 physical limb, actual 16-bit terrain height and solar
/// occlusion. BOREAS, AETHER and AMIGA are deliberately airless.
final class NP1160AtmosphereMetal{
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{var vp:simd_float4x4;var eyeTime,sun,shape,tint,key,bounds:SIMD4<Float>}
    private let relief:MTLTexture,proxy:MTLBuffer
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    private let shape,tint,bounds:SIMD4<Float>
    init(device:MTLDevice,mission:Int32,format:MTLPixelFormat?=nil)throws{
        let source:NP1160NativeAssets.Source,height,strength:Float,colour:SIMD3<Float>
        switch mission{
        case 1...4:source = .atmosphereHome;height=0.023;strength=4.2;colour=SIMD3(0.83,0.68,0.54)
        case 9...12:source = .atmosphereMirror;height=0.014;strength=3.4;colour=SIMD3(0.61,0.59,0.76)
        case 13:source = .atmosphereEclipse;height=0.018;strength=3.8;colour=SIMD3(0.40,0.69,0.81)
        case 14:source = .atmosphereEclipse;height=0.017;strength=3.8;colour=SIMD3(0.49,0.67,0.93)
        case 15:source = .atmosphereEclipse;height=0.011;strength=3.0;colour=SIMD3(0.85,0.50,0.37)
        case 16:source = .atmosphereEclipse;height=0.024;strength=4.8;colour=SIMD3(0.28,0.68,0.94)
        case 17...20:source = .atmosphereMorph;height=0.017;strength=3.0;colour=SIMD3(0.68,0.72,0.80)
        default:throw Failure.malformed
        }
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:256,height:128,mipmapped:false)
        d.storageMode = .shared;d.usage = .shaderRead
        guard let tex=device.makeTexture(descriptor:d)else{throw Failure.metal};relief=tex
        let stats=try NP1160NativeAssets.withBytes(source){raw->SIMD3<Float> in
            guard raw.count==12+256*128*4 else{throw Failure.malformed}
            let stats=SIMD3(raw.loadUnaligned(fromByteOffset:0,as:Float.self),raw.loadUnaligned(fromByteOffset:4,as:Float.self),raw.loadUnaligned(fromByteOffset:8,as:Float.self))
            guard stats.x.isFinite,stats.y.isFinite,stats.z.isFinite,stats.x>=0,stats.y>0,stats.z>=0 else{throw Failure.malformed}
            tex.replace(region:MTLRegionMake2D(0,0,256,128),mipmapLevel:0,withBytes:raw.baseAddress!.advanced(by:12),bytesPerRow:256*4)
            return stats
        }
        shape=SIMD4(height*3.9,height*1.67,strength,stats.x)
        let bound=stats.y+max(height*3.9,0.002);bounds=SIMD4(bound*bound,1,stats.z,1)
        tint=SIMD4(colour.x,colour.y,colour.z,0)
        proxy=try NP1160NativeAssets.withBytes(.atmosphereProxy){raw in
            guard raw.count==64*128*6*12,let b=device.makeBuffer(bytes:raw.baseAddress!,length:raw.count,options:[])else{throw Failure.malformed};return b
        }
        let l=try device.makeDefaultLibrary(bundle:.main)
        let desc=MTLRenderPipelineDescriptor();desc.vertexFunction=l.makeFunction(name:"np1160AtmoVertex");desc.fragmentFunction=l.makeFunction(name:"np1160AtmoFragment")
        desc.colorAttachments[0].pixelFormat = format ?? NP1160SceneFormat.main(mission);desc.depthAttachmentPixelFormat = .depth32Float
        desc.colorAttachments[0].isBlendingEnabled=true;desc.colorAttachments[0].sourceRGBBlendFactor = .one;desc.colorAttachments[0].destinationRGBBlendFactor = .one
        desc.colorAttachments[0].sourceAlphaBlendFactor = .one;desc.colorAttachments[0].destinationAlphaBlendFactor = .one
        pipeline=try device.npMakeRenderPipelineState(descriptor:desc)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=false
        guard let depth=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};self.depth=depth
    }
    func encode(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,filmModel:simd_float4x4?=nil){
        let s=frame.shell_radius-15,eye=simd_inverse(matrices.view).columns.3
        let model=filmModel ?? simd_float4x4(diagonal:SIMD4(s,s,s,1))
        let local4=simd_inverse(model)*eye
        let local=filmModel == nil ? SIMD3(eye.x,eye.y,eye.z)/s:SIMD3(local4.x,local4.y,local4.z)
        guard simd_length(local)>=1.10 else{return}
        // NP957 disabled ECLIPSE root spin; original root bind rotation identity.
        let localSun=filmModel != nil ? simd_inverse(model)*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0):SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0)
        let sun=filmModel == nil ? SIMD3(frame.sun_x,frame.sun_y,frame.sun_z):simd_normalize(SIMD3(localSun.x,localSun.y,localSun.z))
        var u=Uniforms(vp:matrices.projection*matrices.view*model,eyeTime:SIMD4(local.x,local.y,local.z,frame.clock),sun:SIMD4(sun.x,sun.y,sun.z,0),
            shape:shape,tint:tint,key:SIMD4(1,0.93,0.83,1),bounds:bounds)
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBuffer(proxy,offset:0,index:0);e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentTexture(relief,index:0)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:64*128*6)
    }
}
#endif
