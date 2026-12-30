#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import OSLog
import GameController
import NP1160Core

/// Transitional integration target, explicitly opt-in until Apple validation.
/// Native campaign, source settings, saved progress and audio are instantiated
/// once and never replaced when SwiftUI menus or a mission scene change.
final class NP1160CampaignOwner:ObservableObject{
    enum Page{case startup,home,newGame,atlas,store,settings,ranking,campaign,dev}
    private var devBack:Page = .home
    @Published var page:Page = .startup
    @Published private(set) var route:NP1160CampaignRoute?
    @Published private(set) var black:Float=0
    @Published private(set) var loaded=false
    @Published private(set) var introTime:Float=0
    @Published private(set) var musicPending=false
    @Published private(set) var musicProgress=0
    @Published private(set) var language:Int32=0
    @Published private(set) var summary=[Float]()
    @Published private(set) var summaryLabels=[String]()
    @Published private(set) var orbitRows=[Float]()
    @Published private(set) var orbitNavigation:NP1160OrbitNavigationFrame?
    func orbitNavigated(_ frame:NP1160OrbitNavigationFrame){
        if orbitNavigation != frame{orbitNavigation=frame}
        #if targetEnvironment(simulator)
        if !simulatorOrbitLogged,let a=frame.arrow{
            simulatorOrbitLogged=true
            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ORBIT_NAVIGATION target=\(a.mission,privacy:.public) x=\(a.x,privacy:.public) y=\(a.y,privacy:.public) visible=\(frame.markers.count,privacy:.public)")
        }
        #endif
    }
    @Published private(set) var jumpRows=[Float]()
    @Published private(set) var jumpLabels=[String]()
    @Published private(set) var wheelRows=[Float]()
    @Published private(set) var wheelLabels=[String]()
    @Published private(set) var hudRows=[Float]()
    @Published private(set) var hudLabels=[String]()
    @Published private(set) var hudRadarRows=[Float]()
    @Published var error:String?
    @Published var notice:String?
    var core:NP1160NativeSession?,driver:NP1160FrameDriver?,audio:NP1160NativeAudioEngine?
    var settingsBack:Page = .home
    private var rankingBack:Page = .home
    @Published private(set) var atlasFromRanking=false
    @Published private(set) var photoActive=false
    @Published private(set) var displayReading=""
    @Published private(set) var retroLines=false
    @Published private(set) var paletteIndex=0
    var paletteTint:Color{let q=NP1160PalettePolicy.color(paletteIndex);return Color(red:Double(q.x)/255,green:Double(q.y)/255,blue:Double(q.z)/255)}
    @Published private(set) var physicalPad=false
    @Published private(set) var serviceTunnelRequired=false
    @Published private(set) var serviceTunnelReady=false
    @Published private(set) var servicePreparationSerial=0
    @Published private(set) var serviceReadySerial:Int?
    private var serviceGeneration:Int32?
    private var meter=NP1160PresentationMeter()
    private var renderClock=NP1160RenderClock()
    private var summaryTouch=NP1160SummaryTouch()
    private var showCounter=true
    private var lastVerifiedKey:NP1160CampaignRoute.Key?
    #if targetEnvironment(simulator)
    private var simulatorNativeTicks=0
    private var simulatorOrbitLogged=false
    private var simulatorSummaryPilot:NP1160SummaryTestPilot?
    private var hostProfileAt=0.0,hostProfilePair=0
    private static let hostProfileRequested=ProcessInfo.processInfo.environment["NP1160_TEST_HOST_PROFILE"]=="1"
    #endif
    private var readyKey:NP1160CampaignRoute.Key?,presented=false,active=true,exitRequested=false
    private var oldPad:UInt32=0
    private var oldKeyboard:Int32=0
    private var keyboardWasActive=false
    private(set) var touch=NPFrameInput()
    func begin(){
        guard core==nil else{return}
        do{
            let c:NP1160NativeSession
            #if targetEnvironment(simulator)
            // CI screenshot mode selects the real current native mission, not
            // the old incomplete preview. Device IPA has no screenshot path.
            let captureMission=ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_MISSION"].flatMap{Int32($0)}
            if let m=captureMission,(1...25).contains(m){
                let summaryTest=ProcessInfo.processInfo.environment["NP1160_TEST_SUMMARY_TOUCH"]=="1"
                let liveDevService=ProcessInfo.processInfo.environment["NP1160_TEST_CAMPAIGN_DEV_SERVICE"]=="1"
                let stressTest=ProcessInfo.processInfo.environment["NP1160_TEST_COMBAT_STRESS"]=="1"
                if summaryTest || stressTest{simulatorSummaryPilot=NP1160SummaryTestPilot(stress:stressTest && !summaryTest)}
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_DIAGNOSTIC_CORE_BEGIN mission=\(m,privacy:.public)")
                if liveDevService {
                    // Same campaign constructor and source DEV commands as the device.
                    // No injected boss victory, currency or service state.
                    c=try NP1160NativeSession(campaignSeed:1160,ship:1,difficulty:0)
                    var f=try c.devFrame(seconds:0,action:1)
                    guard f[0]>0 else{throw NP1160NativeSession.Failure.command(-1)}
                    for _ in 0..<25 where Int(f[7]) != Int(m){f=try c.devFrame(seconds:0,action:3,key:39)}
                    guard Int(f[7])==Int(m),Int(f[6])==0 else{throw NP1160NativeSession.Failure.command(-2)}
                    for _ in 0..<12 where Int(f[3]) != 7{f=try c.devFrame(seconds:0,action:3,key:40)}
                    guard Int(f[3])==7 else{throw NP1160NativeSession.Failure.command(-3)}
                    f=try c.devFrame(seconds:0,action:3,key:13)
                    guard f[4]>0,f[10]>0 else{throw NP1160NativeSession.Failure.command(-4)}
                    Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_CAMPAIGN_DEV_SERVICE_START mission=\(m,privacy:.public)")
                }else{c=try NP1160NativeSession(seed:1160,mission:m,difficulty:summaryTest ? 0:1)}
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_DIAGNOSTIC_CORE_READY mission=\(m,privacy:.public)")
            }
            else{c=try NP1160NativeSession(campaignSeed:655,ship:1,difficulty:1)}
            #else
            c=try NP1160NativeSession(campaignSeed:Int32.random(in:1...Int32.max),ship:1,difficulty:1)
            #endif
            _=try c.settings(.load)
            #if targetEnvironment(simulator)
            if ProcessInfo.processInfo.environment["NP1160_TEST_CAMPAIGN_DEV_SERVICE"]=="1"{_=try c.language(1)}
            #endif
            let a=try NP1160NativeAudioEngine(music:0.8,effects:1)
            core=c;driver=NP1160FrameDriver(core:c);audio=a
            try a.core.update(core:c,presented:false)
            route=try c.campaignRoute()
            #if targetEnvironment(simulator)
            if let captureMission,(1...25).contains(captureMission){page = .campaign;touch.move_x=0.45;touch.aim_x=0.7;touch.aim_y=0.4;touch.flags=1|8}
            else if ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_ORBIT"]=="1"{
                guard try c.command(.startFresh) else{throw NP1160NativeSession.Failure.command(-1)}
                route=try c.campaignRoute();page = .campaign
            }else if ProcessInfo.processInfo.environment["NP1160_TEST_DEV_TOUCH"]=="1"{page = .home}else if ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_MENU"]=="1"{page = .home}else if ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_NEW_GAME"]=="1"{page = .newGame}else if (ProcessInfo.processInfo.environment["NP1160_TEST_NIGHT_TRACE"]=="1" || ProcessInfo.processInfo.environment["NP1160_TEST_ALL_MUSIC"]=="1"){
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_MUSIC_SETTINGS_BEGIN");try a.core.control(.prepare);try a.start();page = .settings;Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_MUSIC_SETTINGS_READY")
            }
            #endif
        }catch{fail(String(describing:error))}
    }
    func fail(_ message:String){
        guard error==nil else{return}
        let build=Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        let r=route.map{"mission \($0.level), route \($0.key.kind)"} ?? "no active mission"
        let report="NP1160 build \(build), \(UIDevice.current.model), iOS \(UIDevice.current.systemVersion), page \(page), \(r)\n\(message)"
        Logger(subsystem:"com.synixad.nebulance",category:"integration").error("\(report,privacy:.public)")
        error=report;release();driver?.resetClock()
    }
    func startDone(){page = .home;driver?.resetClock()}
    private func local(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{
        let lang=(try? core?.language()) ?? 0;return [en,pl,de,ru][Int(max(0,min(3,lang)))]
    }
    func openDev(){guard let c=core else{return};do{let f=try c.devFrame(seconds:ProcessInfo.processInfo.systemUptime,action:1);if f[0]>0{devBack=page;page = .dev;release();driver?.resetClock()}}catch{fail(String(describing:error))}}
    func devDone(_ launched:Bool){if launched{enterCampaign()}else{page=devBack;readyKey=nil;lastVerifiedKey=nil;loaded=false;presented=false;release();driver?.resetClock();do{try refresh()}catch{fail(String(describing:error))}}}
    func choose(_ id:Int){
        guard let c=core else{return}
        do{
            switch id{
            case 0:page = .newGame
            case 7:if try c.command(.continueSaved){enterCampaign()}else{notice=local("No valid save","Brak prawidłowego zapisu","Kein gültiger Spielstand","Нет сохранения")}
            case 9:page = .store
            case 1:settingsBack = .home;page = .settings
            case 13:atlasFromRanking=false;page = .atlas
            case 5:let ok=try c.command(.save);notice=ok ? local("Game saved","Zapisano grę","Gespeichert","Игра сохранена"):local("No active game","Brak aktywnej gry","Kein aktives Spiel","Нет активной игры")
            case 3:notice=local("Use the iOS Home gesture","Użyj gestu ekranu początkowego iOS","iOS-Home-Geste verwenden","Используйте жест «Домой»")
            default:notice=local("Not integrated in this test build","Jeszcze niepodłączone w wersji testowej","Im Testbuild noch nicht integriert","Не подключено в тестовой версии")
            }
            driver?.resetClock()
        }catch{fail(String(describing:error))}
    }
    func enterCampaign(){musicPending=audio?.phoneDeferred ?? false;page = .campaign;readyKey=nil;lastVerifiedKey=nil;loaded=false;release();driver?.resetClock()}
    func home(){musicPending=false;page = .home;exitRequested=false;release();readyKey=nil;loaded=false;driver?.resetClock()}
    func settings(){settingsBack = .campaign;page = .settings;release();driver?.resetClock()}
    func settingsDone(){page=settingsBack;driver?.resetClock()}
    func ranking(){rankingBack=page;page = .ranking;release();driver?.resetClock()}
    func rankingDone(){atlasFromRanking=rankingBack == .atlas;page=rankingBack;release();driver?.resetClock()}
    func closePhoto(){
        do{_ = try core?.photoCommand(2);photoActive=false;driver?.resetClock()}catch{fail(String(describing:error))}
    }
    func pauseChoice(_ id:Int,failed:Bool){
        guard let c=core else{return}
        do{
            switch id{
            case 0:
                if failed{if try c.retryFailure(){enterCampaign()}}
                else{_ = try c.command(.resume)}
            case 6:if !failed{settings()}
            case 5:if failed{ranking()}
            case 9:
                if !failed{let opened=try c.photoCommand(1);if opened{photoActive=true;release();driver?.resetClock()}}
            case 1,2:
                if try c.leaveCampaign(){exitRequested=true}
                if id==2{notice=local("Use the iOS Home gesture to close the game.","Użyj gestu ekranu początkowego iOS, aby zamknąć grę.","Verwenden Sie die iOS-Home-Geste zum Schließen.","Для выхода используйте жест «Домой».")}
            default:break
            }
            try refresh()
        }catch{fail(String(describing:error))}
    }
    func rendererReady(_ key:NP1160CampaignRoute.Key){
        guard route?.key==key else{return}
        #if targetEnvironment(simulator)
        if readyKey != key{Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_RENDERER_READY \(String(describing:key),privacy:.public)")}
        #endif
        readyKey=key;loaded=true;renderClock.reset();driver?.resetClock()
    }
    func rendererPresented(){
        #if targetEnvironment(simulator)
        if lastVerifiedKey != route?.key{lastVerifiedKey=route?.key;Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_RENDER_PRESENTED mission=\(self.route?.level ?? -1,privacy:.public) route=\(String(describing:self.route?.key.kind),privacy:.public)")}
        #endif
        presented=true
    }
    func rendererDisplayed(_ t:Double){guard page == .campaign,showCounter,!photoActive else{return};if let sample=meter.record(t){
        displayReading=sample
        NP1160CombatPerformanceMeter.remember("PRESENT mission=\(route?.level ?? -1) "+sample)
    }}
    // One structural Metal host for the campaign. Do not dispose the
    // bound source transition when the opaque service, music or settings
    // screen temporarily covers it.
    var keepCampaignRenderer:Bool{
        let inCampaign=page == .campaign || page == .settings && settingsBack == .campaign
            || page == .dev && devBack == .campaign || page == .ranking && rankingBack == .campaign
        guard inCampaign,let route else{return false}
        let kind=route.key.kind
        return kind == .combat || kind == .arrival || kind == .orbit || (kind == .service && serviceTunnelRequired)
    }
    func requestServicePreparation()->Int{
        do{try refresh()}catch{fail(String(describing:error));return -1}
        guard route?.key.kind == .service,serviceTunnelRequired else{return -1}
        // A press is a new transaction, even if a cached tunnel had been
        // announced previously. Revalidate the actual source-world binding.
        serviceTunnelReady=false;serviceReadySerial=nil;servicePreparationSerial &+= 1
        return servicePreparationSerial
    }
    func servicePrepared(_ key:NP1160CampaignRoute.Key,_ serial:Int){
        guard route?.key==key,serviceTunnelRequired,servicePreparationSerial==serial,!serviceTunnelReady else{return}
        serviceReadySerial=serial;serviceTunnelReady=true
        #if targetEnvironment(simulator)
        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_SERVICE_TUNNEL_READY mission=\(key.level,privacy:.public)")
        #endif
    }
    func serviceChanged(){do{try refresh()}catch{fail(String(describing:error))}}
    private var renderClockActive:Bool{
        guard page == .campaign,loaded,!musicPending,let kind=route?.key.kind else{return false}
        return kind == .combat || kind == .arrival || kind == .orbit
    }
    func renderPulse(_ key:NP1160CampaignRoute.Key,_ now:Double){
        guard renderClockActive,route?.key==key else{return}
        renderClock.recordRender(now)
        pulse(now)
    }
    func timerPulse(_ now:Double){
        if renderClock.shouldUseTimer(at:now,renderActive:renderClockActive){pulse(now)}
        if !displayReading.isEmpty && displayReading != "— FPS" && meter.isStale(at:now){displayReading="— FPS"}
    }
    private func refreshDisplay()throws{
        guard let c=core else{return};let next=try c.settings(.raw,id:6)==1,retro=try c.settings(.raw,id:5)==1
        if showCounter != next{showCounter=next;meter.reset();displayReading=""}
        if retroLines != retro{retroLines=retro}
    }
    func release(){touch=NPFrameInput();oldPad=0;oldKeyboard=0;keyboardWasActive=false;SourceHardwareInput586.shared.clearKeyboard()}
    func moveTouch(_ v:Vec2,aim:Bool){
        if aim{
            touch.aim_x=v.x;touch.aim_y=v.y
            if v.x != 0 || v.y != 0{touch.flags |= 8}else{touch.flags &= ~8}
        }else{touch.move_x=v.x;touch.move_y=v.y}
    }
    func hold(_ bit:Int32,_ active:Bool){if active{touch.flags |= bit}else{touch.flags &= ~bit}}
    func confirmSummary(){
        let active=page == .campaign && route?.summary==true && !summary.isEmpty
        let blocked = route?.paused==true || route?.lost==true || route?.busy==true
        #if targetEnvironment(simulator)
        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_SUMMARY_TOUCH_REQUEST active=\(active,privacy:.public) blocked=\(blocked,privacy:.public) armed=\(self.summary.count>3 && self.summary[3]>0,privacy:.public)")
        #endif
        summaryTouch.request(active:active,blocked:blocked)
    }
    func command(_ action:NP1160NativeSession.CampaignAction,value:Int32=0){
        guard let c=core else{return}
        do{let accepted=try c.command(action,value:value);if action == .returnMenu && accepted{exitRequested=true};try refresh()}catch{fail(String(describing:error))}
    }
    private func pad(_ controller:GCController?,player:Int32=0)throws->(NPFrameInput,UInt32){
        guard controller?.extendedGamepad != nil,let core else{return (NPFrameInput(),0)}
        let state=SourceHardwareInput586.devicePad(controller)
        return try core.physicalPad(player:player,buttons:state.0,axes:state.1)
    }
    private func refresh()throws{
        guard let c=core else{return}
        let r=try c.campaignRoute(),state=try c.campaignState();try refreshDisplay()
        if photoActive && !r.paused{closePhoto()}
        let tint=try c.palette(for:r);if paletteIndex != tint{paletteIndex=tint}
        if (route?.paused==true || route?.lost==true) && !r.paused && !r.lost{_ = try c.pauseFrame(seconds:ProcessInfo.processInfo.systemUptime)}
        if page == .campaign,let audio{
            let pending = !(try audio.core.prepareRoute(core:c))
            if pending != musicPending{musicPending=pending;musicProgress=0;if pending{readyKey=nil;loaded=false;driver?.resetClock()}}
            if pending{let progress=Int(max(0,min(999,try audio.core.state().work)))/10;if progress != musicProgress{musicProgress=progress}}
        }else if musicPending{musicPending=false}
        let policy:NP1160NativeSession.TransitionPolicy?=r.key.kind == .service ? try c.transitionPolicy() : nil
        let needsTunnel=policy?.eligible==true
        let generation=needsTunnel ? policy?.generation:nil
        if needsTunnel != serviceTunnelRequired || route?.key != r.key || generation != serviceGeneration{
            serviceTunnelReady=false;serviceReadySerial=nil;servicePreparationSerial &+= 1;serviceGeneration=generation
        }
        if needsTunnel != serviceTunnelRequired{serviceTunnelRequired=needsTunnel}
        #if targetEnvironment(simulator)
        if route?.key.kind == .service,r.scene == .tunnel{Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_SERVICE_TUNNEL_NATIVE_ENTERED mission=\(r.level,privacy:.public)")}
        #endif
        if route?.key != r.key{release();readyKey=nil;loaded=false;presented=false;meter.reset();renderClock.reset();displayReading="";driver?.resetClock()}
        if route != r{route=r}
        if black != state.scene_black{black=state.scene_black}
        if introTime != state.intro_time{introTime=state.intro_time}
        let lang=try c.language();let languageChanged=language != lang;if languageChanged{language=lang}
        if r.key.kind == .orbit{orbitRows=try c.orbitUIFrame()}else if !orbitRows.isEmpty{orbitRows=[];orbitNavigation=nil}
        if state.wheel_open != 0{
            let next=try c.wheelUIFrame(),changed=wheelRows.count != next.count || (wheelRows.count>6 && (wheelRows[2] != next[2] || wheelRows[3] != next[3] || wheelRows[4] != next[4] || wheelRows[5] != next[5] || wheelRows[6] != next[6]))
            wheelRows=next
            if changed || wheelLabels.isEmpty || languageChanged{wheelLabels=try (0..<21).map{try c.wheelUIText(Int32($0))}}
        }else if !wheelRows.isEmpty{wheelRows=[];wheelLabels=[]}

        if r.key.kind == .jump{
            let next=try c.jumpUIFrame()
            let changed=jumpRows.count != next.count || (jumpRows.count>5 && (jumpRows[2] != next[2] || jumpRows[4] != next[4] || jumpRows[5] != next[5]))
            jumpRows=next
            if changed || jumpLabels.isEmpty || languageChanged{jumpLabels=try (0..<20).map{try c.jumpUIText(Int32($0))}}
        }else if !jumpRows.isEmpty{jumpRows=[];jumpLabels=[]}


        if r.summary && !r.paused{
            let v=try c.summaryUIFrame()
            if v[0]>0{
                if summary != v{summary=v}
                let labels=try (0..<19).map{try c.summaryUIText(Int32($0))}
                if summaryLabels != labels{summaryLabels=labels}
            }else if !summary.isEmpty{summary=[];summaryLabels=[];summaryTouch.cancel()}
        }else{summaryTouch.cancel();if !summary.isEmpty{summary=[];summaryLabels=[]}}
        if page == .campaign && r.mode == .menu && !r.busy{home()}
        if try c.takeFinaleNew(){page = .newGame}
    }
    func pulse(_ now:Double){
        guard active,error==nil,page != .startup,let c=core,let d=driver,let a=audio else{return}
        #if targetEnvironment(simulator)
        var hostSample:NP1160HostPhaseSample?
        if Self.hostProfileRequested,page == .campaign,loaded,let route,route.key.kind == .combat,!route.summary,!route.paused,!route.busy,!route.lost,!musicPending,now-hostProfileAt>=2,
           simulatorSummaryPilot == nil || simulatorSummaryPilot?.stressReady == true{
            hostProfileAt=now;hostProfilePair+=1
            hostSample=NP1160HostPhaseSample(mission:route.level,pair:hostProfilePair)
        }
        defer{hostSample?.finish()}
        #endif
        do{
            try refresh()
            #if targetEnvironment(simulator)
            hostSample?.mark("refresh_before")
            #endif
            guard let r=route else{return}
            if musicPending{d.resetClock();return}
            let controllers=GCController.controllers()
            #if targetEnvironment(simulator)
            let forceTouch=ProcessInfo.processInfo.environment["NP1160_TEST_TOUCH_LAYOUT"]=="1"
            let attached = !forceTouch && controllers.first?.extendedGamepad != nil
            #else
            let attached=controllers.first?.extendedGamepad != nil
            #endif
            if physicalPad != attached{physicalPad=attached;release()}
            let (p,b)=try pad(attached ? controllers.first:nil)
            let edge=b & ~oldPad;oldPad=b
            var primary=touch
            if attached{primary=p}
            if page == .campaign{
                let keys=SourceHardwareInput586.shared.keyboardKeys1160()
                if !keys.isEmpty || keyboardWasActive{
                    let (keyInput,held)=try c.keyboard(keys),edges=held & ~oldKeyboard
                    oldKeyboard=held;keyboardWasActive = !keys.isEmpty
                    if !attached{primary=keyInput}
                    if !r.busy && !r.lost{
                        if edges&2 != 0{_ = try c.command(r.paused ? .resume:.pause)}
                        else if !r.paused{
                            if edges&1 != 0{_ = try c.command(.useBomb)}
                            if edges&16 != 0 && r.trophy{_ = try c.command(.toggleTrophyView)}
                            if edges&8 != 0 && r.trophy{_ = try c.command(.skipCinematic)}
                            if edges&4 != 0 && (r.intro || r.bossArrival){_ = try c.command(.skipCinematic)}
                            if edges&4 != 0 && r.key.kind == .orbit{_ = try c.command(.confirmOrbit)}
                        }
                        try refresh()
                    }
                }
            }
            let secondary=r.coop && controllers.count>1 ? try pad(controllers[1],player:1).0:NPFrameInput()
            if edge != 0 && page == .campaign && !r.busy && !r.lost && !r.paused && r.key.kind != .service{
                let state=try c.campaignState()
                if edge&2 != 0 && state.wheel_open==0{_ = try c.command(r.paused ? .resume:.pause)}
                else if !r.paused && state.wheel_open==0 && readyKey == r.key{
                    if edge&1 != 0 && (r.intro || r.bossArrival){_ = try c.command(.skipCinematic)}
                    if edge&8 != 0 && r.trophy{_ = try c.command(.skipCinematic)}
                    if edge&16 != 0 && r.trophy{_ = try c.command(.toggleTrophyView)}
                    if edge&4 != 0 && r.key.kind == .combat{_ = try c.command(.useBomb)}
                    if edge&1 != 0 && r.key.kind == .orbit{_ = try c.command(.confirmOrbit)}
                    if edge&(32|64) != 0 && r.key.kind == .orbit{_ = try c.command(.cycleOrbit)}
                }
                try refresh()
            }
            guard let current=route else{return}
            #if targetEnvironment(simulator)
            if let pilot=simulatorSummaryPilot,!pilot.finished,!pilot.stressReady,readyKey==current.key && current.key.kind == .combat{
                try pilot.advance(core:c)
                d.resetClock()
                if pilot.finished || pilot.stressReady{release()}
                try refresh()
                return
            }
            #endif
            #if targetEnvironment(simulator)
            if let pilot=simulatorSummaryPilot,pilot.stressReady,!current.summary,!current.lost,readyKey==current.key,current.key.kind == .combat{
                primary=try pilot.stressInput(core:c)
            }
            #endif
            #if targetEnvironment(simulator)
            hostSample?.mark("input")
            #endif
            // Audio updates are centralized here. The real intro renderer
            // will acknowledge presented frames (not a synthetic clock).
            if page != .settings{try a.core.update(core:c,presented:presented,revision:current.uiRevision);presented=false}
            #if targetEnvironment(simulator)
            hostSample?.mark("audio")
            #endif
            let overlay=page != .campaign
            if (current.canAdvance(ready:readyKey,active:active,menuOverlay:overlay) || (exitRequested && current.busy)) && page != .settings {
                let key=current.key,mode=current.mode
                let block=overlay || current.busy || current.paused || current.key.kind == .service
                let tap=summaryTouch.wantsFire(active:current.summary,blocked:block)
                // Source PC summary confirmation is the normal fire flag
                // (Stage70CampaignPilot.cs), not NextMission/ContinueShop.
                if tap{primary=NPFrameInput();primary.flags=1}
                let advanced=try d.advance(at:now,primary:block ? NPFrameInput():primary,secondary:block ? NPFrameInput():secondary,uiBlocked:block,stopAfterTick:{
                    let next=try c.campaignRoute()
                    return next.key != key || next.mode != mode || (tap && !next.summary)
                })
                #if targetEnvironment(simulator)
                hostSample?.ticks=advanced;hostSample?.mark("native_step")
                #endif
                if tap{summaryTouch.consume(ticks:advanced)
                    #if targetEnvironment(simulator)
                    let after=try c.campaignRoute()
                    if advanced>0 && !after.summary{
                        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_SUMMARY_TOUCH_NATIVE_ADVANCED")
                    }
                    #endif
                }
                #if targetEnvironment(simulator)
                if let pilot=simulatorSummaryPilot,pilot.stressReady,!current.summary,!current.lost,key.kind == .combat,!block{
                    try pilot.recordStressTicks(advanced,core:c)
                }
                if page == .campaign && key.kind == .combat && !block && simulatorNativeTicks<120{
                    simulatorNativeTicks+=advanced
                    if simulatorNativeTicks>=120{
                        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_MISSION_NATIVE_TICKS mission=\(current.level,privacy:.public) ticks=\(self.simulatorNativeTicks,privacy:.public)")
                        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_TOUCH_STATE attached=\(self.physicalPad,privacy:.public) loaded=\(self.loaded,privacy:.public) paused=\(current.paused,privacy:.public) summary=\(current.summary,privacy:.public)")
                        if ProcessInfo.processInfo.environment["NP1160_SCREENSHOT_MISSION"] != nil && (current.level==5 || current.level==21) {
                            let hud=try c.hudUIText(25)
                            let expected=current.level==5 ? "BACKGROUND SHIP":"BACKGROUND TRANSPORT"
                            guard hud.contains(expected) else {fail("Localised HUD mismatch: "+hud);return}
                            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_LOCALIZED_HUD_READY mission=\(current.level,privacy:.public) \(hud,privacy:.public)")
                        }
                    }
                }
                #else
                _=advanced
                #endif
                try refresh()
            }else{d.resetClock()}
            #if targetEnvironment(simulator)
            hostSample?.mark("refresh_after")
            #endif
            if page == .campaign && route?.key.kind == .combat{
                let next=try c.hudUIFrame(seconds:now)
                #if targetEnvironment(simulator)
                hostSample?.mark("hud_rows")
                let labels:[String]
                if let profile=hostSample,next[0]>0{
                    labels=try profile.compareLabels(rows:next,read:c.hudUIText)
                }else{labels=try NP1160HUDLabelPolicy.labels(next,read:c.hudUIText)}
                hostSample?.mark("hud_labels")
                #else
                let labels=try NP1160HUDLabelPolicy.labels(next,read:c.hudUIText)
                #endif
                if hudRows != next{hudRows=next}
                let radar=try c.hudRadar()
                #if targetEnvironment(simulator)
                hostSample?.mark("hud_radar")
                #endif
                if hudRadarRows != radar{hudRadarRows=radar};if hudLabels != labels{hudLabels=labels}
                #if targetEnvironment(simulator)
                hostSample?.mark("publish")
                #endif
            }else if !hudRows.isEmpty{hudRows=[];hudLabels=[];hudRadarRows=[]}

        }catch{fail(String(describing:error))}
    }
    func background(_ isActive:Bool){
        active=isActive;release();summaryTouch.cancel();meter.reset();renderClock.reset();displayReading="";driver?.resetClock()
        do{if isActive{try audio?.resume()}else{try audio?.suspend()}}catch{fail(String(describing:error))}
    }
}

#if targetEnvironment(simulator)
/// Opt-in, one active-combat sample every 2s; no device path. Native labels
/// are both read from exactly the same HUD snapshot on the main thread.
private final class NP1160HostPhaseSample{
    let mission:Int32,pair:Int
    var ticks=0
    private var stamp=ProcessInfo.processInfo.systemUptime
    private var phases=[(String,Double)]()
    private var extraBaseline=0.0
    init(mission:Int32,pair:Int){self.mission=mission;self.pair=pair}
    func mark(_ phase:String){
        let now=ProcessInfo.processInfo.systemUptime
        phases.append((phase,(now-stamp)*1000));stamp=now
    }
    func compareLabels(rows:[Float],read:(Int32)throws->String)throws->[String]{
        var full=[String](),candidate=[String](),baselineMS=0.0,candidateMS=0.0
        let mask=NP1160HUDLabelPolicy.mask(rows)
        func baseline()throws{
            let t=ProcessInfo.processInfo.systemUptime
            full=try (0..<33).map{try read(Int32($0))}
            baselineMS=(ProcessInfo.processInfo.systemUptime-t)*1000
        }
        func optimized()throws{
            let t=ProcessInfo.processInfo.systemUptime
            candidate=try NP1160HUDLabelPolicy.labels(rows,read:read)
            candidateMS=(ProcessInfo.processInfo.systemUptime-t)*1000
        }
        if pair%2==0{try baseline();try optimized()}else{try optimized();try baseline()}
        let exact=(0..<33).allSatisfy{mask & (UInt64(1)<<$0)==0 || full[$0]==candidate[$0]}
        guard exact else{throw NP1160NativeSession.Failure.command(-85)}
        extraBaseline=baselineMS
        Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("NP1160_HUD_LABEL_AB mission=\(self.mission,privacy:.public) pair=\(self.pair,privacy:.public) full_reads=33 candidate_reads=\(mask.nonzeroBitCount,privacy:.public) baseline_ms=\(baselineMS,privacy:.public) candidate_ms=\(candidateMS,privacy:.public) exact=1")
        return candidate
    }
    func finish(){
        let phasesText=phases.map{String(format:"%@=%.3f",$0.0,$0.1)}.joined(separator:",")
        Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("NP1160_HOST_PHASE mission=\(self.mission,privacy:.public) pair=\(self.pair,privacy:.public) ticks=\(self.ticks,privacy:.public) extra_baseline_ms=\(self.extraBaseline,privacy:.public) cpu_ms{\(phasesText,privacy:.public)}")
    }
}
#endif

struct NP1160CampaignHost:View{
    @Environment(\.scenePhase) private var lifecycle
    @StateObject private var owner=NP1160CampaignOwner()
    @State private var touchInsets=W3ScreenInsets568()
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    var body:some View{
        ZStack{
            Color.black
            if let core=owner.core,let audio=owner.audio,let driver=owner.driver{
                if owner.keepCampaignRenderer,let route=owner.route{
                    NP1160CampaignMetalHost(driver:driver,route:route,pulse:owner.renderPulse,ready:owner.rendererReady,presented:owner.rendererPresented,displayed:owner.rendererDisplayed,failed:owner.fail,orbitNavigation:owner.orbitNavigated,serviceReady:owner.servicePrepared,serviceSerial:owner.servicePreparationSerial,suspended:owner.page != .campaign || owner.musicPending)
                        .ignoresSafeArea().allowsHitTesting(owner.page == .campaign && !owner.musicPending && route.key.kind != .service)
                }
                switch owner.page{
                case .startup:NP1160NativeStartupHost(audio:audio,core:core,completed:owner.startDone,failed:owner.fail)
                case .home:NP1160HomeMenu(core:core,audio:audio,choose:owner.choose,failed:owner.fail,openDev:owner.openDev)
                case .dev:NP1160DevMenu(core:core,audio:audio,completed:owner.devDone,failed:owner.fail)
                case .newGame:NP1160NewGameMenu(core:core,audio:audio,completed:owner.enterCampaign,back:owner.home,failed:owner.fail)
                case .atlas:NP1160AtlasMenu(core:core,audio:audio,completed:owner.enterCampaign,back:owner.home,scores:owner.ranking,failed:owner.fail,resumeFromScores:owner.atlasFromRanking)
                case .store:NP1160EquipmentMenu(core:core,audio:audio,page:1,completed:owner.enterCampaign,back:owner.home,failed:owner.fail)
                case .settings:NP1160SettingsMenu(core:core,audio:audio,completed:owner.settingsDone,failed:owner.fail)
                case .ranking:NP1160RankingMenu(core:core,audio:audio,back:owner.rankingDone,failed:owner.fail)
                case .campaign:
                    if owner.musicPending{
                        VStack(spacing:18){
                            ProgressView(value:Double(owner.musicProgress),total:100).tint(.white).frame(width:240)
                            Text("\(owner.musicProgress)%").font(NP1160UIFont.size(1)).foregroundStyle(.white)
                            Text(["Preparing mission soundtrack…","Przygotowywanie muzyki misji…","Missionsmusik wird vorbereitet…","Подготовка музыки миссии…"][Int(max(0,min(3,owner.language)))]).font(NP1160UIFont.size(1)).foregroundStyle(.white)
                        }.frame(maxWidth:.infinity,maxHeight:.infinity).background(.black)
                    }else if let route=owner.route{
                        ZStack{
                            switch route.key.kind{
                            case .combat:
                                if !owner.loaded{ProgressView().tint(.white)}
                                if !owner.hudRows.isEmpty{NP1160CombatHUDOverlay(rows:owner.hudRows,labels:owner.hudLabels,radar:owner.hudRadarRows).colorMultiply(owner.paletteTint)}
                                if route.bossArrival || route.scene == .tunnel || route.trophy{NP1160CinematicHUD(core:core,skip:{owner.command(.skipCinematic)},paused:route.paused,failed:owner.fail).colorMultiply(owner.paletteTint)}
                                if !owner.summary.isEmpty{NP1160SummaryOverlay(r:owner.summary,labels:owner.summaryLabels,touchPrompt:owner.physicalPad ? nil:NP1160SummaryTouch.title(language:owner.language),confirm:owner.confirmSummary).colorMultiply(owner.paletteTint)}
                                if !owner.wheelRows.isEmpty{NP1160WheelOverlay(rows:owner.wheelRows,labels:owner.wheelLabels,failed:owner.fail).colorMultiply(owner.paletteTint)}

                                if !route.paused && !route.lost && owner.loaded && !owner.physicalPad && !route.summary && !route.finale{touchControls(route)}
                            case .orbit:
                                if !owner.loaded{ProgressView().tint(.white)}
                                else if !route.paused{
                                    if !owner.physicalPad{touchControls(route)}
                                    NP1160OrbitHUD(rows:owner.orbitRows,language:Int(owner.language),navigation:owner.orbitNavigation,select:{owner.command(.selectOrbit,value:$0)},enter:{owner.command(.confirmOrbit)}).colorMultiply(owner.paletteTint)
                                }
                            case .arrival:
                                if !owner.loaded{ProgressView().tint(.white)}
                                else if !route.paused{NP1160ArrivalHUD(mission:Int(route.level),time:owner.introTime,language:Int(owner.language),skip:{owner.command(.skipCinematic)}).colorMultiply(owner.paletteTint)}
                            case .jump:
                                NP1160JumpOverlay(rows:owner.jumpRows,labels:owner.jumpLabels)
                                    .onAppear{owner.rendererReady(route.key)}
                                if !route.paused{GeometryReader{g in let v=NP1160HUDViewport(size:g.size,insets:touchInsets);Button("II"){owner.command(.pause)}.frame(width:64,height:44).position(x:CGFloat(v.width/2),y:CGFloat(v.top)+22)}.foregroundStyle(.white)}
                            case .service:
                                NP1160PostShopMenu(core:core,audio:audio,changed:owner.serviceChanged,failed:owner.fail,tunnelRequired:owner.serviceTunnelRequired,tunnelReady:owner.serviceTunnelReady,readySerial:owner.serviceReadySerial,prepareTunnel:owner.requestServicePreparation).id(route.paused)
                            case .menu:ProgressView().tint(.white)
                            default:
                                // No stale v568 render and no artificial mission advance.
                                VStack(spacing:16){Text("NP1160 diagnostic: \(String(describing:route.key.kind)) renderer pending")
                                    .foregroundStyle(.white);Button("Return to menu"){owner.command(.returnMenu)}}
                            }
                            if !owner.photoActive && !route.summary && (route.key.kind == .combat || route.key.kind == .orbit || route.key.kind == .arrival){
                                NP1160DisplayOverlay(retro:owner.retroLines,reading:owner.displayReading,orbit:route.key.kind == .orbit,combat:route.key.kind == .combat && !route.bossArrival && route.scene != .tunnel).colorMultiply(owner.paletteTint)
                            }
                            if owner.photoActive{
                                NP1160PhotoControls(core:core,close:owner.closePhoto,failed:owner.fail)
                            }else if route.paused || route.lost{
                                NP1160PauseMenu(core:core,audio:audio,isFailure:route.lost,choose:{owner.pauseChoice($0,failed:route.lost)},failed:owner.fail).id(route.lost)
                                if route.paused && !route.lost{GeometryReader{g in
                                    let v=NP1160HUDViewport(size:g.size,insets:touchInsets),r=v.devButtonRect
                                    Button("DEV",action:owner.openDev).font(NP1160UIFont.size(0)).foregroundStyle(.white)
                                        .frame(width:r.width,height:r.height).background(.black.opacity(0.65),in:Capsule())
                                        .position(x:r.midX,y:r.midY).accessibilityIdentifier("np1160.pause.dev")
                                }}
                            }
                            if owner.black>0 && (owner.loaded || route.key.kind == .service || route.key.kind == .menu){Color.black.opacity(Double(owner.black)).allowsHitTesting(false)}
                            SourceKeyboardCapture586(onKey:{code,down in SourceHardwareInput586.shared.changeKey(code,pressed:down)})
                                .frame(width:1,height:1).opacity(0.01).allowsHitTesting(false)
                        }.ignoresSafeArea()
                    }
                }
            }else{ProgressView().tint(.white)}
            if let error=owner.error{
                VStack(spacing:16){
                    Text("NP1160 integration error").bold()
                    ScrollView{Text(error).font(.caption).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading)}
                        .frame(maxHeight:200)
                    Button("Copy diagnostic log"){UIPasteboard.general.string=error}
                    ShareLink(item:error){Text("Share diagnostic log")}
                }.padding(24).frame(maxWidth:720).foregroundStyle(.white).background(.black)
            }
        }.ignoresSafeArea().statusBarHidden(true).environment(\.np1160Insets,touchInsets).background{W3SafeAreaReader568(insets:$touchInsets).frame(width:0,height:0).allowsHitTesting(false)}.onAppear{owner.begin()}
         .onReceive(tick){_ in owner.timerPulse(ProcessInfo.processInfo.systemUptime)}
         .onChange(of:lifecycle){value in owner.background(value == .active)}
         .alert("NEBULANCE PRIME",isPresented:Binding(get:{owner.notice != nil},set:{if !$0{owner.notice=nil}})){Button("OK"){owner.notice=nil}}message:{Text(owner.notice ?? "")}
    }
    private func touchControls(_ route:NP1160CampaignRoute)->some View{
        let mode:NP1160TouchPolicy.Route = route.trophy ? .trophy:route.bossArrival ? .cinematic:route.key.kind == .orbit ? .orbit:route.scene == .tunnel ? .tunnel:.combat
        let actions=NP1160TouchPolicy.actions(mode)
        let ink=Color(red:244/255,green:240/255,blue:232/255)
        return GeometryReader{g in
            let phone=NP1160HUDViewport(size:g.size,insets:touchInsets)
            let viewport=CombatHUDViewport568(width:Double(g.size.width),height:Double(g.size.height),safeLeft:touchInsets.left,safeRight:touchInsets.right,safeTop:touchInsets.top,safeBottom:touchInsets.bottom)
            let compact=g.size.height<550
            let layout=HudControlLayout600.load()
            let pause=HudControlLayout600.frame(layout.resolved("control.pause"),viewport:viewport,compact:compact)
            ZStack{
                if actions.contains(.move){
                    SourceCombatTouchZones568(onMove:{owner.moveTouch($0,aim:false)},
                        onAim:{owner.moveTouch($0,aim:true)},onFire:{owner.hold(1,$0)})
                }
                if phone.compactPhone{
                    phoneTouchButtons(mode:mode,actions:actions,viewport:phone)
                }else{
                    control(.pause,frame:pause){owner.command(.pause)}
                    if actions.contains(.bomb) && (mode == .tunnel || (owner.hudRows.count>11 && owner.hudRows[9]>0)){
                        control(.bomb,frame:HudControlLayout600.frame(layout.resolved("control.bomb"),viewport:viewport,compact:compact)){owner.command(.useBomb)}
                    }
                    if actions.contains(.shield) && owner.hudRows.count>11 && owner.hudRows[6]>0{
                        heldControl(.shield,frame:HudControlLayout600.frame(layout.resolved("control.shield"),viewport:viewport,compact:compact))
                    }
                    if actions.contains(.boost) && (mode == .tunnel || (owner.hudRows.count>11 && owner.hudRows[11]>0)){
                        heldControl(.boost,frame:HudControlLayout600.frame(layout.resolved("control.boost"),viewport:viewport,compact:compact))
                    }
                    // New NP1160 actions remain available without replacing the
                    // original two full-screen touch domains or central controls.
                    VStack{
                        Spacer()
                        HStack{
                            Spacer()
                            if actions.contains(.view){tapButton(.view){owner.command(.toggleTrophyView)}}
                            if mode == .trophy && actions.contains(.skip){tapButton(.skip){owner.command(.skipCinematic)}}
                            if actions.contains(.lance){holdButton(.lance)}
                            if actions.contains(.armory){holdButton(.armory)}
                            if actions.contains(.up){holdButton(.up);holdButton(.down);holdButton(.recenter)}
                            Spacer()
                        }.padding(.bottom,max(22,CGFloat(touchInsets.bottom)+12))
                    }.allowsHitTesting(true)
                }
            }.foregroundStyle(ink)
        }.onDisappear{owner.release()}
    }
    private func phoneTouchButtons(mode:NP1160TouchPolicy.Route,actions:[NP1160TouchPolicy.Action],viewport:NP1160HUDViewport)->some View{
        func f(_ slot:NP1160HUDViewport.TouchSlot)->HudControlLayout600.Frame{
            let r=viewport.phoneTouchRect(slot)
            return HudControlLayout600.Frame(centerX:Double(r.midX),centerY:Double(r.midY),width:Double(r.width),height:Double(r.height))
        }
        return ZStack{
            control(.pause,frame:f(.pause)){owner.command(.pause)}
            if actions.contains(.bomb) && (mode == .tunnel || (owner.hudRows.count>11 && owner.hudRows[9]>0)){control(.bomb,frame:f(.bomb)){owner.command(.useBomb)}}
            if actions.contains(.shield) && owner.hudRows.count>11 && owner.hudRows[6]>0{heldControl(.shield,frame:f(.shield))}
            if actions.contains(.boost) && (mode == .tunnel || (owner.hudRows.count>11 && owner.hudRows[11]>0)){heldControl(.boost,frame:f(.boost))}
            if actions.contains(.lance){heldControl(.lance,frame:f(.lance))}
            if actions.contains(.armory){heldControl(.armory,frame:f(.armory))}
            if actions.contains(.up){heldControl(.up,frame:f(.up));heldControl(.down,frame:f(.down));heldControl(.recenter,frame:f(.recenter))}
            if actions.contains(.view){control(.view,frame:f(.view)){owner.command(.toggleTrophyView)}}
            if mode == .trophy && actions.contains(.skip){control(.skip,frame:f(.skip)){owner.command(.skipCinematic)}}
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
        #if targetEnvironment(simulator)
        .onAppear{
            let r=viewport.phoneTouchRect(.shield)
            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_PHONE_TOUCH_LAYOUT width=\(viewport.width,privacy:.public) height=\(viewport.height,privacy:.public) shieldX=\(r.midX,privacy:.public) shieldY=\(r.midY,privacy:.public)")
        }
        #endif
    }
    private func control(_ a:NP1160TouchPolicy.Action,frame:HudControlLayout600.Frame,action:@escaping()->Void)->some View{
        Button(action:action){
            Text(a.title(Int(owner.language))).font(.system(size:12,weight:.semibold,design:.monospaced))
                .frame(width:CGFloat(frame.width),height:CGFloat(frame.height))
                .background(Color.black.opacity(0.36),in:RoundedRectangle(cornerRadius:4))
                .overlay(RoundedRectangle(cornerRadius:4).stroke(.cyan.opacity(0.45),lineWidth:1))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).position(x:CGFloat(frame.centerX),y:CGFloat(frame.centerY))
    }
    private func heldControl(_ a:NP1160TouchPolicy.Action,frame:HudControlLayout600.Frame)->some View{
        Text(a.title(Int(owner.language))).font(.system(size:12,weight:.semibold,design:.monospaced))
            .frame(width:CGFloat(frame.width),height:CGFloat(frame.height))
            .background(Color.black.opacity(0.36),in:RoundedRectangle(cornerRadius:4))
            .overlay(RoundedRectangle(cornerRadius:4).stroke(.cyan.opacity(0.45),lineWidth:1))
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0).onChanged{_ in if let bit=a.holdBit{owner.hold(bit,true)}}.onEnded{_ in if let bit=a.holdBit{owner.hold(bit,false)}})
            .position(x:CGFloat(frame.centerX),y:CGFloat(frame.centerY))
    }
    private func tapButton(_ a:NP1160TouchPolicy.Action,action:@escaping()->Void)->some View{
        Button(action:action){Text(a.title(Int(owner.language))).font(.caption2).padding(10).background(.black.opacity(0.35),in:Capsule())}
            .buttonStyle(.plain)
    }
    private func holdButton(_ a:NP1160TouchPolicy.Action)->some View{
        Text(a.title(Int(owner.language))).font(.caption2).padding(10).background(.black.opacity(0.35),in:Capsule()).contentShape(Capsule())
            .gesture(DragGesture(minimumDistance:0).onChanged{_ in if let bit=a.holdBit{owner.hold(bit,true)}}.onEnded{_ in if let bit=a.holdBit{owner.hold(bit,false)}})
    }
}
#endif



