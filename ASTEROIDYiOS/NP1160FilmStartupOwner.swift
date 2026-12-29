#if NP1160_NATIVE_CORE
import MetalKit
/// Prewarms actual original film passes before source START becomes available.
/// An error is reported to the startup host; do not mark visuals ready merely
/// because source geometry has loaded. Film audio is mixed on the shared sink.
final class NP1160FilmStartupOwner{
    static let end=40.375,finalFrame=40.375-1.0/24
    static let warmTimes:[Double]=[0,10.4,18,23,29,33,38]
    private let film:NP1160SolarFilmMetal,escorts:NP1160FilmEscorts,station:NP1160FilmStation,handoff:NP1160FilmHandoffMetal
    private init(film:NP1160SolarFilmMetal,escorts:NP1160FilmEscorts,station:NP1160FilmStation,handoff:NP1160FilmHandoffMetal){
        self.film=film;self.escorts=escorts;self.station=station;self.handoff=handoff
    }
    static func beginPrepare(device:MTLDevice,queue:MTLCommandQueue,format:MTLPixelFormat,width:Int,height:Int,material:NP1160StaticGLBMetal.SourceMaterialSettings,completion:@escaping(Result<NP1160FilmStartupOwner,Error>)->Void){
        DispatchQueue.global(qos:.userInitiated).async{
            do{
                let film=try NP1160SolarFilmMetal(device:device,queue:queue)
                let escorts=try NP1160FilmEscorts(device:device,queue:queue)
                let handoff=try NP1160FilmHandoffMetal(device:device,format:format)
                NP1160FilmStation.beginLoad(device:device,film:film){result in
                    DispatchQueue.global(qos:.userInitiated).async{
                        do{
                            let station=try result.get()
                            station.setSourceMaterial(material)
                            let owner=NP1160FilmStartupOwner(film:film,escorts:escorts,station:station,handoff:handoff)
                            let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:max(1,width),height:max(1,height),mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
                            guard let target=device.makeTexture(descriptor:d)else{throw NP1160SolarFilmMetal.Failure.metal("film warm target")}
                            for t in warmTimes{
                                guard let c=queue.makeCommandBuffer()else{throw NP1160SolarFilmMetal.Failure.metal("film warm command")}
                                try film.render(c,drawable:target,seconds:t,handoff:false,station:station.encode,escorts:escorts.encode)
                                c.commit();c.waitUntilCompleted()
                                guard c.status == .completed else{throw NP1160SolarFilmMetal.Failure.metal("film warm \(t): \(String(describing:c.error))")}
                            }
                            completion(.success(owner))
                        }catch{completion(.failure(error))}
                    }
                }
            }catch{completion(.failure(error))}
        }
    }
    /// Source visual time is the shared audio sink's heard time. The owner
    /// does not use a separate stopwatch while audio is delivering frames.
    func encode(_ c:MTLCommandBuffer,drawable:MTLTexture,startup:NP1160StartupMetal,dt:Double,seconds:Double,skip:Bool)throws->Bool{
        let done=skip || seconds>=Self.end
        let t=done ? Self.finalFrame:max(0,seconds)
        try handoff.render(c,drawable:drawable,startup:startup,film:film,dt:dt,seconds:t,station:station.encode,escorts:escorts.encode)
        return done
    }
}
#endif
