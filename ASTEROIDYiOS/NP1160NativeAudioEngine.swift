#if NP1160_NATIVE_CORE
import AVFoundation
import UIKit
/// Single actual iOS device sink for original NP1160 MusicMix (all original
/// music, voices, boss sounds, SFX and source film time). No old v568 players
/// or pre-rendered substitute on this route. Source mixer stays off the RT thread.
final class NP1160NativeAudioEngine{
    enum Failure:Error{case format}
    let core:NP1160NativeAudioSession
    let phoneDeferred:Bool
    private let engine=AVAudioEngine(),node:AVAudioSourceNode
    private let scratch:UnsafeMutablePointer<Int16>
    private static let capacity=4096
    init(music:Float,effects:Float)throws{
        let session=try NP1160NativeAudioSession(music:music,effects:effects);core=session
        #if targetEnvironment(simulator)
        let test=ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_MISSION"] != nil || ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_MENU"]=="1" || ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_ORBIT"]=="1" || ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_NEW_GAME"]=="1"
        let deferred=UIDevice.current.userInterfaceIdiom == .phone && !test
        #else
        let deferred=UIDevice.current.userInterfaceIdiom == .phone
        #endif
        phoneDeferred=deferred
        if deferred{try session.control(.phoneDeferred)}
        let capacity=Self.capacity
        let buf=UnsafeMutablePointer<Int16>.allocate(capacity:capacity*2);scratch=buf
        guard let format=AVAudioFormat(commonFormat:.pcmFormatFloat32,sampleRate:44100,channels:2,interleaved:false)else{buf.deallocate();throw Failure.format}
        node=AVAudioSourceNode(format:format){silence,_,frameCount,list in
            let out=UnsafeMutableAudioBufferListPointer(list),frames=Int(frameCount)
            guard out.count==2,let lp=out[0].mData?.assumingMemoryBound(to:Float.self),let rp=out[1].mData?.assumingMemoryBound(to:Float.self)else{silence.pointee=true;return kAudio_ParamError}
            var offset=0,audible=false
            while offset<frames{
                let n=min(capacity,frames-offset),got=max(0,Int(session.pull(buf,frames:Int32(n))))
                if got>0{audible=true}
                for i in 0..<n{lp[offset+i]=i<got ? Float(buf[2*i])/32768:0;rp[offset+i]=i<got ? Float(buf[2*i+1])/32768:0}
                offset+=n
            }
            silence.pointee=ObjCBool(!audible);return noErr
        }
        engine.attach(node);engine.connect(node,to:engine.mainMixerNode,format:format)
    }
    func start()throws{
        let a=AVAudioSession.sharedInstance();try a.setCategory(.playback,mode:.default);try a.setActive(true)
        if !engine.isRunning{engine.prepare();try engine.start()}
    }
    func suspend()throws{try core.control(.suspend);engine.pause()}
    func resume()throws{try start();try core.control(.resume)}
    deinit{engine.stop();engine.detach(node);scratch.deallocate()}
}
#endif
