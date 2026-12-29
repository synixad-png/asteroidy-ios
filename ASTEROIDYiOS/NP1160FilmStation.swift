#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core
import GLTFKit2
/// Actual shared NP1087 station GLB and 36-second animation. It uses the
/// existing native glTF PBR draw owner with source film lighting (no gameplay
/// shadow/secondary light, planet centre -94.5, radius93.528, film brightness .64).
final class NP1160FilmStation{
    private let model:NP1160StaticGLBMetal,environment:NP1160FilmSkyMetal.Environment,shadow:NP1160HomeTerrainMetal.Shadow
    static func beginLoad(device:MTLDevice,film:NP1160SolarFilmMetal,completion:@escaping(Result<NP1160FilmStation,Error>)->Void){
        NP1160VerifiedGLB.beginLoad(.station){result in
            do{completion(.success(try NP1160FilmStation(asset:result.get(),device:device,space:film.originalNebula)))}
            catch{completion(.failure(error))}
        }
    }
    private init(asset:GLTFAsset,device:MTLDevice,space:MTLTexture)throws{
        let p=try NP1160StaticGLBMetal.makePipeline(device:device,format:.rgba16Float)
        model=try NP1160StaticGLBMetal(asset:asset,source:.station,device:device,pipeline:p.0,depth:p.1)
        let cd=MTLTextureDescriptor.textureCubeDescriptor(pixelFormat:.rgba8Unorm,size:1,mipmapped:false);cd.storageMode = .shared;cd.usage = .shaderRead
        let dd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:1,height:1,mipmapped:false);dd.storageMode = .private;dd.usage=[.shaderRead,.renderTarget]
        guard let cube=device.makeTexture(descriptor:cd),let depth=device.makeTexture(descriptor:dd)else{throw NP1160SolarFilmMetal.Failure.metal("station neutral resources")}
        var pixel:UInt32=0
        for i in 0..<6{cube.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,slice:i,withBytes:&pixel,bytesPerRow:4,bytesPerImage:4)}
        let env=try NP1160FilmSkyMetal.cargoTexture(device:device,.cargoEnvironment,width:256,height:768,digest:"ac6e18474dbb64909fcc8ab18753e74104bb02d9bd05d7846c00b7721ce75c7a")
        let brdf=try NP1160FilmSkyMetal.cargoTexture(device:device,.cargoBrdf,width:128,height:128,digest:"fee5b8c4aa3acca9e491433790e902be1028b541143868437fcbd14d631bb782")
        environment=NP1160FilmSkyMetal.Environment(panorama:space,cube:cube,objects:space,mirrorReady:false,objectsReady:false,cargoEnvironment:env,cargoBrdf:brdf)
        let z=SIMD4<Float>(repeating:0),zero=simd_float4x4(columns:(z,z,z,z));shadow=NP1160HomeTerrainMetal.Shadow(map:depth,viewProjection:zero)
    }
    func setSourceMaterial(_ value:NP1160StaticGLBMetal.SourceMaterialSettings){model.sourceMaterial=value}
    func encode(_ e:MTLRenderCommandEncoder,_ frame:NP1160NativeSolarFilm.Frame)throws{
        let r=frame.rows;guard r[11]>0 else{return}
        try model.prepare(seconds:r[389])
        let sz=r[388]/(model.sourceBound+0.4)
        guard sz.isFinite && sz>0 else{throw NP1160SolarFilmMetal.Failure.source}
        let cols=frame.stationColumns(),world=simd_float4x4(columns:(cols[0]*sz,cols[1]*sz,cols[2]*sz,cols[3]))
        let camera=Array(r[132..<141]),eye=SIMD4<Float>(r[141],r[142],r[143],1)
        func col(_ k:Int)->SIMD4<Float>{SIMD4(camera[k*3],camera[k*3+1],-camera[k*3+2],0)}
        var view=simd_float4x4(columns:(col(0),col(1),col(2),SIMD4(0,0,0,1)))
        let t=view*eye;view.columns.3=SIMD4(-t.x,-t.y,-t.z,1)
        let matrices=NP1160FrameMatrices(view:view,projection:NP1160FilmEscorts.projection(frame.focal),pilot:matrix_identity_float4x4)
        var source=NPRenderFrame();source.clock=r[1];source.level=1;source.sun_x=0.49;source.sun_y=0.78;source.sun_z=0.62;source.shell_radius=108.528
        _=model.encode(e,frame:source,matrices:matrices,instances:nil,offset:0,count:1,variant:nil,shadow:shadow,environment:environment,itemFill:0.52,filmMatrix:world)
    }
}
#endif
