#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Same scoped foreground terrain cut as source SetPortalCut897. Every
/// unrelated draw binds a zero packet, including sky, reflections and rocks.
struct NP1160PortalCut{
    var origin=SIMD4<Float>.zero,axis=SIMD4<Float>.zero
    init(){}
    init(rows:[Float],view:simd_float4x4){
        let size=NP1160PortalOptics.cut(rows)
        guard rows.count==24,size.x>0 else{return}
        origin=view*SIMD4(rows[0],rows[1],rows[2],1);origin.w=size.x
        axis=view*SIMD4(rows[12],rows[13],rows[14],0);axis.w=size.y
    }
    func bind(_ e:MTLRenderCommandEncoder){var a=self;e.setFragmentBytes(&a,length:MemoryLayout<Self>.stride,index:14)}
}
/// Real source shaft + indexed rim, sampling the actual linked native world.
final class NP1160PortalShaftMetal{
    enum Failure:Error{case metal,source}
    private struct U{
        var vp:simd_float4x4
        var originScale,rightFormation,upAge,normalKind,eyeClock,membraneStyle,portalSize:SIMD4<Float>
    }
    private struct Part{let kind:Float,count:Int;let buffer:MTLBuffer}
    private struct WarpU{var sizeLens,eyeClock,rightAmount,upInside,forwardBirth,planeRadiusExact:SIMD4<Float>}
    private let device:MTLDevice,format:MTLPixelFormat
    private let parts:[Part],rimP,rimN,rimUV,rimIndex:MTLBuffer
    private let rimTextures:[MTLTexture],rimCount:Int
    private let shaftPipeline,rimPipeline,maskPipeline,warpPipeline,copyPipeline,transitPipeline:MTLRenderPipelineState
    private let depth,maskDepth:MTLDepthStencilState
    private var mask:MTLTexture?
    private(set) var drewShaft=false
    init(device:MTLDevice,style:Int32,format:MTLPixelFormat)throws{
        self.device=device;self.format=format
        guard let asset=NP1160NativeAssets.Source(rawValue:87+style)else{throw Failure.source}
        parts=try NP1160NativeAssets.withBytes(asset){raw in
            let a=raw.bindMemory(to:Float.self);guard a.count>=13,a[0]==6 else{throw Failure.source}
            var result=[Part](),at=13
            for i in 0..<6{
                let n=Int(a[2+i*2]);guard n>=0,n%3==0,at+n*12<=a.count else{throw Failure.source}
                if n>0{
                    guard let b=device.makeBuffer(bytes:a.baseAddress!.advanced(by:at),length:n*12*4,options:[])else{throw Failure.metal}
                    result.append(Part(kind:a[1+i*2],count:n,buffer:b))
                }
                at+=n*12
            }
            guard at==a.count,result.contains(where:{$0.kind==4})else{throw Failure.source}
            return result
        }
        let loader=MTKTextureLoader(device:device)
        let rim=try NP1160NativeAssets.withBytes(.portalRim){r -> (MTLBuffer,MTLBuffer,MTLBuffer,MTLBuffer,Int,[MTLTexture]) in
            guard r.count>=12 else{throw Failure.source}
            func value(_ i:Int)->UInt32{UInt32(r[i])|UInt32(r[i+1])<<8|UInt32(r[i+2])<<16|UInt32(r[i+3])<<24}
            let nv=Int(value(4)),ni=Int(value(8));guard value(0)==0x31355250,nv==10080,ni==48864 else{throw Failure.source}
            var at=12
            func buffer(_ count:Int)throws->MTLBuffer{
                guard at+count<=r.count,let p=r.baseAddress,let b=device.makeBuffer(bytes:p.advanced(by:at),length:count,options:[])else{throw Failure.source}
                at+=count;return b
            }
            let p=try buffer(nv*12),n=try buffer(nv*12),uv=try buffer(nv*8),indices=try buffer(ni*2)
            var textures=[MTLTexture]()
            for _ in 0..<3{
                guard at+4<=r.count else{throw Failure.source}
                let length=Int(value(at));at+=4
                guard length>0,at+length<=r.count,let base=r.baseAddress else{throw Failure.source}
                let data=Data(bytesNoCopy:UnsafeMutableRawPointer(mutating:base.advanced(by:at)),count:length,deallocator:.none)
                let tex=try NP1160TextureLoader.load(device,data,[.SRGB:false,.origin:MTKTextureLoader.Origin.topLeft,.generateMipmaps:false,.textureUsage:MTLTextureUsage.shaderRead.rawValue],label:"portal shaft texture \(textures.count)")
                guard tex.width==2048,tex.height==2048 else{throw Failure.source}
                textures.append(tex);at+=length
            }
            guard at==r.count else{throw Failure.source}
            return(p,n,uv,indices,ni,textures)
        }
        rimP=rim.0;rimN=rim.1;rimUV=rim.2;rimIndex=rim.3;rimCount=rim.4;rimTextures=rim.5
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ fragment:String,_ color:MTLPixelFormat,_ useDepth:Bool,_ preserveAlpha:Bool=false)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:vertex);d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat=color
            if preserveAlpha{d.colorAttachments[0].writeMask=[.red,.green,.blue]}
            if useDepth{d.depthAttachmentPixelFormat = .depth32Float}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        shaftPipeline=try pipeline("np1160PortalShaftVertex","np1160PortalShaftFragment",format,true)
        rimPipeline=try pipeline("np1160PortalRimVertex","np1160PortalShaftFragment",format,true)
        maskPipeline=try pipeline("np1160PortalShaftVertex","np1160PortalMaskFragment",.r8Unorm,true)
        warpPipeline=try pipeline("np1160TrophyScreen","np1160PortalWarpFragment",format,false,true)
        copyPipeline=try pipeline("np1160TrophyScreen","np1160PortalSceneCopy",.bgra8Unorm,false)
        transitPipeline=try pipeline("np1160TrophyScreen","np1160PortalWarpFragment",.bgra8Unorm,false)
        func ds(_ write:Bool)throws->MTLDepthStencilState{
            let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled=write
            guard let s=device.makeDepthStencilState(descriptor:d)else{throw Failure.metal};return s
        }
        depth=try ds(true);maskDepth=try ds(false)
    }
    private func local(_ v:SIMD3<Float>,_ rows:[Float])->SIMD3<Float>{
        SIMD3(simd_dot(v,SIMD3(rows[4],rows[5],rows[6])),simd_dot(v,SIMD3(rows[8],rows[9],rows[10])),simd_dot(v,SIMD3(rows[12],rows[13],rows[14])))
    }
    private func uniforms(rows:[Float],matrices:NP1160FrameMatrices,width:Int,height:Int,approach:Bool)->U{
        let cam=simd_inverse(matrices.view).columns.3,eye=SIMD3(cam.x,cam.y,cam.z),origin=SIMD3(rows[0],rows[1],rows[2])
        let scale=rows[3]/0.0345,delta=local(eye-origin,rows)/scale,m=NP1160PortalOptics.membrane(rows,approach:approach)
        return U(vp:matrices.projection*matrices.view,originScale:SIMD4(rows[0],rows[1],rows[2],scale),
                 rightFormation:SIMD4(rows[4],rows[5],rows[6],rows[15]),upAge:SIMD4(rows[8],rows[9],rows[10],rows[11]),
                 normalKind:SIMD4(rows[12],rows[13],rows[14],0),eyeClock:SIMD4(delta.x,delta.y,delta.z,rows[18]),
                 membraneStyle:SIMD4(m.x,m.y,rows[17],1),portalSize:SIMD4(Float(width),Float(height),0,0))
    }
    func encode(_ e:MTLRenderCommandEncoder,rows:[Float],matrices:NP1160FrameMatrices,destination:MTLTexture?,width:Int,height:Int,approach:Bool=false){
        drewShaft=false
        guard rows.count==24,rows[15]>0,let destination else{return}
        var u=uniforms(rows:rows,matrices:matrices,width:width,height:height,approach:approach)
        e.setCullMode(.none);e.setDepthStencilState(depth)
        e.setFragmentTexture(destination,index:0)
        for i in 0..<3{e.setFragmentTexture(rimTextures[i],index:i+1)}
        func bind(){e.setVertexBytes(&u,length:MemoryLayout<U>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<U>.stride,index:1)}
        e.npSetRenderPipelineState(shaftPipeline)
        for p in parts{
            u.normalKind.w=p.kind;e.setVertexBuffer(p.buffer,offset:0,index:0);bind()
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:p.count)
        }
        u.normalKind.w=9;e.npSetRenderPipelineState(rimPipeline)
        e.setVertexBuffer(rimP,offset:0,index:0);e.setVertexBuffer(rimN,offset:0,index:2);e.setVertexBuffer(rimUV,offset:0,index:3);bind()
        e.drawIndexedPrimitives(type:.triangle,indexCount:rimCount,indexType:.uint16,indexBuffer:rimIndex,indexBufferOffset:0)
        drewShaft=true
    }
    /// Draw the already resolved source tunnel into the drawable. On the
    /// linked side the original refraction is full-screen, never depth masked.
    /// No aliasing of trophy output/scene and no second full-resolution copy.
    func presentTunnel(_ command:MTLCommandBuffer,source:MTLTexture,drawable:MTLTexture,rows:[Float],frozen:NP1160FrameMatrices?,aspect:Float)throws{
        guard source !== drawable,source.width==drawable.width,source.height==drawable.height else{throw Failure.source}
        let state=NP1160PortalOptics.warp(rows,approach:false,inside:true,shaftDrawn:false)
        let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=drawable;pass.colorAttachments[0].loadAction = .dontCare;pass.colorAttachments[0].storeAction = .store
        guard let e=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
        e.setCullMode(.none)
        if state.x>0,let frozen,rows.count==24{
            // Source ApplyPortalWarpCore897 calls IntroProjection AFTER crossing,
            // when portalApproachDrawing=false, keeping the last orbital view.
            let lens=MissionViewportFraming568.focals(aspect:aspect,sourceVerticalFocal:2)
            let view=frozen.view,normal=NP1160FrameMatrices(view:view,
                projection:NP1160FrameMatrices.projection(lens:SIMD2(lens.horizontal,lens.vertical),near:0.4,far:1600),pilot:frozen.pilot)
            let u=uniforms(rows:rows,matrices:normal,width:drawable.width,height:drawable.height,approach:false)
            let r=local(SIMD3(view.columns.0.x,view.columns.1.x,view.columns.2.x),rows),
                up=local(SIMD3(view.columns.0.y,view.columns.1.y,view.columns.2.y),rows),f=local(-SIMD3(view.columns.0.z,view.columns.1.z,view.columns.2.z),rows)
            var wu=WarpU(sizeLens:SIMD4(Float(drawable.width),Float(drawable.height),lens.horizontal,lens.vertical),
                eyeClock:SIMD4(u.eyeClock.x,u.eyeClock.y,u.eyeClock.z,rows[18]+rows[19]),
                rightAmount:SIMD4(r.x,r.y,r.z,state.x),upInside:SIMD4(up.x,up.y,up.z,1),
                forwardBirth:SIMD4(f.x,f.y,f.z,-1),planeRadiusExact:SIMD4(-rows[7]*0.0345,0.177*max(0.0001,rows[15]),0,0))
            e.npSetRenderPipelineState(transitPipeline)
            // Coverage is unused on this exact source branch; bind a valid
            // existing texture rather than allocate dummy offscreen storage.
            e.setFragmentTexture(source,index:1);e.setFragmentBytes(&wu,length:MemoryLayout<WarpU>.stride,index:0)
        }else{e.npSetRenderPipelineState(copyPipeline)}
        e.setFragmentTexture(source,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
    }
    /// After opaque/effect scene rendering, before existing solar post.
    /// Reuse now-unneeded live destination output as source colour resolve;
    /// depth mask tests real membrane against actual foreground scene depth.
    func warp(_ command:MTLCommandBuffer,rows:[Float],matrices:NP1160FrameMatrices,scene:MTLTexture,sceneDepth:MTLTexture,trophy:NP1160TrophyMetal,approach:Bool=false,inside:Bool=false)throws{
        let state=NP1160PortalOptics.warp(rows,approach:approach,inside:inside,shaftDrawn:drewShaft)
        guard state.x>0,rows.count==24 else{return}
        let w=scene.width,h=scene.height
        let scratch=try trophy.warpScratch(width:w,height:h)
        if mask?.width != w || mask?.height != h{
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r8Unorm,width:w,height:h,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget];mask=device.makeTexture(descriptor:d)
        }
        guard let mask else{throw Failure.metal}
        func pass(_ tex:MTLTexture,_ load:MTLLoadAction,depth:MTLTexture?=nil)throws->MTLRenderCommandEncoder{
            let d=MTLRenderPassDescriptor();d.colorAttachments[0].texture=tex;d.colorAttachments[0].loadAction=load;d.colorAttachments[0].storeAction = .store;d.colorAttachments[0].clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:0)
            if let depth{d.depthAttachment.texture=depth;d.depthAttachment.loadAction = .load;d.depthAttachment.storeAction = .store}
            guard let e=command.makeRenderCommandEncoder(descriptor:d)else{throw Failure.metal};e.setCullMode(.none);return e
        }
        let copy=try pass(scratch,.dontCare);copy.npSetRenderPipelineState(copyPipeline);copy.setFragmentTexture(scene,index:0);copy.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);copy.endEncoding()
        var u=uniforms(rows:rows,matrices:matrices,width:w,height:h,approach:approach)
        if state.w>0 && state.z<0{
            guard let disc=parts.first(where:{$0.kind==4})else{throw Failure.source}
            let m=try pass(mask,.clear,depth:sceneDepth);m.npSetRenderPipelineState(maskPipeline);m.setDepthStencilState(maskDepth)
            u.normalKind.w=4;m.setVertexBuffer(disc.buffer,offset:0,index:0);m.setVertexBytes(&u,length:MemoryLayout<U>.stride,index:1)
            m.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:disc.count);m.endEncoding()
        }
        let view=matrices.view,r=local(SIMD3(view.columns.0.x,view.columns.1.x,view.columns.2.x),rows),
            up=local(SIMD3(view.columns.0.y,view.columns.1.y,view.columns.2.y),rows),f=local(-SIMD3(view.columns.0.z,view.columns.1.z,view.columns.2.z),rows)
        let plane=inside ? -rows[7]*0.0345:u.membraneStyle.x,radius=inside ? 0.177:u.membraneStyle.y
        var wu=WarpU(sizeLens:SIMD4(Float(w),Float(h),matrices.projection.columns.0.x,matrices.projection.columns.1.y),
                     eyeClock:SIMD4(u.eyeClock.x,u.eyeClock.y,u.eyeClock.z,rows[18]+(inside ? rows[19]:0)),
                     rightAmount:SIMD4(r.x,r.y,r.z,state.x),upInside:SIMD4(up.x,up.y,up.z,state.y),
                     forwardBirth:SIMD4(f.x,f.y,f.z,state.z),planeRadiusExact:SIMD4(plane,radius*max(0.0001,rows[15]),state.w,0))
        let out=try pass(scene,.load);out.npSetRenderPipelineState(warpPipeline);out.setFragmentTexture(scratch,index:0);out.setFragmentTexture(mask,index:1)
        out.setFragmentBytes(&wu,length:MemoryLayout<WarpU>.stride,index:0);out.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);out.endEncoding()
    }
}
#endif
