#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Exact NP1160 entry/exit cut uniforms; no state is advanced by the renderer.
struct NP1160BurrowCut {
    var a=SIMD4<Float>.zero,na=SIMD4<Float>.zero,ra=SIMD4<Float>.zero
    var b=SIMD4<Float>.zero,nb=SIMD4<Float>.zero,rb=SIMD4<Float>.zero
    var meta=SIMD4<Float>.zero
    init(){}
    init(header h:[Float],view:simd_float4x4){
        guard h.count==32 else{return}
        func p(_ i:Int,_ radius:Float)->SIMD4<Float>{
            var v=view*SIMD4(h[i],h[i+1],h[i+2],1);v.w=radius;return v
        }
        func n(_ i:Int,_ w:Float)->SIMD4<Float>{
            let v=view*SIMD4(h[i],h[i+1],h[i+2],0)
            let r=simd_normalize(SIMD3(v.x,v.y,v.z));return SIMD4(r.x,r.y,r.z,w)
        }
        a=p(8,h[3]);b=p(11,h[4])
        if h[3]>0{na=n(14,24);ra=n(20,0.31)}
        if h[4]>0{nb=n(17,24);rb=n(20,2.17)}
        meta=SIMD4(h[5],h[6],h[2],0)
    }
    func bind(_ encoder:MTLRenderCommandEncoder){
        var copy=self;encoder.setFragmentBytes(&copy,length:MemoryLayout<Self>.stride,index:12)
    }
}

final class NP1160BurrowMetal {
    enum Failure:Error{case metal}
    private struct Uniforms{var view,projection:simd_float4x4;var sun,settings:SIMD4<Float>}
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState,rock:MTLTexture
    private var header=[Float](),buffer:MTLBuffer?
    private(set) var pose=[Float]()
    init(device:MTLDevice,rock:MTLTexture,format:MTLPixelFormat = .bgra8Unorm)throws{
        let l=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=l.makeFunction(name:"np1160BurrowRockVertex")
        d.fragmentFunction=l.makeFunction(name:"np1160BurrowRockFragment")
        d.colorAttachments[0].pixelFormat = format;d.depthAttachmentPixelFormat = .depth32Float
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let depth=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal}
        self.depth=depth
        self.rock=rock
    }
    func prepare(core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568)throws{
        header.removeAll(keepingCapacity:true);pose.removeAll(keepingCapacity:true);buffer=nil
        try core.withBurrowFrame{rows in
            guard !rows.isEmpty else{return}
            header.append(contentsOf:rows.prefix(32));pose.append(contentsOf:rows[32..<338])
            if rows.count>338{
                buffer=arena.upload(UnsafeBufferPointer(start:rows.baseAddress!.advanced(by:338),count:rows.count-338),as:.burrowRock)
                if buffer==nil{throw Failure.metal}
            }
        }
    }
    func mainPose(view:simd_float4x4)->[Float]{
        var visible=pose
        for i in 0..<18 where visible.count==306 && visible[i*17+16]>0{
            let k=i*17,p=view*SIMD4(visible[k+12],visible[k+13],visible[k+14],1)
            let z = -p.z,r:Float=i==0 ? 23.5:14.5
            if z+r<0.4 || z-r>1600 || abs(p.x)>z*0.8888889+r*1.337955 || abs(p.y)>z*0.5+r*1.118034{visible[k+16]=0}
        }
        return visible
    }
    func cut(view:simd_float4x4)->NP1160BurrowCut{NP1160BurrowCut(header:header,view:view)}
    func encodeRock(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices){
        guard let buffer,header.count==32,header[1]>0 else{return}
        var u=Uniforms(view:matrices.view,projection:matrices.projection,
            sun:matrices.view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0),settings:SIMD4(header[2],0,0,0))
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBuffer(buffer,offset:0,index:0)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentTexture(rock,index:0)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:Int(header[1]))
    }
}
#endif
