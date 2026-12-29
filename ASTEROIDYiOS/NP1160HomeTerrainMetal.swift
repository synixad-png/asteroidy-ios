#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import MetalKit
import simd
import NP1160Core

/// Native New Home terrain pass, not a second game renderer. Uses one source
/// cache for original atlas/armor, one exact refined geometry upload and one
/// GPU bake. The scene must supply its real camera and (when implemented)
/// complete solar shadow map. Portal/worm cuts are not yet in this pass.
final class NP1160HomeTerrainMetal {
    enum Failure:Error {case malformed,metal,shader}
    struct Shadow {
        let map:MTLTexture
        let viewProjection:simd_float4x4
    }
    var sourceLighting=NP1160SourceLightingSettings()
    private struct Uniforms {
        var viewProjection,modelView,model,shadowViewProjection:simd_float4x4
        var sunEye,state:SIMD4<Float>
    }
    private let source:SourceNewHome290MetalAssets
    private let vertices:MTLBuffer
    private let indices:MTLBuffer
    private let indexCount:Int
    private let stone,relief:MTLTexture
    private let pipeline,atlasPipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    private let inactiveShadow:MTLTexture
    private static let lock=NSLock()
    private static var instances:[ObjectIdentifier:NP1160HomeTerrainMetal]=[:]
    static func shared(device:MTLDevice,queue:MTLCommandQueue)throws->NP1160HomeTerrainMetal {
        lock.lock(); defer{lock.unlock()}
        let key=ObjectIdentifier(device)
        if let existing=instances[key] {return existing}
        let result=try NP1160HomeTerrainMetal(device:device,queue:queue)
        instances[key]=result
        return result
    }
    private init(device:MTLDevice,queue:MTLCommandQueue)throws {
        source=try SourceNewHome290MetalAssets.shared(device:device,nativeSource:true)
        let mesh=try NP1160NativeAssets.withData(.homeTerrain) { b -> (MTLBuffer,MTLBuffer,Int) in
            let hash=SHA256.hash(data:b).map{String(format:"%02x",$0)}.joined()
            guard hash=="9e45b64d7c441f5f85a758d9ff8681132d82a75224f85ebcf420dff1e7a5177b" else {throw Failure.malformed}
            return try b.withUnsafeBytes { bytes in
                let layout=try NP1160TerrainLayout(bytes:bytes)
                guard let base=bytes.baseAddress,
                      let v=device.makeBuffer(bytes:base.advanced(by:layout.vertices.lowerBound),
                                              length:layout.vertices.count,options:[]),
                      let i=device.makeBuffer(bytes:base.advanced(by:layout.indices.lowerBound),
                                              length:layout.indices.count,options:[]) else{throw Failure.metal}
                return (v,i,layout.indexCount)
            }
        }
        vertices=mesh.0;indices=mesh.1;indexCount=mesh.2
        let library=try device.makeDefaultLibrary(bundle:.main)
        guard let v=library.makeFunction(name:"np1160HomeTerrainVertex"),
              let f=library.makeFunction(name:"np1160HomeTerrainFragment"),
              let bakeV=library.makeFunction(name:"np1160HomeBakeVertex"),
              let bakeF=library.makeFunction(name:"np1160HomeBakeFragment")
        else {throw Failure.shader}
        let desc=MTLRenderPipelineDescriptor()
        desc.vertexFunction=v;desc.fragmentFunction=f
        desc.colorAttachments[0].pixelFormat = .rgba16Float
        desc.depthAttachmentPixelFormat = .depth32Float
        pipeline=try device.npMakeRenderPipelineState(descriptor:desc)
        desc.colorAttachments[0].pixelFormat = .bgra8Unorm;atlasPipeline=try device.npMakeRenderPipelineState(descriptor:desc)
        let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled=true
        guard let ds=device.makeDepthStencilState(descriptor:d) else {throw Failure.metal}
        depth=ds
        let neutral=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:1,height:1,mipmapped:false)
        neutral.storageMode = .private;neutral.usage=[.shaderRead,.renderTarget]
        guard let placeholder=device.makeTexture(descriptor:neutral) else {throw Failure.metal}
        inactiveShadow=placeholder
        // PC shader only reads the R channel of deterministic RGB grain.
        let grainDesc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.r8Unorm,width:1024,height:1024,mipmapped:false)
        grainDesc.usage = .shaderRead;grainDesc.storageMode = .shared
        guard let grain=device.makeTexture(descriptor:grainDesc) else {throw Failure.metal}
        try NP1160NativeAssets.withBytes(.homeGrain){ bytes in
            guard bytes.count==1024*1024*3 else{throw Failure.malformed}
            var channel=[UInt8](repeating:0,count:1024*1024)
            for i in channel.indices { channel[i]=bytes[i*3] }
            channel.withUnsafeBytes{red in
                grain.replace(region:MTLRegionMake2D(0,0,1024,1024),mipmapLevel:0,
                              withBytes:red.baseAddress!,bytesPerRow:1024)
            }
        }
        let texDesc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:4096,height:2048,mipmapped:true)
        texDesc.storageMode = .private;texDesc.usage=[.shaderRead,.renderTarget]
        guard let stone=device.makeTexture(descriptor:texDesc),
              let relief=device.makeTexture(descriptor:texDesc),
              let command=queue.makeCommandBuffer() else {throw Failure.metal}
        self.stone=stone;self.relief=relief
        let bakeDesc=MTLRenderPipelineDescriptor()
        bakeDesc.vertexFunction=bakeV;bakeDesc.fragmentFunction=bakeF
        bakeDesc.colorAttachments[0].pixelFormat = .rgba8Unorm
        bakeDesc.colorAttachments[1].pixelFormat = .rgba8Unorm
        let bake=try device.npMakeRenderPipelineState(descriptor:bakeDesc)
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=stone
        pass.colorAttachments[1].texture=relief
        for i in 0...1 {
            pass.colorAttachments[i].loadAction = .dontCare
            pass.colorAttachments[i].storeAction = .store
        }
        guard let e=command.makeRenderCommandEncoder(descriptor:pass) else {throw Failure.metal}
        e.npSetRenderPipelineState(bake)
        e.setFragmentTexture(source.base,index:0)
        e.setFragmentTexture(source.glow,index:1)
        e.setFragmentTexture(grain,index:2)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        e.endEncoding()
        guard let blit=command.makeBlitCommandEncoder() else {throw Failure.metal}
        blit.generateMipmaps(for:stone);blit.generateMipmaps(for:relief);blit.endEncoding()
        let clear=MTLRenderPassDescriptor()
        clear.depthAttachment.texture=placeholder
        clear.depthAttachment.loadAction = .clear
        clear.depthAttachment.clearDepth=1
        clear.depthAttachment.storeAction = .store
        guard let ce=command.makeRenderCommandEncoder(descriptor:clear) else {throw Failure.metal}
        ce.endEncoding()
        command.commit();command.waitUntilCompleted()
        guard command.status == .completed else {throw Failure.metal}
    }

    /// The caller sets viewport and passes the camera produced by the actual
    /// CoreSession. No old Carbonis simulation advances to compute this view.
    func encode(_ encoder:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                lavaPower:Float,shadow:Shadow?,relayLight:NP1160RelayLight=NP1160RelayLight(),burrowCut:NP1160BurrowCut=NP1160BurrowCut(),portalCut:NP1160PortalCut=NP1160PortalCut(),atlasModel:simd_float4x4?=nil,orbit:Bool=false) {
        let view=matrices.view,projection=matrices.projection
        // GpuPlanet.DrawMissionHomePlanet612 cancels the previous outer
        // terrain normalization: source mission planet scale multiplies the
        // authored 100x Home mesh. HOME and atlas supply their own model.
        let scale=(frame.shell_radius-15)/144.19674*100
        let model=atlasModel ?? simd_float4x4(diagonal:SIMD4<Float>(scale,scale,scale,1))
        let direction=view*SIMD4<Float>(frame.sun_x,frame.sun_y,frame.sun_z,0)
        let phase=max(0,frame.clock).truncatingRemainder(dividingBy:8)/8
        var lightOptions=sourceLighting.uniform;encoder.setFragmentBytes(&lightOptions,length:16,index:15)
        var u=Uniforms(viewProjection:projection*view,modelView:view*model,model:model,
                       shadowViewProjection:shadow?.viewProjection ?? matrix_identity_float4x4,
                       sunEye:SIMD4(direction.x,direction.y,direction.z,lavaPower),
                       state:SIMD4(phase,0.36,0,shadow==nil ? 0:1))
        relayLight.bind(encoder);burrowCut.bind(encoder);portalCut.bind(encoder)
        encoder.npSetRenderPipelineState(atlasModel==nil ? pipeline:atlasPipeline);encoder.setDepthStencilState(depth)
        encoder.setFrontFacing(atlasModel==nil || orbit ? .counterClockwise:.clockwise);encoder.setCullMode(orbit ? .none:.back)
        encoder.setVertexBuffer(vertices,offset:0,index:0)
        encoder.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        encoder.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        encoder.setFragmentTexture(source.base,index:0)
        encoder.setFragmentTexture(source.glow,index:1)
        encoder.setFragmentTexture(stone,index:2)
        encoder.setFragmentTexture(relief,index:3)
        encoder.setFragmentTexture(shadow?.map ?? inactiveShadow,index:4)
        encoder.drawIndexedPrimitives(type:.triangle,indexCount:indexCount,indexType:.uint32,
                                      indexBuffer:indices,indexBufferOffset:0)
        // The separate original untextured armor group is preserved.
        u.state.z=1
        encoder.setVertexBuffer(source.vertices,offset:0,index:0)
        encoder.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        encoder.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        encoder.drawPrimitives(type:.triangle,vertexStart:SourceNewHome290MetalAssets.terrainVertices,
                               vertexCount:SourceNewHome290MetalAssets.armorVertices)
        encoder.setCullMode(.none)
    }
}
#endif
