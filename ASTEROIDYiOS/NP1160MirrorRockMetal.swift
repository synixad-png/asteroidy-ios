#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import MetalKit
import simd

/// Five exact flat mirror/frame asteroid meshes. Shared sky cube, no recursive
/// reflection and no texture substitute.
final class NP1160MirrorRockMetal {
    enum Failure:Error {case malformed,metal}
    private struct Mesh{let buffer:MTLBuffer;let count:Int}
    private struct Uniforms{var view,projection:simd_float4x4;var settings:SIMD4<Float>}
    private let mesh:[Mesh]
    private let colorPipeline,reflectionPipeline,shadowPipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    init(device:MTLDevice,format:MTLPixelFormat = .bgra8Unorm)throws{
        mesh=try NP1160NativeAssets.withData(.mirrorRockGeometry){data in
            guard SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined()=="13af4983cb2919c1cf34ac4005c66913208c41027e4f45c9980bbba564e5efb9" else{throw Failure.malformed}
            return try data.withUnsafeBytes{(raw:UnsafeRawBufferPointer) in
                try NP1160PackedGeometry.mirrorRocks(raw).map{
                    guard let b=device.makeBuffer(bytes:raw.baseAddress!.advanced(by:$0.byteRange.lowerBound),length:$0.byteRange.count,options:[]) else{throw Failure.metal}
                    return Mesh(buffer:b,count:$0.vertices)
                }
            }
        }
        let library=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ reflection:Bool,_ shadow:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=library.makeFunction(name:shadow ? "np1160MirrorRockShadow":"np1160MirrorRockVertex")
            if !shadow{d.fragmentFunction=library.makeFunction(name:"np1160MirrorRockFragment");d.colorAttachments[0].pixelFormat = format}
            guard d.vertexFunction != nil,shadow || d.fragmentFunction != nil else{throw Failure.metal}
            d.depthAttachmentPixelFormat = reflection ? .depth32Float_stencil8:.depth32Float
            if reflection{d.stencilAttachmentPixelFormat = .depth32Float_stencil8}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        colorPipeline=try pipeline(false,false);reflectionPipeline=try pipeline(true,false);shadowPipeline=try pipeline(false,true)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let d=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};depth=d
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,instances:MTLBuffer,
                offset:Int,count:Int,variant:Int,environment:NP1160FilmSkyMetal.Environment,
                reflectedDepth:MTLDepthStencilState?=nil,tunnel:Bool=false,film:Bool=false){
        guard mesh.indices.contains(variant),count>0 else{return}
        let m=mesh[variant];var u=Uniforms(view:matrices.view,projection:matrices.projection,
                                          settings:SIMD4(environment.mirrorReady ? 1:0,0,0,0))
        e.npSetRenderPipelineState(reflectedDepth==nil ? colorPipeline:reflectionPipeline)
        e.setDepthStencilState(reflectedDepth ?? depth)
        e.setFrontFacing(reflectedDepth==nil && !film ? .counterClockwise:.clockwise);e.setCullMode(tunnel ? .none:.back)
        e.setVertexBuffer(m.buffer,offset:0,index:0);e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setVertexBuffer(instances,offset:offset,index:2);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentTexture(environment.cube,index:7)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:m.count,instanceCount:count)
        e.setCullMode(.none)
    }
    func shadow(_ e:MTLRenderCommandEncoder,vp:simd_float4x4,instances:MTLBuffer,offset:Int,count:Int,variant:Int){
        guard mesh.indices.contains(variant),count>0 else{return}
        let m=mesh[variant];var u=vp
        e.npSetRenderPipelineState(shadowPipeline);e.setVertexBuffer(m.buffer,offset:0,index:0)
        e.setVertexBytes(&u,length:64,index:1);e.setVertexBuffer(instances,offset:offset,index:2)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:m.count,instanceCount:count)
    }
}
#endif
