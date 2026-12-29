#if NP1160_NATIVE_CORE
import MetalKit
import simd
import CryptoKit
import NP1160Core

/// Current NP1160 source geometry, made from the native original generator.
/// The old stored v602 resource is never loaded. Only one immutable GPU buffer
/// is retained; the native asset lease is released after upload.
final class NP1160OrbitBeltMetal {
    enum Failure:Error{case metal,geometry}
    private struct Uniforms{var mvp,modelView:simd_float4x4;var sourceLightEye:SIMD4<Float>}
    private let mesh:MTLBuffer
    private let stones:[PC602OrbitBelt51.Stone]
    private let pipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    init(device:MTLDevice)throws{
        let loaded=try NP1160NativeAssets.withData(.orbitBelt){data->(MTLBuffer,[PC602OrbitBelt51.Stone]) in
            let parsed=try PC602OrbitBelt51(data:data)
            guard data.count==50749376,parsed.vertexCount==1268160,
                  let buffer=data.withUnsafeBytes({raw in device.makeBuffer(bytes:raw.baseAddress!.advanced(by:parsed.vertexOffset),length:raw.count-parsed.vertexOffset,options:[])})else{throw Failure.geometry}
            return (buffer,parsed.stones)
        }
        mesh=loaded.0;stones=loaded.1
        let l=try device.makeDefaultLibrary(bundle:.main)
        let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:"pc602Belt51Vertex");d.fragmentFunction=l.makeFunction(name:"pc602Belt51Fragment")
        d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
        pipeline=try device.npMakeRenderPipelineState(descriptor:d)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let depth=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal};self.depth=depth
    }
    func encode(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices){
        let model=simd_float4x4(diagonal:SIMD4<Float>(3.2,3.2,3.2,1))
        let mv=matrices.view*model
        var u=Uniforms(mvp:matrices.projection*mv,modelView:mv,sourceLightEye:matrices.view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0))
        e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth);e.setCullMode(.none)
        e.setVertexBuffer(mesh,offset:0,index:0);e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        let lx=1/matrices.projection.columns.0.x,ly=1/matrices.projection.columns.1.y
        for stone in stones{
            let center=mv*SIMD4(stone.center.x,stone.center.y,stone.center.z,1),z = -center.z,r=stone.size*3.2*1.9+1
            if z+r<0.4 || z-r>1600{continue}
            let limit=max(z,0.4)+r
            if abs(center.x)>limit*lx+r || abs(center.y)>limit*ly+r{continue}
            e.drawPrimitives(type:.triangle,vertexStart:stone.firstVertex,vertexCount:stone.vertexCount)
        }
    }
}
#endif
