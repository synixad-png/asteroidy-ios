#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import MetalKit
import QuartzCore
import GameController
import OSLog
/// Source startup (SPACE LAB + Solar Flare) attached to the existing native
/// iOS renderer infrastructure, not an old v568 splash. The campaign host
/// transfers the same audio engine and does not recreate music after the intro.
struct NP1160NativeStartupHost:UIViewRepresentable{
    let audio:NP1160NativeAudioEngine
    let core:NP1160NativeSession
    let completed:()->Void
    let failed:(String)->Void
    func makeCoordinator()->Coordinator{Coordinator(audio:audio,core:core,completed:completed,failed:failed)}
    func makeUIView(context:Context)->MTKView{
        let view=MTKView(frame:.zero,device:MTLCreateSystemDefaultDevice())
        view.colorPixelFormat = .bgra8Unorm;view.framebufferOnly=false;view.preferredFramesPerSecond=60
        view.isPaused=false;view.enableSetNeedsDisplay=false;view.clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:1)
        context.coordinator.configure(view);return view
    }
    func updateUIView(_ uiView:MTKView,context:Context){}
    static func dismantleUIView(_ uiView:MTKView,coordinator:Coordinator){uiView.isPaused=true;uiView.delegate=nil;coordinator.stop()}
    final class Coordinator:NSObject,MTKViewDelegate,UIGestureRecognizerDelegate{
        private let core:NP1160NativeSession
        private let audio:NP1160NativeAudioEngine,completed:()->Void,failed:(String)->Void
        private let lock=NSLock()
        private var material=NP1160StaticGLBMetal.SourceMaterialSettings()
        private var queue:MTLCommandQueue?,startup:NP1160StartupMetal?,film:NP1160FilmStartupOwner?,prepareError:String?
        private var lastLoggedWork:Int32 = -1
        private var preparing=false,stopped=false,filmAudioReady=false,filmStarted=false,filmDone=false,finished=false
        private var clock:Double?,frame:NP1160NativeStartupSequence.Frame?,actions:Int32=0
        private var x=0.0,y=0.0,scroll=0.0,oldAccept=false,oldEscort=false
        init(audio:NP1160NativeAudioEngine,core:NP1160NativeSession,completed:@escaping()->Void,failed:@escaping(String)->Void){self.audio=audio;self.core=core;self.completed=completed;self.failed=failed}
        func configure(_ view:MTKView){
            do{
                material=try NP1160StaticGLBMetal.SourceMaterialSettings(core:core)
                guard let device=view.device,let q=device.makeCommandQueue()else{throw NP1160SolarFilmMetal.Failure.metal("startup device")}
                queue=q;startup=try NP1160StartupMetal(device:device,queue:q)
                try audio.core.control(.prepare);try audio.start()
                view.delegate=self
                let pan=UIPanGestureRecognizer(target:self,action:#selector(pan(_:)));pan.minimumNumberOfTouches=1;pan.maximumNumberOfTouches=1;pan.delegate=self;view.addGestureRecognizer(pan)
                let tap=UITapGestureRecognizer(target:self,action:#selector(tap(_:)));tap.require(toFail:pan);view.addGestureRecognizer(tap)
                let pinch=UIPinchGestureRecognizer(target:self,action:#selector(pinch(_:)));view.addGestureRecognizer(pinch)
            }catch{report(error)}
        }
        private func prepare(_ view:MTKView){
            guard !preparing,let device=view.device,let queue else{return};preparing=true
            let w=max(1,Int(view.drawableSize.width)),h=max(1,Int(view.drawableSize.height))
            NP1160FilmStartupOwner.beginPrepare(device:device,queue:queue,format:view.colorPixelFormat,width:w,height:h,material:material){[weak self] result in
                guard let self else{return}
                do{
                    let f=try result.get()
                    try self.audio.core.control(.prepareFilm)
                    self.lock.lock();self.film=f;self.filmAudioReady=true;self.lock.unlock()
                }catch{self.lock.lock();self.prepareError=String(describing:error);self.lock.unlock()}
            }
        }
        func stop(){stopped=true;try? audio.core.control(.endFilm)}
        private func report(_ e:Error){guard !finished else{return};finished=true;DispatchQueue.main.async{self.failed(String(describing:e))}}
        @objc private func pan(_ g:UIPanGestureRecognizer){
            guard let v=g.view,v.bounds.width>0,v.bounds.height>0 else{return};let p=g.location(in:v)
            x=Double(p.x/v.bounds.width);y=Double(p.y/v.bounds.height)
            if g.state == .began{actions |= 4}else if g.state == .changed{actions |= 8}else{actions |= 16}
        }
        @objc private func tap(_ g:UITapGestureRecognizer){
            guard let v=g.view,v.bounds.width>0,v.bounds.height>0,let frame else{return};let p=g.location(in:v)
            if frame.hit(x:Double(p.x/v.bounds.width*1280),y:Double(p.y/v.bounds.height*720)){actions |= 1}
        }
        @objc private func pinch(_ g:UIPinchGestureRecognizer){
            if g.state == .changed{scroll += Double(log(g.scale))*4;actions |= 32;g.scale=1}
        }
        func mtkView(_ view:MTKView,drawableSizeWillChange size:CGSize){}
        func draw(in view:MTKView){
            guard !stopped,!finished,let startup,let queue,let drawable=view.currentDrawable,let c=queue.makeCommandBuffer()else{return}
            lock.lock();let f=film,filmReady=filmAudioReady,error=prepareError;lock.unlock()
            if let error{report(NP1160SolarFilmMetal.Failure.metal(error));return}
            do{
                let state=try audio.core.state()
                if state.failed{throw NP1160NativeAudioSession.Failure.detail(audio.core.failureDescription())}
                #if targetEnvironment(simulator)
                let bucket=state.work/250
                if bucket != lastLoggedWork{lastLoggedWork=bucket;Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_AUDIO_WORK \(state.work,privacy:.public), effects=\(state.effects,privacy:.public)")}
                if state.ready && !preparing{Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_AUDIO_READY")}
                #endif
                if state.ready && !preparing{prepare(view)}
                let now=CACurrentMediaTime(),dt=clock.map{max(0,min(0.15,now-$0))} ?? 0;clock=now
                if let pad=GCController.current?.extendedGamepad{
                    let accept=pad.buttonA.isPressed || pad.buttonMenu.isPressed,escort=pad.leftShoulder.isPressed
                    if accept && !oldAccept{actions |= 1};if escort && !oldEscort{actions |= 2};oldAccept=accept;oldEscort=escort
                }else{oldAccept=false;oldEscort=false}
                if filmStarted{actions |= 64};if filmDone{actions |= 128}
                let r=try startup.sequence.frame(dt:dt,effects:state.effects,music:state.work,audio:state.ready,visual:f != nil && filmReady,film:f != nil && filmReady,actions:actions,x:x,y:y,scroll:scroll,width:drawable.texture.width,height:drawable.texture.height)
                frame=r;actions=0;scroll=0
                if r.stage==5{
                    finished=true;view.isPaused=true;try audio.core.control(.endFilm)
                    lock.lock();film=nil;lock.unlock()
                    // No new audio player: next campaign screen owns this same engine.
                    DispatchQueue.main.async{self.completed()};return
                }
                if r.stage==6{
                    guard let f else{throw NP1160SolarFilmMetal.Failure.source}
                    let seconds=filmStarted ? audio.core.filmSeconds:0
                    let done=try f.encode(c,drawable:drawable.texture,startup:startup,dt:dt,seconds:seconds,skip:r.rows[54]>0)
                    c.present(drawable);c.commit()
                    if !filmStarted{try audio.core.control(.startFilm);filmStarted=true}
                    if done{filmDone=true}
                }else{
                    try startup.render(c,drawable:drawable.texture,frame:r,effects:state.effects)
                    c.present(drawable);c.commit()
                }
            }catch{report(error)}
        }
    }
}
#endif
