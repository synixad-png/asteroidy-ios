#if NP1160_NATIVE_CORE
import MetalKit
import simd

/// The optional original pre-680 sky. Reuse exactly the port's verified
/// SourceSkyAssetFactory568 geometry, alpha textures and source shaders.
/// No changes to the default NP1100 panorama route or sky-object models.
final class NP1160LegacySkyMetal {
    enum Failure:Error{case metal}
    private final class Assets {
        let cloud,stars,cores:MTLBuffer
        let starsCount,coresCount:Int
        let halo,nebula:MTLTexture
        init(device:MTLDevice)throws{
            func buffer(_ v:[AssetMesh.Vertex])throws->MTLBuffer{
                guard !v.isEmpty,let b=device.makeBuffer(bytes:v,length:v.count*MemoryLayout<AssetMesh.Vertex>.stride,options:[])else{throw Failure.metal};return b
            }
            let a=SourceSkyAssetFactory568.sphereSky207(),b=SourceSkyAssetFactory568.sphereSky207WithGlow(false)
            stars=try buffer(a.0);cores=try buffer(b.0);starsCount=a.0.count;coresCount=b.0.count
            cloud=try buffer(SourceSkyAssetFactory568.nebulaSource556().0)
            halo=try SourceSkyAssetFactory568.makeSphereHaloTexture(device)
            nebula=try SourceSkyAssetFactory568.makeNebulaTextures556(device)
            for i in 0..<SphereNebula556.orbitThemeCount{guard SourceSkyAssetFactory568.uploadNebulaSlice556(nebula,theme:i)else{throw Failure.metal}}
        }
    }
    // One small immutable asset bank per Metal device. Shared between mission,
    // orbit and reflection paths, never regenerate on a visible frame.
    private static let lock=NSLock()
    private static var assetCache:[ObjectIdentifier:Assets]=[:]
    private let assets:Assets,cloudPipeline,starPipeline:MTLRenderPipelineState,depth:MTLDepthStencilState
    private struct StarUniforms{var mvp,model:simd_float4x4;var lighting:SIMD4<Float>}
    init(device:MTLDevice,format:MTLPixelFormat)throws{
        let key=ObjectIdentifier(device)
        Self.lock.lock()
        do{defer{Self.lock.unlock()};if let a=Self.assetCache[key]{assets=a}else{let a=try Assets(device:device);Self.assetCache[key]=a;assets=a}}
        let library=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ fragment:String)throws->MTLRenderPipelineState{
            let p=MTLRenderPipelineDescriptor();p.vertexFunction=library.makeFunction(name:vertex);p.fragmentFunction=library.makeFunction(name:fragment);p.depthAttachmentPixelFormat = .depth32Float
            try SourceSkyPremultipliedBlend.configure(p);p.colorAttachments[0].pixelFormat=format
            return try device.npMakeRenderPipelineState(descriptor:p)
        }
        cloudPipeline=try pipeline("nebulaOverlayVertex","nebulaOverlayFragment");starPipeline=try pipeline("skyPointVertex","skyPointFragment")
        let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .always;d.isDepthWriteEnabled=false
        guard let ds=device.makeDepthStencilState(descriptor:d)else{throw Failure.metal};depth=ds
    }
    func clouds(_ e:MTLRenderCommandEncoder,view:simd_float4x4,focal:SIMD2<Float>,near:Bool){
        e.setCullMode(.none);e.setDepthStencilState(depth);e.npSetRenderPipelineState(cloudPipeline)
        var u=(SIMD4(view.columns.0.x,view.columns.1.x,view.columns.2.x,0),SIMD4(view.columns.0.y,view.columns.1.y,view.columns.2.y,0),SIMD4(view.columns.0.z,view.columns.1.z,view.columns.2.z,0),SIMD4<Float>(focal.x/720,-focal.y/720,focal.y<0 ? 0.5:1,0))
        e.setVertexBuffer(assets.cloud,offset:0,index:0);e.setVertexBytes(&u,length:MemoryLayout.size(ofValue:u),index:1);e.setFragmentTexture(assets.nebula,index:0)
        e.drawPrimitives(type:.triangle,vertexStart:near ? 24*6:0,vertexCount:near ? 12*6:24*6)
    }
    func stars(_ e:MTLRenderCommandEncoder,view:simd_float4x4,focal:SIMD2<Float>,height:Float,glow:Bool){
        // Direction-only sky projection, not a camera-translated combat mesh.
        var rotation=view;rotation.columns.3=SIMD4<Float>(0,0,0,1)
        let projection=simd_float4x4(columns:(SIMD4(focal.x,0,0,0),SIMD4(0,focal.y,0,0),SIMD4(0,0,-0.5,-1),SIMD4<Float>.zero))
        var u=StarUniforms(mvp:projection*rotation,model:matrix_identity_float4x4,lighting:SIMD4(SphereSky207.drawableScale(height:height)*(focal.y<0 ? 0.5:1),0,0,0))
        e.setCullMode(.none);e.setDepthStencilState(depth);e.npSetRenderPipelineState(starPipeline);e.setVertexBuffer(glow ? assets.stars:assets.cores,offset:0,index:0);e.setVertexBytes(&u,length:MemoryLayout<StarUniforms>.stride,index:1);e.setFragmentTexture(assets.halo,index:0)
        e.drawPrimitives(type:.point,vertexStart:0,vertexCount:glow ? assets.starsCount:assets.coresCount)
    }
}
#endif
