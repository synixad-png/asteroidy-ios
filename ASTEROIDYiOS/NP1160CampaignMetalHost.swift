#if NP1160_NATIVE_CORE
import SwiftUI
import MetalKit
import NP1160Core

/// Native renderer ownership at a mission boundary. One persistent queue and
/// upload arena. Presentation-only draws, no physics timer here.
struct NP1160CampaignMetalHost:UIViewRepresentable{
    let driver:NP1160FrameDriver
    let route:NP1160CampaignRoute
    // DEV/cutscene preview keeps its own existing native clock.
    var pulse:(NP1160CampaignRoute.Key,Double)->Void = {_,_ in}
    let ready:(NP1160CampaignRoute.Key)->Void
    let presented:()->Void
    let displayed:(Double)->Void
    let failed:(String)->Void
    var orbitNavigation:((NP1160OrbitNavigationFrame)->Void)?=nil
    var serviceReady:(NP1160CampaignRoute.Key,Int)->Void = {_,_ in}
    var serviceSerial=0
    var suspended=false
    func makeCoordinator()->Coordinator{Coordinator(driver:driver,pulse:pulse,ready:ready,presented:presented,displayed:displayed,failed:failed,navigation:orbitNavigation,serviceReady:serviceReady)}
    func makeUIView(context:Context)->MTKView{
        let v=MTKView(frame:.zero,device:MTLCreateSystemDefaultDevice())
        v.colorPixelFormat = .bgra8Unorm;v.depthStencilPixelFormat = .depth32Float
        v.framebufferOnly=true;v.autoResizeDrawable=false;v.isOpaque=true;v.backgroundColor = .black
        v.clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:1);v.preferredFramesPerSecond=60
        context.coordinator.configure(v,route:route);v.isPaused=suspended;return v
    }
    func updateUIView(_ uiView:MTKView,context:Context){context.coordinator.update(route:route,suspended:suspended,serial:serviceSerial,view:uiView)
        let only = !driver.core.photoActive
        if uiView.framebufferOnly != only{uiView.framebufferOnly=only}
    }
    static func dismantleUIView(_ uiView:MTKView,coordinator:Coordinator){uiView.isPaused=true;uiView.delegate=nil;coordinator.stop()}
    final class Coordinator:NSObject,MTKViewDelegate{
        private let driver:NP1160FrameDriver, pulse:(NP1160CampaignRoute.Key,Double)->Void, ready:(NP1160CampaignRoute.Key)->Void, presented:()->Void,displayed:(Double)->Void,failed:(String)->Void
        var route:NP1160CampaignRoute?
        private var q:MTLCommandQueue?,arena:CarbonisFXStreamingBuffers568?,pass:NP1160CombatPass?
        private let navigation:((NP1160OrbitNavigationFrame)->Void)?
        private let serviceReady:(NP1160CampaignRoute.Key,Int)->Void
        private var serviceSerial = -1
        private var key:NP1160CampaignRoute.Key?,announced=false,serviceAnnounced=false,stopped=false
        private var arrival:NP1160MissionArrivalMetal?,orbit:NP1160OrbitMetal?
        init(driver:NP1160FrameDriver,pulse:@escaping(NP1160CampaignRoute.Key,Double)->Void,ready:@escaping(NP1160CampaignRoute.Key)->Void,presented:@escaping()->Void,displayed:@escaping(Double)->Void,failed:@escaping(String)->Void,navigation:((NP1160OrbitNavigationFrame)->Void)?,serviceReady:@escaping(NP1160CampaignRoute.Key,Int)->Void){
            self.driver=driver;self.pulse=pulse;self.ready=ready;self.presented=presented;self.displayed=displayed;self.failed=failed;self.navigation=navigation;self.serviceReady=serviceReady
        }
        func configure(_ view:MTKView,route:NP1160CampaignRoute){
            self.route=route
            guard let d=view.device,let q=d.makeCommandQueue()else{failed("Metal device unavailable");return}
            self.q=q;arena=CarbonisFXStreamingBuffers568(device:d);view.delegate=self
            let tap=UITapGestureRecognizer(target:self,action:#selector(finaleTap(_:)));tap.cancelsTouchesInView=false;view.addGestureRecognizer(tap)
        }
        func update(route next:NP1160CampaignRoute,suspended:Bool,serial:Int,view:MTKView){
            if route?.key != next.key{announced=false;serviceAnnounced=false}
            if serviceSerial != serial{serviceSerial=serial;serviceAnnounced=false}
            route=next
            let pause=suspended || (next.key.kind == .service && serviceAnnounced)
            if view.isPaused != pause{view.isPaused=pause}
        }
        func stop(){stopped=true;pass=nil;arrival=nil;orbit=nil;arena=nil}
        @objc private func finaleTap(_ g:UITapGestureRecognizer){guard let v=g.view else{return};pass?.finaleTap(g.location(in:v),size:v.bounds.size)}
        func mtkView(_ view:MTKView,drawableSizeWillChange size:CGSize){}
        func draw(in view:MTKView){
            // MTKView UIKit display link is main-thread owned; all game access
            // also stays on main. Do not start a parallel simulation on a GPU callback.
            guard Thread.isMainThread,!stopped,!view.isPaused,let route,let d=view.device,let q,let arena else{return}
            // Use one display-aligned simulation pulse before sampling the snapshot.
            // Timer handles menus/loading and takes over only if draws cease.
            if route.key.kind != .service{pulse(route.key,ProcessInfo.processInfo.systemUptime)}
            do{
                let resolution=Int(try driver.core.settings(.choice,id:0))
                let pixels=NP1160DrawableResolution.pixels(width:Double(view.bounds.width),height:Double(view.bounds.height),scale:Double(view.contentScaleFactor),choice:resolution)
                guard pixels.0>0,pixels.1>0 else{return}
                let drawableSize=CGSize(width:pixels.0,height:pixels.1)
                if view.drawableSize != drawableSize{view.drawableSize=drawableSize}
                let live=try driver.core.campaignRoute()
                guard live.key==route.key,(live.key.kind == .combat || live.key.kind == .arrival || live.key.kind == .orbit || live.key.kind == .service) else{return}
                if live.key.kind == .service{
                    guard try driver.core.transitionPolicy().eligible else{return}
                }
                // Service and the following tunnel use the exact boss
                // renderer resource key, not the SwiftUI menu's route key.
                let resourceKey:NP1160CampaignRoute.Key=live.key.kind == .service ? .init(kind:.combat,level:live.level,ship:live.ship):live.key
                if key != resourceKey{
                    pass=nil;arrival=nil;orbit=nil;key=resourceKey;announced=false;serviceAnnounced=false
                    if resourceKey.kind == .arrival{arrival=try NP1160MissionArrivalMetal(device:d,queue:q,mission:live.level,ship:live.ship)}else if resourceKey.kind == .orbit{orbit=try NP1160OrbitMetal(device:d,queue:q,driver:driver,ship:live.ship)}else{
                    pass=try NP1160CombatPass(device:d,queue:q,driver:driver,input:{NPFrameInput()},status:{[weak self] s in
                        if s.contains("stopped:") || s.contains("failed:"){self?.failed(s)}
                    })}
                }
                if live.key.kind == .service{
                    if !serviceAnnounced,let pass,try pass.prepareServiceTransition(){
                        serviceAnnounced=true;view.isPaused=true
                        let k=live.key,serial=serviceSerial
                        DispatchQueue.main.async{[weak self] in
                            guard let self,!self.stopped,self.route?.key==k,self.serviceSerial==serial else{return}
                            self.serviceReady(k,serial)
                        }
                    }
                    return
                }
                if let arrival{let k=live.key;_ = try arrival.draw(in:view,core:driver.core,arena:arena,finished:{[weak self] result in
                    guard let self,!self.stopped,self.key==k else{return}
                    switch result{case .success:if !self.announced{self.announced=true;self.ready(k)}
                    case .failure(let e):self.stopped=true;self.failed(String(describing:e))}
                },displayed:{[weak self] t in guard let self,!self.stopped,self.key==k else{return};self.displayed(t);self.presented()});return}
                if let orbit{let k=live.key;_ = try orbit.draw(in:view,arena:arena,finished:{[weak self] result in
                    guard let self,!self.stopped,self.key==k else{return}
                    switch result{case .success:if !self.announced{self.announced=true;self.ready(k)}
                    case .failure(let e):self.stopped=true;self.failed(String(describing:e))}
                },displayed:{[weak self] t in guard let self,!self.stopped,self.key==k else{return};self.displayed(t);self.presented()},navigation:{[weak self] frame in
                    DispatchQueue.main.async{[weak self] in guard let self,!self.stopped,self.key==k else{return};self.navigation?(frame)}
                });return}
                guard let pass,try pass.isReady() else{return};let k=live.key
                if pass.draw(in:view,arena:arena,presentationOnly:true,displayed:{[weak self] t in guard let self,!self.stopped,self.key==k else{return};self.displayed(t);self.presented()}){
                    if !announced{announced=true;let k=live.key;DispatchQueue.main.async{[weak self] in self?.ready(k)}}
                }
            }catch{stopped=true;let s=String(describing:error);DispatchQueue.main.async{[weak self] in self?.failed(s)}}
        }
    }
}
#endif


