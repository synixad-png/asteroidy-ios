#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Same immutable 15-body, five-outline, five-wire NP1160 mesh banks.
final class NP1160TriangleRockMetal {
    enum Failure:Error {case malformed,metal}
    private struct Bank {let buffer:MTLBuffer;let meshes:[NP1160PackedGeometry.Mesh]}
    private struct Uniforms {var view,projection:simd_float4x4;var settings:SIMD4<Float>}
    private let bodies,contours,wires:Bank
    private let opaque,overlay,shadowPipeline:MTLRenderPipelineState
    private let depth,noDepth:MTLDepthStencilState
    init(device:MTLDevice,format:MTLPixelFormat = .bgra8Unorm)throws{
        func bank(_ source:NP1160NativeAssets.Source,_ parser:(UnsafeRawBufferPointer)throws->[NP1160PackedGeometry.Mesh])throws->Bank{
            try NP1160NativeAssets.withBytes(source){bytes in
                let meshes=try parser(bytes)
                guard let raw=bytes.baseAddress,let buffer=device.makeBuffer(bytes:raw,length:bytes.count,options:[]) else{throw Failure.metal}
                return Bank(buffer:buffer,meshes:meshes)
            }
        }
        bodies=try bank(.triangleRockGeometry,NP1160PackedGeometry.triangleRocks)
        contours=try bank(.triangleContours){try NP1160PackedGeometry.triangleOverlay($0,contour:true)}
        wires=try bank(.triangleWire){try NP1160PackedGeometry.triangleOverlay($0,contour:false)}
        let library=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ blend:Bool,_ shadow:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=library.makeFunction(name:shadow ? "np1160TriangleShadow":"np1160TriangleVertex")
            guard d.vertexFunction != nil else{throw Failure.metal}
            d.depthAttachmentPixelFormat = .depth32Float
            if !shadow{
                d.fragmentFunction=library.makeFunction(name:"np1160TriangleFragment")
                guard d.fragmentFunction != nil else{throw Failure.metal}
                let c=d.colorAttachments[0]!
                c.pixelFormat = format;c.isBlendingEnabled=blend
                if blend{c.sourceRGBBlendFactor = .sourceAlpha;c.destinationRGBBlendFactor = .oneMinusSourceAlpha
                    c.sourceAlphaBlendFactor = .one;c.destinationAlphaBlendFactor = .oneMinusSourceAlpha}
            }
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        opaque=try pipeline(false,false);overlay=try pipeline(true,false);shadowPipeline=try pipeline(false,true)
        func ds(_ write:Bool)throws->MTLDepthStencilState{
            let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled=write
            guard let s=device.makeDepthStencilState(descriptor:d) else{throw Failure.metal};return s
        }
        depth=try ds(true);noDepth=try ds(false)
    }
    private func render(_ e:MTLRenderCommandEncoder,bank:Bank,index:Int,pass:Int,matrices:NP1160FrameMatrices,time:Float,
                        instances:MTLBuffer,offset:Int,count:Int){
        guard count>0,bank.meshes.indices.contains(index) else{return}
        let mesh=bank.meshes[index]
        var u=Uniforms(view:matrices.view,projection:matrices.projection,settings:SIMD4(time,Float(pass),0,1))
        e.npSetRenderPipelineState(pass==0 ? opaque:overlay);e.setDepthStencilState(pass==0 ? depth:noDepth)
        e.setCullMode(.none)
        e.setVertexBuffer(bank.buffer,offset:mesh.byteRange.lowerBound,index:0)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setVertexBuffer(instances,offset:offset,index:2)
        e.drawPrimitives(type:pass==2 ? .line:.triangle,vertexStart:0,vertexCount:mesh.vertices,instanceCount:count)
    }
    func body(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,time:Float,instances:MTLBuffer,offset:Int,count:Int,variant:Int){
        render(e,bank:bodies,index:variant,pass:0,matrices:matrices,time:time,instances:instances,offset:offset,count:count)
    }
    func overlays(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,time:Float,instances:MTLBuffer,offset:Int,count:Int,shape:Int){
        render(e,bank:wires,index:shape,pass:2,matrices:matrices,time:time,instances:instances,offset:offset,count:count)
        render(e,bank:contours,index:shape,pass:1,matrices:matrices,time:time,instances:instances,offset:offset,count:count)
    }
    func shadow(_ e:MTLRenderCommandEncoder,vp:simd_float4x4,time:Float,instances:MTLBuffer,offset:Int,count:Int,variant:Int){
        guard count>0,bodies.meshes.indices.contains(variant) else{return}
        let mesh=bodies.meshes[variant]
        var u=Uniforms(view:matrix_identity_float4x4,projection:vp,settings:SIMD4(time,0,0,1))
        e.npSetRenderPipelineState(shadowPipeline);e.setDepthStencilState(depth)
        e.setCullMode(.none);e.setVertexBuffer(bodies.buffer,offset:mesh.byteRange.lowerBound,index:0)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setVertexBuffer(instances,offset:offset,index:2)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:mesh.vertices,instanceCount:count)
    }
}
#endif
