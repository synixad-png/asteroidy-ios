import Foundation
import NP1160Core
final class NP1160NativeAudioSession{
    enum Failure:Error{case create,source(Int32),detail(String)}
    let handle:UnsafeMutableRawPointer
    init(music:Float=0.45,effects:Float=1)throws{
        guard let h=np_audio_open(music,effects)else{throw Failure.create};handle=h
    }
    deinit{np_audio_close(handle)}
    enum Action:Int32{case prepare=0,prepareFilm,startFilm,endFilm,menuCue,suspend,resume,muteEffects,unmuteEffects,muteMusic,unmuteMusic,phoneDeferred}
    struct State{let effects,work:Int32;let ready,failed,playing:Bool;let queued:Int32}
    func control(_ a:Action)throws{let n=np_audio_control(handle,a.rawValue);guard n==0 else{if n == -2{throw Failure.detail(failureDescription())};throw Failure.source(n)}}
    func state()throws->State{
        var v=[Int32](repeating:0,count:6)
        let n=v.withUnsafeMutableBufferPointer{np_audio_state(handle,$0.baseAddress,6)}
        guard n==6 else{throw Failure.detail(failureDescription())}
        return State(effects:v[0],work:v[1],ready:v[2] != 0,failed:v[3] != 0,playing:v[4] != 0,queued:v[5])
    }
    func failureDescription()->String{
        var bytes=[UInt8](repeating:0,count:2048)
        let count=bytes.withUnsafeMutableBufferPointer{np_audio_error(handle,$0.baseAddress,Int32($0.count))}
        return count>=0 ? String(decoding:bytes.prefix(Int(count)),as:UTF8.self):"Audio source error \(count)"
    }
    func prepareRoute(core:NP1160NativeSession)throws->Bool{
        let n=core.audioRoute(handle)
        guard n>=0 else{throw Failure.detail(failureDescription())}
        return n==1
    }
    func update(core:NP1160NativeSession,presented:Bool,preview:Int32 = -1,revision:Int32=0)throws{do{try core.updateAudio(handle,presented:presented,preview:preview,revision:revision)}catch{throw Failure.detail(failureDescription())}}
    func volumes(music:Float,effects:Float)throws{let n=np_audio_volumes(handle,music,effects);guard n==0 else{throw Failure.source(n)}}
    var filmSeconds:Double{np_audio_film_seconds(handle)}
    /// SPSC callback, no managed or Swift allocation. Returns frames written.
    func pull(_ output:UnsafeMutablePointer<Int16>,frames:Int32)->Int32{np_audio_pull(handle,output,frames)}
}
