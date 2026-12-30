#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import MetalKit
import simd
import NP1160Core

/// Same actual 100 chrome panes as PC H55. Original screen-aligned
/// stencil atlas, oblique reflected camera, tile-local depth reset
/// after pane IDs, zero synthetic reflections.
final class NP1160MirrorPlanarMetal {
    enum Failure:Error {case malformed,metal}
    struct ViewPlan {
        let id:Int
        let scissor:MTLScissorRect
        let matrices:NP1160FrameMatrices
        let normal:SIMD3<Float>,distance:Float,slopes:SIMD4<Float>
        var ranges:[NP1160ActorBatchPlan.Key:Range<Int>]=[:]
        var orbitRanges:[NP1160ActorBatchPlan.Key:Range<Int>]=[:]
        func visible(_ center:SIMD3<Float>,radius:Float)->Bool{
            let r=radius+2
            if simd_dot(normal,center)-distance < -r{return false}
            let e=matrices.view*SIMD4(center.x,center.y,center.z,1)
            return NP1160MirrorMath.visibleSphere(eyeCenter:SIMD3(e.x,e.y,e.z),radius:radius,slopes:slopes)
        }
    }
    private struct Panel{
        let normal:SIMD3<Float>,distance:Float,vertices:[SIMD3<Float>]
        let buffer:MTLBuffer
    }
    private let panels:[Panel]
    private let maskPipeline:MTLRenderPipelineState
    private let maskDepth:MTLDepthStencilState
    private let tileDepth:NP1160MirrorTileDepth
    let reflectedDepth:MTLDepthStencilState
    let reflectedFXDepth:MTLDepthStencilState
    private let device:MTLDevice
    private var color:MTLTexture?,depthStencil:MTLTexture?
    private(set) var plans:[ViewPlan]=[]
    private(set) var pickupCandidates=0
    private(set) var pickupSubmitted=0

