#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// The native v892 tunnel and boss chamber, including original MIRROR BVH.
/// One GPU allocation per original attribute/index buffer for the active
/// mission; CPU geometry is released after prewarm. Linked preview uses the
/// actual same world render, not a pre-rendered tunnel or placeholder texture.
final class NP1160TrophyMetal{
    enum Failure:Error{case metal,source}
    private typealias Chunk=NP1160TrophyCulling.Chunk
    private struct Part{let count,vertices:Int;let point,hall,neon:Bool;let buffers:[MTLBuffer];let indices:MTLBuffer?;let chunks:[Chunk]}
    private struct U{
        var eye,right,up,forward,lensViewport,settings0,settings1,settings2,hallOrigin,hallAxis,hallRight,hallUp,mirrorInfo,portalCenter,portalNormal:SIMD4<Float>
        var fly0,fly1,fly2,color0,color1,color2,boreasPos,boreasRGB,hasNeon:SIMD4<Float>
    }
    private struct Contact{var sizeLens,amountStyle:SIMD4<Float>}
    private struct Orb{var eye,right,up,forward,lensRadius,lightPos,lightRGB:SIMD4<Float>}
    private let device:MTLDevice,source:NP1160NativeTrophy,style:Int32
    private let msaaTargets:NP1160MultisampleTargets
    private let parts:[Part],alloy:MTLTexture,core:MTLTexture,mirror:MTLTexture
    private let triPipe,pointPipe,trailPipe,trailTrianglePipe,orbPipe,contactPipe,fallbackPipe:MTLRenderPipelineState
    private let opaqueDepth,translucentDepth:MTLDepthStencilState
    private var scene,depth,output:MTLTexture?
    private var flightHistory=NP1160PortalFlightHistory()
    private var lastOrbit:NP1160FrameMatrices?
    private var approachStarted=false
    private(set) var destination:MTLTexture?
    private(set) var submitted=0
    init(device:MTLDevice,style:Int32)throws{
        self.device=device;self.style=style;msaaTargets=try NP1160MultisampleTargets(device:device)
        let src=try NP1160NativeTrophy(style:style)
        source=src
        var built=[Part]()
        for j in 0..<Int(src.info[1]){
            let at=8+j*6,info=src.info
            let count=Int(info[at]),verts=Int(info[at+1]),point=info[at+2] != 0,hall=info[at+3] != 0,neon=info[at+4] != 0,indexed=info[at+5] != 0
            guard count>0,verts>0,verts<=count else{throw Failure.source}
            var buffers=[MTLBuffer]()
            for a in 0..<(neon ? 5:4){
                let expected=verts*(a==3 ? 2:3)*4
                guard let b=try src.withData(part:Int32(j),attr:Int32(a),{r -> MTLBuffer in
                    guard r.count==expected,let ptr=r.baseAddress,let b=device.makeBuffer(bytes:ptr,length:r.count,options:[])else{throw Failure.source};return b
                })else{throw Failure.source};buffers.append(b)
            }
            if !neon{buffers.append(buffers[1])} // shader branch disabled, valid bound buffer
            let indices:MTLBuffer?
            if indexed{
                indices=try src.withData(part:Int32(j),attr:5){r in
                    guard r.count==count*4,let ptr=r.baseAddress,let b=device.makeBuffer(bytes:ptr,length:r.count,options:[])else{throw Failure.source};return b
                }
                guard indices != nil else{throw Failure.source}
            }else{indices=nil}
            let chunks=try src.withData(part:Int32(j),attr:6){r -> [Chunk] in
                let a=r.bindMemory(to:Float.self);guard a.count%8==0 else{throw Failure.source}
                return NP1160TrophyCulling.parse(a)
            } ?? []
            built.append(Part(count:count,vertices:verts,point:point,hall:hall,neon:neon,buffers:buffers,indices:indices,chunks:chunks))
        }
        parts=built
        let w=Int(src.info[3]),h=Int(src.info[4]),desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:max(1,w),height:max(1,h),mipmapped:false)
        desc.storageMode = .shared;desc.usage = .shaderRead
        guard let bv=device.makeTexture(descriptor:desc)else{throw Failure.metal}
        if w>0&&h>0{
            let ok=try src.withData(part:-1,attr:1){r in
                guard r.count==w*h*16,let p=r.baseAddress else{throw Failure.source}
                bv.replace(region:MTLRegionMake2D(0,0,w,h),mipmapLevel:0,withBytes:p,bytesPerRow:w*16);return true
            }
            guard ok==true else{throw Failure.source}
        }else{var zero=SIMD4<Float>.zero;withUnsafeBytes(of:&zero){r in bv.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,withBytes:r.baseAddress!,bytesPerRow:16)}}
        mirror=bv;src.releaseMeshes()
        let loader=MTKTextureLoader(device:device)
        func texture(_ asset:NP1160NativeAssets.Source)throws->MTLTexture{
            try NP1160NativeAssets.withData(asset){bytes in
                try NP1160TextureLoader.load(device,bytes,[.SRGB:false,.origin:MTKTextureLoader.Origin.topLeft,.generateMipmaps:false,.textureUsage:MTLTextureUsage.shaderRead.rawValue],label:"trophy/transition \(asset)")
            }
        }
        alloy=try texture(.trophyAlloy);core=try texture(.trophyCore)
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipe(_ vertex:String,_ fragment:String,_ useDepth:Bool,_ add:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:vertex);d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat = .bgra8Unorm
            if useDepth{d.depthAttachmentPixelFormat = .depth32Float}
            if add{let a=d.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .sourceAlpha;a.destinationRGBBlendFactor = .one}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        triPipe=try pipe("np1160TrophyVertex","np1160TrophyFragment",true,false)
        pointPipe=try pipe("np1160TrophyVertex","np1160TrophyPointFragment",true,false)
        trailPipe=try pipe("np1160TrophyVertex","np1160TrophyPointFragment",true,true)
        trailTrianglePipe=try pipe("np1160TrophyVertex","np1160TrophyFragment",true,true)
        orbPipe=try pipe("np1160TrophyOrbVertex","np1160TrophyOrbFragment",true,true)
        contactPipe=try pipe("np1160TrophyScreen","np1160TrophyContact",false,false)
        fallbackPipe=try pipe("np1160TrophyFallbackVertex","np1160TrophyFallbackFragment",true,true)
        func depth(_ write:Bool)throws->MTLDepthStencilState{
            let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled=write
            guard let s=device.makeDepthStencilState(descriptor:d)else{throw Failure.metal};return s
        }
        opaqueDepth=try depth(true);translucentDepth=try depth(false)
    }
    private func targets(width:Int,height:Int)throws{
        if scene?.width==width,scene?.height==height{return}
        func make(_ format:MTLPixelFormat)throws->MTLTexture{
            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:width,height:height,mipmapped:false)
            d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
            guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal};return t
        }
        scene=try make(.bgra8Unorm);depth=try make(.depth32Float);output=try make(.bgra8Unorm)
    }
    func warpScratch(width:Int,height:Int)throws->MTLTexture{
        try targets(width:width,height:height)
        guard let output else{throw Failure.metal};return output
    }
    private static func v(_ a:[Float],_ i:Int,_ w:Float=0)->SIMD4<Float>{SIMD4(a[i],a[i+1],a[i+2],w)}
    private static func xyz(_ a:SIMD4<Float>)->SIMD3<Float>{SIMD3(a.x,a.y,a.z)}
    /// Same conservative source chunk frustum and original primitive order.
    /// No new clipping threshold or geometry loss.
    private func ranges(_ part:Part,u:U,extra:Float,_ draw:(Int,Int)->Void){
        NP1160TrophyCulling.ranges(chunks:part.chunks,total:part.count,eye:Self.xyz(u.eye),
            forward:Self.xyz(u.forward),right:Self.xyz(u.right),up:Self.xyz(u.up),
            lens:SIMD2(u.lensViewport.x,u.lensViewport.y),viewport:SIMD2(u.lensViewport.z,u.lensViewport.w),extra:extra,draw)
    }
    private func renderRows(_ command:MTLCommandBuffer,rows:[Float],clock:Float,lens:SIMD2<Float>,width:Int,height:Int,linked:Bool,portalMask:Bool?=nil,backdrop:Float=0,antiAlias:Bool=false,callback:((MTLRenderCommandEncoder)throws->Void)?=nil)throws->MTLTexture{
        guard rows.count==38 else{throw Failure.source}
        try targets(width:width,height:height)
        guard let scene,let depth,let output else{throw Failure.metal}
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=scene;pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store;pass.colorAttachments[0].clearColor=MTLClearColor(red:0.012,green:0.02,blue:0.034,alpha:1)
        pass.depthAttachment.texture=depth;pass.depthAttachment.loadAction = .clear;pass.depthAttachment.clearDepth=1;pass.depthAttachment.storeAction = .store
        let msaa=try msaaTargets.configure(pass,requested:antiAlias)
        guard let enc=command.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal}
        try NP1160MSAA2.enter(enc,enabled:msaa,abort:msaaTargets.abort,device:device)
        enc.setCullMode(.none)
        let b=source.basis,p=source.entrance,mirrorEnabled=source.info[3]>0&&source.info[4]>0
        let outside=simd_dot(Self.xyz(Self.v(rows,0)-Self.v(p,0)),Self.xyz(Self.v(p,9)))<0
        var u=U(eye:Self.v(rows,0),right:Self.v(rows,3),up:Self.v(rows,6),forward:Self.v(rows,9),
            lensViewport:SIMD4(lens.x,lens.y,Float(width),Float(height)),settings0:SIMD4(clock,Float(style),0.85,0),
            settings1:SIMD4(clock,0,-1,0),settings2:SIMD4(backdrop,1,1,0.75),hallOrigin:Self.v(b,0),hallAxis:Self.v(b,3),hallRight:Self.v(b,6),hallUp:Self.v(b,9),
            mirrorInfo:SIMD4(Float(max(1,source.info[3])),Float(max(1,source.info[4])),Float(source.info[5]),Float(source.info[6])),
            portalCenter:Self.v(p,0,(portalMask ?? (linked&&outside)) ? 1:0),portalNormal:Self.v(p,9,mirrorEnabled ? 1:0),
            fly0:Self.v(rows,12,rows[15]),fly1:Self.v(rows,20,rows[23]),fly2:Self.v(rows,28,rows[31]),
            color0:Self.v(rows,16,rows[19]),color1:Self.v(rows,24,rows[27]),color2:Self.v(rows,32,rows[35]),
            boreasPos:.zero,boreasRGB:.zero,hasNeon:.zero)
        submitted=0
        enc.setFragmentTexture(alloy,index:0);enc.setFragmentTexture(core,index:1);enc.setFragmentTexture(mirror,index:2)
        func drawMeshes(trail:Bool,extra:Float){
            enc.setDepthStencilState(trail ? translucentDepth:opaqueDepth)
            for part in parts{
                enc.npSetRenderPipelineState(trail ? (part.point ? trailPipe:trailTrianglePipe):(part.point ? pointPipe:triPipe))
                u.settings1.w=part.hall ? 1:0;u.hasNeon.x=part.neon ? 1:0
                for (i,b) in part.buffers.enumerated(){enc.setVertexBuffer(b,offset:0,index:i)}
                enc.setVertexBytes(&u,length:MemoryLayout<U>.stride,index:5);enc.setFragmentBytes(&u,length:MemoryLayout<U>.stride,index:5)
                ranges(part,u:u,extra:extra){first,count in
                    if let indices=part.indices{enc.drawIndexedPrimitives(type:.triangle,indexCount:count,indexType:.uint32,indexBuffer:indices,indexBufferOffset:first*4)}
                    else{enc.drawPrimitives(type:part.point ? .point:.triangle,vertexStart:first,vertexCount:count)}
                    submitted+=count
                }
            }
        }
        drawMeshes(trail:false,extra:0)
        if style==4{
            // Original NP1160 default profile 3 => eight source history samples.
            for j in 1...8{let age=Float(j)*(0.64/8);if clock<age{break}
                u.settings1.z=0.21*exp(-age/1.31);u.settings1.x=clock-age;u.settings1.y=8.25;drawMeshes(trail:true,extra:32*age)
            }
        }
        do{try callback?(enc)}catch{NP1160MSAA2.exit();enc.endEncoding();throw error}
        enc.npSetRenderPipelineState(orbPipe);enc.setDepthStencilState(translucentDepth);enc.setCullMode(.none)
        for j in 0..<3{
            let k=12+8*j
            var o=Orb(eye:u.eye,right:u.right,up:u.up,forward:u.forward,lensRadius:SIMD4(lens.x,lens.y,rows[k+7],0),
                lightPos:Self.v(rows,k),lightRGB:Self.v(rows,k+4,1))
            enc.setVertexBytes(&o,length:MemoryLayout<Orb>.stride,index:0);enc.setFragmentBytes(&o,length:MemoryLayout<Orb>.stride,index:0)
            enc.drawPrimitives(type:.triangleStrip,vertexStart:0,vertexCount:4)
        }
        NP1160MSAA2.exit();enc.endEncoding();try NP1160MSAA2.check()
        let post=MTLRenderPassDescriptor();post.colorAttachments[0].texture=output;post.colorAttachments[0].loadAction = .dontCare;post.colorAttachments[0].storeAction = .store
        guard let e=command.makeRenderCommandEncoder(descriptor:post)else{throw Failure.metal}
        var contact=Contact(sizeLens:SIMD4(Float(width),Float(height),lens.x,lens.y),amountStyle:SIMD4(0.75,Float(style),0,0))
        e.npSetRenderPipelineState(contactPipe);e.setFragmentBytes(&contact,length:MemoryLayout<Contact>.stride,index:0)
        e.setFragmentTexture(scene,index:0);e.setFragmentTexture(depth,index:1);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3);e.endEncoding()
        return output
    }
    func sampleFlight(core:NP1160NativeSession,portal:[Float],normal:NP1160FrameMatrices)throws->NP1160PortalFlightFrame?{
        let input=flightHistory.inputs(current:portal,normalCamera:normal.cameraRows)
        guard let rows=try source.flight(core:core,portal:input.portal,previous:input.previous,camera:input.camera,aspect:MissionViewportFraming568.sourceAspect,planetScale:Float(try core.settings(.raw,id:141))*0.01,shipScale:Float(try core.settings(.raw,id:100))*0.01)else{return nil}
        approachStarted=true
        return try NP1160PortalFlightFrame(rows)
    }
    func commitOrbit(_ matrices:NP1160FrameMatrices,portal:[Float],approach:Bool=false){
        lastOrbit=matrices;flightHistory.commitOrbital(camera:matrices.cameraRows,portal:portal)
        if !approach{approachStarted=false}
    }
    func crossPortal(){flightHistory.cross()}
    var frozenOrbit:NP1160FrameMatrices?{lastOrbit}
    func transitRows(current:[Float])->[Float]{flightHistory.transitRows(current:current)}
    func renderFlight(_ command:MTLCommandBuffer,flight:NP1160PortalFlightFrame,aspect:Float,width:Int,height:Int,antiAlias:Bool=false)throws->MTLTexture{
        guard flight.side==2 else{throw Failure.source}
        destination=nil
        return try renderRows(command,rows:flight.linkedRoute,clock:0,
          lens:NP1160FrameMatrices.adaptedLens(flight.orbitCamera.lens,aspect:aspect),width:width,height:height,linked:true,antiAlias:antiAlias)
    }
    func prepareLinked(_ command:MTLCommandBuffer,portal:[Float],matrices:NP1160FrameMatrices,width:Int,height:Int,side:Int=0)throws{
        destination=nil
        guard portal.count==24,portal[15]>0 else{return}
        let view=matrices.view
        let cam=simd_inverse(view).columns.3,eye=SIMD3(cam.x,cam.y,cam.z),normal=SIMD3(portal[12],portal[13],portal[14])
        let r=SIMD3(view.columns.0.x,view.columns.1.x,view.columns.2.x)
        let up=SIMD3(view.columns.0.y,view.columns.1.y,view.columns.2.y)
        let f = -SIMD3(view.columns.0.z,view.columns.1.z,view.columns.2.z)
        let lens=SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y)
        let origin=SIMD3(portal[0],portal[1],portal[2]),d=origin-normal*(portal[3]*portal[7]*0.5)-eye
        let radius=portal[3]*(portal[7]+0.361/0.0345),z=simd_dot(d,f)
        // Actual source conservative visibility, no recursion.
        guard side==1 || (z+radius>0 && abs(simd_dot(d,r)*lens.x)<=z+radius*(1+abs(lens.x)) && abs(simd_dot(d,up)*lens.y)<=z+radius*(1+abs(lens.y))) else{return}
        let camera=[eye.x,eye.y,eye.z,r.x,r.y,r.z,up.x,up.y,up.z,f.x,f.y,f.z]
        let rows=try source.linked(portal,camera)
        destination=try renderRows(command,rows:rows,clock:0,lens:lens,width:width,height:height,linked:true)
    }
    func sampleSequence(core:NP1160NativeSession)throws->NP1160TrophySequenceFrame?{
        guard let rows=try source.sequence(core:core,approachStarted:approachStarted)else{return nil}
        return try NP1160TrophySequenceFrame(rows)
    }
    func sampleBoss(core:NP1160NativeSession)throws->NP1160TrophyBossFrame?{
        guard let rows=try source.boss(core:core)else{return nil}
        return try NP1160TrophyBossFrame(rows,style:style)
    }
    func renderSequence(_ command:MTLCommandBuffer,sequence:NP1160TrophySequenceFrame,frame:NPRenderFrame,pilot:SourceHomeVanguard431,
                        shadow:NP1160HomeTerrainMetal.Shadow,arena:CarbonisFXStreamingBuffers568,aspect:Float,width:Int,height:Int,antiAlias:Bool=false,
                        hallCallback:((MTLRenderCommandEncoder,NP1160FrameMatrices)throws->Void)?=nil)throws->MTLTexture{
        destination=nil
        let fit=MissionViewportFraming568.focals(aspect:aspect,sourceVerticalFocal:1/Float(tan(79*Double.pi/360)))
        let lens=SIMD2(fit.horizontal,fit.vertical),v=sequence.viewColumns,h=sequence.hullColumns
        let view=simd_float4x4(columns:(v[0],v[1],v[2],v[3])),model=simd_float4x4(columns:(h[0],h[1],h[2],h[3]))
        let matrices=NP1160FrameMatrices(view:view,projection:NP1160FrameMatrices.projection(lens:lens,near:0.09,far:750),pilot:model)
        return try renderRows(command,rows:sequence.route,clock:sequence.worldTime,lens:lens,width:width,height:height,linked:false,portalMask:sequence.mask,backdrop:sequence.backdrop,antiAlias:antiAlias){e in
            if sequence.legacy{
                guard let buffer=arena.upload(sequence.fallback,as:.trophyFallback)else{throw Failure.metal}
                var vp=matrices.projection*matrices.view
                e.npSetRenderPipelineState(self.fallbackPipe);e.setDepthStencilState(self.translucentDepth);e.setCullMode(.none)
                e.setVertexBuffer(buffer,offset:0,index:0);e.setVertexBytes(&vp,length:64,index:1)
                if sequence.points>0{e.drawPrimitives(type:.point,vertexStart:0,vertexCount:sequence.points)}
                e.drawPrimitives(type:.triangle,vertexStart:sequence.points,vertexCount:sequence.triangles)
            }
            if sequence.showBoss{try hallCallback?(e,matrices)}
            else if sequence.showHull{pilot.encodePortalCraft(e,frame:frame,matrices:matrices,shadow:shadow,tunnel:true)}
        }
    }

}
#endif
