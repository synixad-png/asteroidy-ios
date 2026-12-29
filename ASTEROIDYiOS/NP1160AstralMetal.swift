#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import MetalKit
import simd
import NP1160Core

/// M20 source ASTRAL_OVERLORD_GAME_READY. The original renderer is unlit
/// (vertex color, four position morph targets, independently animated RGB
/// controller nodes). Do not apply the generic lit GLB material or fallback.
final class NP1160AstralMetal {
    enum Failure:Error{case malformed,metal}
    private struct Draw{let row,vertexStart,indexStart,indexCount:Int}
    private let mesh,index:MTLBuffer
    private let pipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    private var frameBuffer:MTLBuffer?,draws:[Draw]=[]
    init(device:MTLDevice,core:NP1160NativeSession)throws{
        func upload(_ which:Int32,_ bytes:Int,_ digest:String)throws->MTLBuffer{
            guard let b=try core.withBossAsset(which,{data->MTLBuffer in
                guard data.count==bytes,SHA256.hash(data:Data(data)).map({String(format:"%02x",$0)}).joined()==digest,
                    let b=device.makeBuffer(bytes:data.baseAddress!,length:data.count,options:[]) else{throw Failure.malformed}
                return b
            }) else{throw Failure.malformed}
            return b
        }
        mesh=try upload(0,7719396,"6b12acfc4a24cbb87ecafe3bae07874a5001a0f0a7a64667c6f22a1210ddb0be")
        index=try upload(1,289620,"8ad1a2abc57807caca2f7a9880b11313e106abc7531b1ecdaccae03111169845")
        let lib=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=lib.makeFunction(name:"np1160AstralVertex")
        d.fragmentFunction=lib.makeFunction(name:"np1160AstralFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=state
    }
    func prepare(core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568)throws{
        try core.withBossFrame{try prepare(values:$0,arena:arena)}
    }
    func prepare(values a:UnsafeBufferPointer<Float>,arena:CarbonisFXStreamingBuffers568)throws{
        draws.removeAll(keepingCapacity:true);frameBuffer=nil
        if a.isEmpty{return}
        guard a.count==16+25*44,Int(a[3])==25,a.allSatisfy({$0.isFinite}) else{throw Failure.malformed}
        var count=0
        for row in 0..<25{
            let p=16+row*44,vertex=Int(a[p+16]),first=Int(a[p+17]),n=Int(a[p+18])
            guard vertex>=0,vertex<mesh.length/76,first>=0,n>0,n%3==0,first+n<=index.length/2 else{throw Failure.malformed}
            count+=n;draws.append(Draw(row:row,vertexStart:vertex,indexStart:first,indexCount:n))
        }
        guard count/3==48270,let b=arena.upload(a,as:.bossParts) else{throw Failure.malformed};frameBuffer=b
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,lights:NP1160TrophyBossLights=NP1160TrophyBossLights()){
        guard let frameBuffer,!draws.isEmpty else{return}
        var vp=matrices.projection*matrices.view,view=matrices.view,lighting=lights
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBytes(&view,length:64,index:4);e.setFragmentBytes(&lighting,length:MemoryLayout<NP1160TrophyBossLights>.stride,index:6)
        e.setVertexBytes(&vp,length:64,index:1);e.setVertexBuffer(frameBuffer,offset:0,index:2)
        for draw in draws{
            var row=UInt32(draw.row)
            e.setVertexBuffer(mesh,offset:draw.vertexStart*76,index:0)
            e.setVertexBytes(&row,length:4,index:3)
            e.drawIndexedPrimitives(type:.triangle,indexCount:draw.indexCount,indexType:.uint16,
                                    indexBuffer:index,indexBufferOffset:draw.indexStart*2)
        }
    }
}
#endif