    init(device:MTLDevice)throws{
        self.device=device
        panels=try NP1160NativeAssets.withData(.mirrorPanels){data in
            guard SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined()=="cae4d1ac3768ebce1883d85863926dcd1e681d19b1350ac4ce61b6118422b385" else{throw Failure.malformed}
            return try data.withUnsafeBytes{ (raw:UnsafeRawBufferPointer) in
                try NP1160PackedGeometry.mirrorPanels(raw).map{p in
                    var vertices=[SIMD3<Float>]();vertices.reserveCapacity(p.vertices)
                    for i in 0..<p.vertices {
                        let j=p.triangleRange.lowerBound+i*12
                        func f(_ k:Int)->Float{Float(bitPattern:UInt32(littleEndian:raw.loadUnaligned(fromByteOffset:j+k*4,as:UInt32.self)))}
                        vertices.append(SIMD3(f(0),f(1),f(2)))
                    }
                    guard let b=raw.baseAddress.flatMap({device.makeBuffer(bytes:$0.advanced(by:p.triangleRange.lowerBound),length:p.triangleRange.count,options:[])}) else{throw Failure.metal}
                    return Panel(normal:p.normal,distance:p.distance,vertices:vertices,buffer:b)
                }
            }
        }
        let library=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=library.makeFunction(name:"np1160MirrorMaskVertex")
        d.fragmentFunction=library.makeFunction(name:"np1160MirrorMaskFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.colorAttachments[0].writeMask=[]
        d.depthAttachmentPixelFormat = .depth32Float_stencil8;d.stencilAttachmentPixelFormat = .depth32Float_stencil8
        maskPipeline=try device.makeRenderPipelineState(descriptor:d)
        func depth(_ mark:Bool,write:Bool=true)throws->MTLDepthStencilState{
            let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=write
            let stencil=MTLStencilDescriptor();stencil.stencilCompareFunction=mark ? .always:.equal
            stencil.stencilFailureOperation = .keep;stencil.depthFailureOperation = .keep
            stencil.depthStencilPassOperation = mark ? .replace:.keep
            stencil.readMask=255;stencil.writeMask=mark ? 255:0
            ds.frontFaceStencil=stencil;ds.backFaceStencil=stencil
            guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};return state
        }
        maskDepth=try depth(true);reflectedDepth=try depth(false);reflectedFXDepth=try depth(false,write:false)
        tileDepth=try NP1160MirrorTileDepth(device:device,library:library)
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["NP1160_TEST_MIRROR_TILE"]=="1"{
            try NP1160MirrorTileContract.verify(device:device,library:library,maskPipeline:maskPipeline,
                maskDepth:maskDepth,reflectedDepth:reflectedDepth,tileDepth:tileDepth)
        }
        #endif
    }
    private static func flat(_ m:simd_float4x4)->[Float]{
        [m.columns.0.x,m.columns.0.y,m.columns.0.z,m.columns.0.w,
         m.columns.1.x,m.columns.1.y,m.columns.1.z,m.columns.1.w,
         m.columns.2.x,m.columns.2.y,m.columns.2.z,m.columns.2.w,
         m.columns.3.x,m.columns.3.y,m.columns.3.z,m.columns.3.w]
    }
    private static func matrix(_ m:[Float])->simd_float4x4{
        simd_float4x4(columns:(SIMD4(m[0],m[1],m[2],m[3]),SIMD4(m[4],m[5],m[6],m[7]),
                              SIMD4(m[8],m[9],m[10],m[11]),SIMD4(m[12],m[13],m[14],m[15])))
    }
    func prepare(frame:NPRenderFrame,matrices:NP1160FrameMatrices,width:Int,height:Int,
                 actors:UnsafeBufferPointer<NPRenderActor>,batch:NP1160ActorBatchPlan,enemyScale:Float=0.77,
                 pickupRadii:[Int:Float]=[:],orbitKeys:[NP1160ActorBatchPlan.Key],orbitRanges:[NP1160ActorBatchPlan.Key:Range<Int>],
                 instances:inout [simd_float4x4])throws{
        plans.removeAll(keepingCapacity:true);pickupCandidates=0;pickupSubmitted=0
        guard width>0,height>0 else{return}
        let eye4=simd_inverse(matrices.view).columns.3,eye=SIMD3(eye4.x,eye4.y,eye4.z)
        let radius=frame.shell_radius-15,flat=Self.flat(matrices.view)
        let focal=SIMD2(matrices.projection.columns.0.x,matrices.projection.columns.1.y)
        let vp=matrices.projection*matrices.view
        let wf=Float(width),hf=Float(height)
        for (i,p) in panels.enumerated(){
            let distance=p.distance*radius
            guard simd_dot(p.normal,eye)>distance else{continue}
            var minX=wf,minY=hf,maxX:Float=0,maxY:Float=0,allForward=true
            for v in p.vertices{
                let c=vp*SIMD4(v.x*radius,v.y*radius,v.z*radius,1)
                if c.w<=0.4{allForward=false;break}
                let x=(c.x/c.w*0.5+0.5)*wf,y=(0.5-c.y/c.w*0.5)*hf
                minX=min(minX,x);maxX=max(maxX,x);minY=min(minY,y);maxY=max(maxY,y)
            }
            guard allForward else{continue}
            let l=max(0,Int(floor(minX))),r=min(width,Int(ceil(maxX)))
            let top=max(0,Int(floor(minY))),bottom=min(height,Int(ceil(maxY)))
            guard r>l,bottom>top else{continue}
            let refl=NP1160MirrorMath.reflected(view:flat,eye:eye,normal:p.normal,distance:distance)
            let proj=try NP1160MirrorMath.projection(view:refl.view,eye:refl.eye,normal:p.normal,distance:distance,focal:focal)
            let rm=NP1160FrameMatrices(view:Self.matrix(refl.view),projection:Self.matrix(proj),pilot:matrices.pilot)
            let slopes=SIMD4((Float(l)*2/wf-1)/focal.x,(Float(r)*2/wf-1)/focal.x,
                             (1-Float(bottom)*2/hf)/focal.y,(1-Float(top)*2/hf)/focal.y)
            var plan=ViewPlan(id:i,scissor:MTLScissorRect(x:l,y:top,width:r-l,height:bottom-top),
                              matrices:rm,normal:p.normal,distance:distance,slopes:slopes)
            for key in batch.keys where !(key.family.isEnemy && key.variant == -1) {
                let from=instances.count
                for index in batch.indices[key] ?? []{
                    let a=actors[index],center=SIMD3(a.m12,a.m13,a.m14)
                    let radius:Float
                    if key.family.isRock{radius=a.radius*frame.world_scale*0.78*1.6}
                    else if key.family.isEnemy{let extent:Float=(a.flags&1 != 0) ? 25:19;radius=extent*frame.world_scale*enemyScale}
                    else if key.family == .convoy{radius=a.radius*frame.world_scale}
                    else{radius=pickupRadii[index] ?? 0}
                    if key.family.isPickup{pickupCandidates+=1}
                    if radius>0 && !plan.visible(center,radius:radius){continue}
                    if key.family.isPickup{pickupSubmitted+=1}
                    let m=simd_float4x4(columns:(SIMD4(a.m0,a.m1,a.m2,a.m3),SIMD4(a.m4,a.m5,a.m6,a.m7),
                                                 SIMD4(a.m8,a.m9,a.m10,a.m11),SIMD4(a.m12,a.m13,a.m14,a.m15)))
                    instances.append(m)
                }
                if from<instances.count{plan.ranges[key]=from..<instances.count}
            }
            for key in orbitKeys{
                guard let range=orbitRanges[key],!range.isEmpty else{continue}
                let from=instances.count
                for index in range{
                    let m=instances[index],p=m.columns.3,c=m.columns.1
                    if plan.visible(SIMD3(p.x,p.y,p.z),radius:abs(c.y)*1.002){instances.append(m)}
                }
                if from<instances.count{plan.orbitRanges[key]=from..<instances.count}
            }
            plans.append(plan)
        }
    }
    private func allocate(width:Int,height:Int)throws{
        if color?.width==width && color?.height==height{return}
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:width,height:height,mipmapped:false)
        d.storageMode = .private;d.usage=[.renderTarget,.shaderRead]
        let ds=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float_stencil8,width:width,height:height,mipmapped:false)
        ds.storageMode = NP1160TransientTargets.storage;ds.usage=[.renderTarget]
        guard let c=device.makeTexture(descriptor:d),let z=device.makeTexture(descriptor:ds) else{throw Failure.metal}
        color=c;depthStencil=z
    }
    func capture(_ command:MTLCommandBuffer,frame:NPRenderFrame,matrices:NP1160FrameMatrices,width:Int,height:Int,
                 draw:(MTLRenderCommandEncoder,ViewPlan)throws->Void)throws->MTLTexture{
        try allocate(width:width,height:height)
        guard let color,let ds=depthStencil else{throw Failure.metal}
        let mark=MTLRenderPassDescriptor()
        mark.colorAttachments[0].texture=color;mark.colorAttachments[0].loadAction = .clear
        mark.colorAttachments[0].clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:0);mark.colorAttachments[0].storeAction = .store
        mark.depthAttachment.texture=ds;mark.depthAttachment.loadAction = .clear;mark.depthAttachment.clearDepth=1;mark.depthAttachment.storeAction = .dontCare
        mark.stencilAttachment.texture=ds;mark.stencilAttachment.loadAction = .clear;mark.stencilAttachment.clearStencil=0;mark.stencilAttachment.storeAction = .dontCare
        NP1160RenderPassProfiler.attach(mark,"mirror")
        guard let e=command.makeRenderCommandEncoder(descriptor:mark) else{throw Failure.metal}
        e.setRenderPipelineState(maskPipeline);e.setDepthStencilState(maskDepth);e.setCullMode(.none)
        var vp=matrices.projection*matrices.view
        var scale=frame.shell_radius-15
        e.setVertexBytes(&vp,length:64,index:1);e.setVertexBytes(&scale,length:4,index:2)
        for plan in plans {
            e.setStencilReferenceValue(UInt32(plan.id+1))
            let p=panels[plan.id]
            e.setVertexBuffer(p.buffer,offset:0,index:0)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:p.vertices.count)
        }
        defer{e.endEncoding()}
        if !plans.isEmpty{tileDepth.reset(e,width:width,height:height)}
        for plan in plans{
            e.setStencilReferenceValue(UInt32(plan.id+1));e.setScissorRect(plan.scissor)
            try draw(e,plan)
        }
        return color
    }
}
#endif

