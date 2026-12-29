#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import MetalKit
import simd
import NP1160Core

/// Original four B82 campaign bosses. Their source mesh bank and exact
/// animated transforms are borrowed from the native Game presentation.
/// No duplicate simulation, animation timeline, or generated proxy geometry.
final class NP1160BossGalleryMetal {
    enum Failure:Error{case malformed,metal}
    private struct Uniforms{
        var view,projection,shadowProjection:simd_float4x4
        var sun,centerRadius,settings:SIMD4<Float>
    }
    private struct Draw{
        let row,start,count,flags:Int
        let bound:SIMD4<Float>
    }
    private struct Caster{
        var sphere:SIMD4<Float>
        var part:SIMD4<UInt32>
    }
    private let mesh:MTLBuffer
    private let texture:MTLTexture
    private let color,reflected,trophy:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    private let vertices:Int
    private var frameBuffer:MTLBuffer?
    private var draws:[Draw]=[]
    private var casters:[Caster]=[],eyeCasters:[Caster]=[]
    init(device:MTLDevice,core:NP1160NativeSession,level:Int32)throws{
        let digests:[Int32:String]=[
            4:"5f49760772f54dae9c7df78c58d10dec047fae19f9cd0ed6143b573e7a97be50",
            8:"a4215cf0f50047d8aedcb21d270645be42b5ed9ebb792b503d01db69d42b6ce6",
            12:"47952c0dc32c7f118109c12fddf26a5e2ef23268b989a95ed87de05ea9e48e03",
            16:"f22e589573c1165798ed5fe431375579987d87226b8f0f66e53ab7cb231b1c6d"]
        guard let digest=digests[level],
            let b=try core.withBossAsset(0,{raw->MTLBuffer in
                guard raw.count>0,raw.count%48==0,SHA256.hash(data:Data(raw)).map({String(format:"%02x",$0)}).joined()==digest,
                    let v=device.makeBuffer(bytes:raw.baseAddress!,length:raw.count,options:[]) else{throw Failure.malformed}
                return v
            }) else{throw Failure.malformed}
        mesh=b;vertices=b.length/48
        if let t=try core.withBossAsset(1,{raw->MTLTexture in
            try MTKTextureLoader(device:device).newTexture(data:Data(raw),
                options:[.SRGB:false,.generateMipmaps:true,.origin:MTKTextureLoader.Origin.topLeft])
        }){texture=t}
        else{
            guard level==16 else{throw Failure.malformed}
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:1,height:1,mipmapped:false)
            d.storageMode = .shared;d.usage = .shaderRead
            guard let t=device.makeTexture(descriptor:d) else{throw Failure.metal}
            var white:UInt32=0xffffffff
            t.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,withBytes:&white,bytesPerRow:4)
            texture=t
        }
        let lib=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ reflection:Bool,_ hall:Bool=false)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=lib.makeFunction(name:"np1160BossGalleryVertex")
            d.fragmentFunction=lib.makeFunction(name:"np1160BossGalleryFragment")
            guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
            d.colorAttachments[0].pixelFormat = reflection || hall ? .bgra8Unorm:NP1160SceneFormat.main(level)
            d.depthAttachmentPixelFormat = reflection ? .depth32Float_stencil8:.depth32Float
            if reflection{d.stencilAttachmentPixelFormat = .depth32Float_stencil8}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        color=try pipeline(false);reflected=try pipeline(true);trophy=level<=4 ? try pipeline(false,true):color
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=state
    }
    func prepare(core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568)throws{
        try core.withBossFrame{try prepare(values:$0,arena:arena)}
    }
    func prepare(values:UnsafeBufferPointer<Float>,arena:CarbonisFXStreamingBuffers568)throws{
        draws.removeAll(keepingCapacity:true);casters.removeAll(keepingCapacity:true);frameBuffer=nil
        if values.isEmpty{return}
        let partCount=(values.count-16)/44
        guard partCount==Int(values[3]),values.allSatisfy({$0.isFinite}) else{throw Failure.malformed}
        for p in 0..<partCount{
            let a=16+p*44,start=Int(values[a+16]),count=Int(values[a+17]),flags=Int(values[a+18])
            if flags&1==0{continue}
            guard start>=0,count>0,count%3==0,start+count<=vertices else{throw Failure.malformed}
            draws.append(Draw(row:p,start:start,count:count,flags:flags,
                              bound:SIMD4(values[a+40],values[a+41],values[a+42],values[a+43])))
            if flags&32 != 0{
                casters.append(Caster(sphere:SIMD4(values[a+36],values[a+37],values[a+38],values[a+39]),
                                      part:SIMD4(UInt32(p),0,0,0)))
            }
        }
        guard casters.count<=12,let gpu=arena.upload(values,as:.bossParts) else{throw Failure.malformed}
        frameBuffer=gpu
    }
    func encode(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                shadow:NP1160HomeTerrainMetal.Shadow,pane:NP1160MirrorPlanarMetal.ViewPlan?=nil,
                reflectedDepth:MTLDepthStencilState?=nil,lights:NP1160TrophyBossLights=NP1160TrophyBossLights()){
        guard let frameBuffer,!draws.isEmpty else{return}
        eyeCasters.removeAll(keepingCapacity:true)
        for c in casters{
            let p=matrices.view*SIMD4(c.sphere.x,c.sphere.y,c.sphere.z,1)
            eyeCasters.append(Caster(sphere:SIMD4(p.x,p.y,p.z,c.sphere.w),part:c.part))
        }
        let count=eyeCasters.count
        if eyeCasters.isEmpty{eyeCasters.append(Caster(sphere:.zero,part:.zero))}
        let center=matrices.view*SIMD4<Float>(0,0,0,1)
        var u=Uniforms(view:matrices.view,projection:matrices.projection,shadowProjection:shadow.viewProjection,
                       sun:matrices.view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0),
                       centerRadius:SIMD4(center.x,center.y,center.z,frame.shell_radius-15),
                       settings:SIMD4(Float(count),frame.level>=9 && frame.level<=12 ? 0.48:0.36,0,0))
        var lighting=lights
        if lighting.enabled.x>0{u.sun=SIMD4(-0.38,0.62,1,0);u.settings.y=0}
        e.npSetRenderPipelineState(lighting.enabled.x>0 ? trophy:(reflectedDepth==nil ? color:reflected))
        e.setFragmentBytes(&lighting,length:MemoryLayout<NP1160TrophyBossLights>.stride,index:6)
        e.setDepthStencilState(reflectedDepth ?? depth)
        e.setFrontFacing(reflectedDepth==nil ? .counterClockwise:.clockwise)
        e.setCullMode(.none)
        e.setVertexBuffer(mesh,offset:0,index:0)
        e.setVertexBuffer(frameBuffer,offset:0,index:2);e.setFragmentBuffer(frameBuffer,offset:0,index:2)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        eyeCasters.withUnsafeBytes{r in e.setFragmentBytes(r.baseAddress!,length:r.count,index:4)}
        e.setFragmentTexture(texture,index:0);e.setFragmentTexture(shadow.map,index:5)
        for d in draws{
            // Exact source excludes rigid fortress pieces only with a real
            // conservative bound. Deformed appendages are always fail-open.
            if let pane,d.bound.w>0 && !pane.visible(SIMD3(d.bound.x,d.bound.y,d.bound.z),radius:d.bound.w){continue}
            var row=UInt32(d.row)
            e.setVertexBytes(&row,length:4,index:3);e.setFragmentBytes(&row,length:4,index:3)
            e.drawPrimitives(type:.triangle,vertexStart:d.start,vertexCount:d.count)
        }
    }
}
#endif
