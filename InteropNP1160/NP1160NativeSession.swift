import Foundation
import NP1160Core

/// Diagnostic host adapter. It does NOT replace CarbonisSession568 yet.
/// The renderer shall consume the borrowed interpolated presentation snapshot
/// from the PC engine, never advance a second simulation alongside it.
final class NP1160NativeSession {
    enum Failure: Error {
        case create, step(Int32), state(Int32), presentation(Int32)
        case inconsistentCount, command(Int32), campaign(Int32), prepare(Int32)
    }
    private let handle: UnsafeMutableRawPointer
    private var actors: [NPRenderActor] = []
    private var projectileFloats:[Float]=[]
    private var particleFloats:[Float]=[]
    private var explosionFloats=[Float](repeating:0,count:6*1702)
    private var bossFloats:[Float]=[]
    private var bossEngineFloats=[Float](repeating:0,count:80)
    private var fractureFloats=[Float](repeating:0,count:4+3*488+156*8)
    private var lanceFloats=[Float](repeating:0,count:8192)
    private var goldFloats=[Float](repeating:0,count:32768)
    private var depthSpriteFloats=[Float](repeating:0,count:8192)
    private(set) var presentedPhase:Float=1

    init(seed: Int32, mission: Int32, difficulty: Int32) throws {
        guard let h = np_core_create(seed, mission, difficulty) else {
            throw Failure.create
        }
        handle = h
    }

    /// Campaign uses the original Game menu/save/launch rules, not DEV state.
    init(campaignSeed:Int32,ship:Int32,difficulty:Int32) throws {
        guard let h=np_campaign_create(campaignSeed,ship,difficulty) else {throw Failure.create}
        handle=h
    }
    enum CampaignAction: Int32 {
        case startFresh=1,continueSaved,launchMission,confirmOrbit,cycleOrbit,skipCinematic
        case pause,resume,buy,continueShop,nextMission,equip,useBomb,save,returnMenu,cycleWeapon,toggleTrophyView,finaleAction,selectOrbit
    }
    @discardableResult
    func command(_ action:CampaignAction,value:Int32=0)throws->Bool {
        let result=np_campaign_command(handle,action.rawValue,value)
        guard result>=0 else{throw Failure.command(result)}
        return result==1
    }
    func musicFrame(seconds:Double,action:Int32=0,key:Int32=0,x:Float=0,y:Float=0,reduced:Bool=false)throws->[Float]{
        var v=[Float](repeating:0,count:148)
        let n=v.withUnsafeMutableBufferPointer{np_ui_music_frame(handle,seconds,action,key,x,y,reduced ? 1:0,$0.baseAddress,148)}
        guard n==148,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func musicText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_music_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        if n==1 && p.load(as:UInt8.self)==0{return ""}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    enum SettingsAction:Int32 {case load=0,begin,change,commit,cancel,reset,choice,count,raw}
    @discardableResult
    func settings(_ action:SettingsAction,id:Int32=0,value:Int32=0)throws->Int32{
        let n=np_settings_command(handle,action.rawValue,id,value)
        guard n >= 0 || ((action == .choice || action == .raw) && n == -1) else{throw Failure.command(n)}
        return n
    }
    /// Source SphereScene67 has two clocks; NEVER freeze the gameplay frame.
    func weatherPresentation(_ raw:NPRenderFrame)throws->(frame:NPRenderFrame,animated:Bool){
        let enabled=try settings(.choice,id:3)>0
        var scene=raw
        if !enabled{scene.clock=0}
        return (scene,enabled)
    }
    func palette(for r:NP1160CampaignRoute)throws->Int{
        NP1160PalettePolicy.active(choice:Int(try settings(.choice,id:18)),mode:r.mode.rawValue,scene:r.scene.rawValue,photo:photoActive,finale:r.finale)
    }
    func activePalette()throws->Int{try palette(for:campaignRoute())}
    private(set) var cachedHudRows=[Float]()
    func hudUIFrame(seconds:Double)throws->[Float]{
        var v=[Float](repeating:0,count:392)
        let n=v.withUnsafeMutableBufferPointer{np_ui_hud_frame(handle,seconds,$0.baseAddress,392)}
        guard n==392,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        cachedHudRows=v;return v
    }
    func hudModels()throws->[Float]{
        var v=[Float](repeating:0,count:66)
        let n=v.withUnsafeMutableBufferPointer{np_ui_hud_models(handle,$0.baseAddress,66)}
        guard n==66,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func hudRadar()throws->[Float]{
        let n=np_ui_hud_radar(handle,nil,0);guard n>=0,n%7==0 else{throw Failure.command(n)}
        if n==0{return []}
        var v=[Float](repeating:0,count:Int(n))
        let count=v.withUnsafeMutableBufferPointer{np_ui_hud_radar(handle,$0.baseAddress,n)}
        guard count==n,v.allSatisfy({$0.isFinite})else{throw Failure.command(count)}
        return v
    }
    private var hudStatusBuffer=[Float](repeating:0,count:32768)
    func withHudStatus<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=hudStatusBuffer.withUnsafeMutableBufferPointer{np_ui_hud_status(handle,$0.baseAddress,Int32($0.count))}
        guard n>=0,n<=hudStatusBuffer.count,n%21==0 else{throw Failure.command(n)}
        return try hudStatusBuffer.withUnsafeBufferPointer{buf in try body(UnsafeBufferPointer(start:buf.baseAddress,count:Int(n)))}
    }
    func hudUIText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_hud_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        if n==1 && p.load(as:UInt8.self)==0{return ""}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func wheelUIFrame()throws->[Float]{
        var v=[Float](repeating:0,count:726)
        let n=v.withUnsafeMutableBufferPointer{np_ui_wheel_frame(handle,$0.baseAddress,726)}
        guard n==726,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func wheelUIText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_wheel_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func jumpUIFrame()throws->[Float]{
        var v=[Float](repeating:0,count:300)
        let n=v.withUnsafeMutableBufferPointer{np_ui_jump_frame(handle,$0.baseAddress,300)}
        guard n==300,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func jumpUIText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_jump_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        if n==1 && p.load(as:UInt8.self)==0{return ""}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func orbitUIFrame()throws->[Float]{
        var v=[Float](repeating:0,count:282)
        let n=v.withUnsafeMutableBufferPointer{np_ui_orbit_frame(handle,$0.baseAddress,282)}
        guard n==282,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func summaryUIFrame()throws->[Float]{
        var v=[Float](repeating:0,count:64)
        let n=v.withUnsafeMutableBufferPointer{np_ui_summary_frame(handle,$0.baseAddress,64)}
        guard n==64,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func summaryUIText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_summary_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        if n==1 && p.load(as:UInt8.self)==0{return ""}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func postShopFrame(seconds:Double,action:Int32=0,key:Int32=0,x:Float=0,y:Float=0,reduced:Bool=false)throws->[Float]{
        var v=[Float](repeating:0,count:128)
        let n=v.withUnsafeMutableBufferPointer{np_ui_postshop_frame(handle,seconds,action,key,x,y,reduced ? 1:0,$0.baseAddress,128)}
        guard n==128,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func postShopText(index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_postshop_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        if n==1 && p.load(as:UInt8.self)==0{return ""}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func equipmentFrame(seconds:Double,page:Int32,action:Int32=0,key:Int32=0,x:Float=0,y:Float=0,reduced:Bool=false)throws->[Float]{
        var v=[Float](repeating:0,count:120)
        let n=v.withUnsafeMutableBufferPointer{np_ui_equipment_frame(handle,seconds,page,action,key,x,y,reduced ? 1:0,$0.baseAddress,120)}
        guard n==120,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func equipmentText(page:Int32,index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_equipment_text(handle,page,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        if n==1 && p.load(as:UInt8.self)==0{return ""}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func atlasFrame(seconds:Double,action:Int32=0,key:Int32=0,x:Float=0,y:Float=0,reduced:Bool=false)throws->[Float]{
        var v=[Float](repeating:0,count:216)
        let n=v.withUnsafeMutableBufferPointer{np_ui_atlas_frame(handle,seconds,action,key,x,y,reduced ? 1:0,$0.baseAddress,216)}
        guard n==216,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func atlasText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_atlas_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        if n==1 && p.load(as:UInt8.self)==0{return ""}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func commitAtlasMenu()throws->Bool{let n=np_ui_atlas_commit(handle);guard n>=0 else{throw Failure.command(n)};return n==1}
    func newFrame(seconds:Double,action:Int32=0,key:Int32=0,x:Float=0,y:Float=0,reduced:Bool=false)throws->[Float]{
        var v=[Float](repeating:0,count:88)
        let n=v.withUnsafeMutableBufferPointer{np_ui_new_frame(handle,seconds,action,key,x,y,reduced ? 1:0,$0.baseAddress,88)}
        guard n==88,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func newText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_new_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func commitNewMenu()throws->Bool{let n=np_ui_new_commit(handle);guard n>=0 else{throw Failure.command(n)};return n==1}
    func homeFrame(seconds:Double,action:Int32=0,x:Float=0,y:Float=0,reduced:Bool=false)throws->[Float]{
        var v=[Float](repeating:0,count:96)
        let n=v.withUnsafeMutableBufferPointer{np_ui_home_frame(handle,seconds,action,x,y,reduced ? 1:0,$0.baseAddress,96)}
        guard n==96,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)}
        return v
    }
    func homeText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_home_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    private(set) var photoActive=false
    var photoCapturePending=false,photoSavedURL:URL?,photoCaptureError:String?
    @discardableResult
    func photoCommand(_ op:Int32,now:Double=0,strafe:Float=0,travel:Float=0,lift:Float=0,yaw:Float=0,pitch:Float=0,fast:Bool=false)throws->Bool{
        let n=np_ui_photo_command(handle,op,now,strafe,travel,lift,yaw,pitch,fast ? 1:0)
        guard n>=0 else{throw Failure.command(n)}
        if op==0{photoActive=n==1}else if op==1&&n==1{photoActive=true}else if op==2{photoActive=false;photoCapturePending=false}
        return n==1
    }
    private var tunnelPlasmaBuffer=[Float](repeating:0,count:32768)
    func withTunnelPlasma<R>(aspect:Double,_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=tunnelPlasmaBuffer.withUnsafeMutableBufferPointer{np_ui_tunnel_plasma(handle,presentedPhase,aspect,$0.baseAddress,32768)}
        guard n>=0,n<=32768,n%21==0 else{throw Failure.command(n)}
        return try tunnelPlasmaBuffer.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var worldMarkBuffer=[Float](repeating:0,count:28)
    func withWorldMarks<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=worldMarkBuffer.withUnsafeMutableBufferPointer{np_ui_world_marks(handle,presentedPhase,$0.baseAddress,28)}
        guard n>=0,n<=28,n%7==0 else{throw Failure.command(n)}
        return try worldMarkBuffer.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    func worldMarkText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_world_marks_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func cinematicHUD(aspect:Double)throws->[Float]{
        var v=[Float](repeating:0,count:32)
        let n=v.withUnsafeMutableBufferPointer{np_ui_cinematic_hud(handle,presentedPhase,aspect,$0.baseAddress,32)}
        guard n==32,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)};return v
    }
    func cinematicHUDText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_cinematic_hud_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func pauseFrame(seconds:Double,action:Int32=0,dx:Int32=0,dy:Int32=0,x:Float=0,y:Float=0,reduced:Bool=false)throws->[Float]{
        var v=[Float](repeating:0,count:64)
        let n=v.withUnsafeMutableBufferPointer{np_ui_pause_frame(handle,seconds,action,dx,dy,x,y,reduced ? 1:0,$0.baseAddress,64)}
        guard n==64,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)};return v
    }
    func pauseText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_pause_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func rankingFrame(seconds:Double,action:Int32=0,dx:Int32=0,dy:Int32=0,x:Float=0,y:Float=0,reduced:Bool=false)throws->[Float]{
        var v=[Float](repeating:0,count:40)
        let n=v.withUnsafeMutableBufferPointer{np_ui_ranking_frame(handle,seconds,action,dx,dy,x,y,reduced ? 1:0,$0.baseAddress,40)}
        guard n==40,v.allSatisfy({$0.isFinite})else{throw Failure.command(n)};return v
    }
    func rankingText(_ index:Int32)throws->String{
        var p:UnsafeRawPointer?,n:Int32=0
        guard let lease=np_ui_ranking_text(handle,index,&p,&n),n>0,let p else{throw Failure.command(n)}
        defer{np_asset_close(lease)}
        guard let s=String(bytes:UnsafeRawBufferPointer(start:p,count:Int(n)),encoding:.utf8)else{throw Failure.command(-2)}
        return s
    }
    func retryFailure()throws->Bool{let n=np_ui_failure_retry(handle);guard n>=0 else{throw Failure.command(n)};return n==1}
    func leaveCampaign()throws->Bool{let n=np_ui_campaign_leave(handle);guard n>=0 else{throw Failure.command(n)};return n==1}
    func audioRoute(_ audio:UnsafeMutableRawPointer)->Int32{np_audio_route(audio,handle)}
    func updateAudio(_ audio:UnsafeMutableRawPointer,presented:Bool,preview:Int32,revision:Int32)throws{let n=np_audio_update(audio,handle,presented ? 1:0,preview,revision);guard n==0 else{throw Failure.command(n)}}
    func campaignRoute()throws->NP1160CampaignRoute{
        var v=[Int32](repeating:0,count:16)
        let n=v.withUnsafeMutableBufferPointer{np_campaign_route(handle,$0.baseAddress,16)}
        guard n==16 else{throw Failure.campaign(n)}
        return try NP1160CampaignRoute(v)
    }
    func campaignState()throws->NPCampaignState {
        var state=NPCampaignState()
        let result=np_campaign_read(handle,&state)
        guard result==0 else{throw Failure.campaign(result)}
        return state
    }
    /// Run once per displayed frame, before consuming fixed ticks. This
    /// preserves the original 25% weapon-wheel gameplay speed and release.
    func controls(_ op:Int32,action:Int32=0,value:Int32=0)throws->Int32{
        let r=np_controls_command(handle,op,action,value)
        guard r != -3 else{throw Failure.command(r)}
        return r
    }
    func physicalPad(player:Int32,buttons:Int32,axes:[Float])throws->(NPFrameInput,UInt32){
        guard axes.count==6 else{throw Failure.command(-1)}
        var input=NPFrameInput()
        let edges=axes.withUnsafeBufferPointer{np_core_pad(handle,player,buttons,$0.baseAddress,&input)}
        guard edges>=0 else{throw Failure.command(edges)}
        return(input,UInt32(edges))
    }
    func keyboard(_ keys:[Int32])throws->(NPFrameInput,Int32){
        var input=NPFrameInput()
        let edges=keys.withUnsafeBufferPointer{np_core_keyboard(handle,$0.baseAddress,Int32($0.count),&input)}
        guard edges>=0 else{throw Failure.command(edges)}
        return(input,edges)
    }
    func prepareFrame(wallSeconds:Float,uiBlocked:Bool,input:inout NPFrameInput)throws->Float {
        var timeScale:Float=1
        let result=np_core_prepare_frame(handle,wallSeconds,uiBlocked ? 1:0,&input,&timeScale)
        guard result==0 else{throw Failure.prepare(result)}
        return timeScale
    }

    deinit { np_core_destroy(handle) }

    /// The caller accumulates wall time and submits only fixed 120 Hz ticks.
    /// Input flags and physical state come from NP1160, not this adapter.
    func tick(primary: NPFrameInput, secondary: NPFrameInput) throws {
        var a = primary
        var b = secondary
        let result = np_core_tick(handle, &a, &b)
        guard result == 0 else { throw Failure.step(result) }
    }

    func gameState() throws -> NPFrameState {
        var state = NPFrameState()
        let result = np_core_read(handle, &state)
        guard result == 0 else { throw Failure.state(result) }
        return state
    }

    /// One caller (simulation/render thread), with no escaping borrowed buffer.
    /// Reuse storage between calls; expand only when actor count exceeds capacity.
    func withPresentation<R>(phase: Float,
        _ body: (NPRenderFrame, UnsafeBufferPointer<NPRenderActor>) throws -> R
    ) throws -> R {
        presentedPhase=phase
        var frame = NPRenderFrame()
        var count = actors.withUnsafeMutableBufferPointer {
            np_core_read_presentation(handle, phase, &frame, $0.baseAddress, Int32($0.count))
        }
        guard count >= 0 else { throw Failure.presentation(count) }
        if Int(count) > actors.count {
            let needed = Int(count)
            actors = Array(repeating: NPRenderActor(), count: max(needed, max(128, actors.count * 2)))
            count = actors.withUnsafeMutableBufferPointer {
                np_core_read_presentation(handle, phase, &frame, $0.baseAddress, Int32($0.count))
            }
        }
        guard count >= 0 else { throw Failure.presentation(count) }
        guard Int(count) <= actors.count, count == frame.actor_count else {
            throw Failure.inconsistentCount
        }
        return try actors.withUnsafeBufferPointer {
            try body(frame, UnsafeBufferPointer(start: $0.baseAddress, count: Int(count)))
        }
    }
    /// Read only the current native presentation phase. No simulation step.
    func withExplosionMesh<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let count=explosionFloats.withUnsafeMutableBufferPointer{np_core_read_explosion_mesh(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard count>=0,count%1702==0,Int(count)<=explosionFloats.count else{throw Failure.inconsistentCount}
        return try explosionFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))}
    }
    func withParticleMesh<R>(stride:Int32=1,_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var count=particleFloats.withUnsafeMutableBufferPointer{np_core_read_particle_mesh(handle,presentedPhase,stride,$0.baseAddress,Int32($0.count))}
        guard count>=0 else{throw Failure.presentation(count)}
        if Int(count)>particleFloats.count{
            particleFloats=Array(repeating:0,count:max(Int(count),max(4096,particleFloats.count*2)))
            count=particleFloats.withUnsafeMutableBufferPointer{np_core_read_particle_mesh(handle,presentedPhase,stride,$0.baseAddress,Int32($0.count))}
        }
        guard count>=0,count%14==0,Int(count)<=particleFloats.count else{throw Failure.inconsistentCount}
        return try particleFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))}
    }
    func withProjectileMesh<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var count=projectileFloats.withUnsafeMutableBufferPointer{
            np_core_read_projectile_mesh(handle,presentedPhase,$0.baseAddress,Int32($0.count))
        }
        guard count>=0 else{throw Failure.presentation(count)}
        if Int(count)>projectileFloats.count{
            projectileFloats=Array(repeating:0,count:max(Int(count),max(4096,projectileFloats.count*2)))
            count=projectileFloats.withUnsafeMutableBufferPointer{
                np_core_read_projectile_mesh(handle,presentedPhase,$0.baseAddress,Int32($0.count))
            }
        }
        guard count>=0,count%21==0,Int(count)<=projectileFloats.count else{throw Failure.inconsistentCount}
        return try projectileFloats.withUnsafeBufferPointer{
            try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))
        }
    }

    /// Asset upload is synchronous and only during the mission load.
    func withBossAsset<R>(_ which:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{
        var address:UnsafeRawPointer?,length:Int32=0
        guard let lease=np_core_boss_asset_open(handle,which,&address,&length) else{
            if length==0 && which==1{return nil}
            throw Failure.inconsistentCount
        }
        defer{np_asset_close(lease)}
        guard let address,length>0 else{throw Failure.inconsistentCount}
        return try body(UnsafeRawBufferPointer(start:address,count:Int(length)))
    }
    func configureDome(_ options:[Int32])throws{
        guard options.count==16 else{throw Failure.inconsistentCount}
        let n=options.withUnsafeBufferPointer{np_core_dome_options(handle,$0.baseAddress,16)}
        guard n==1 else{throw Failure.inconsistentCount}
    }
    private var domeFloats=[Float]()
    func withDomeFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var n=domeFloats.withUnsafeMutableBufferPointer{np_core_dome_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard n>=0,n<=1_000_000 else{throw Failure.inconsistentCount}
        if n>domeFloats.count{
            domeFloats=[Float](repeating:0,count:Int(n))
            n=domeFloats.withUnsafeMutableBufferPointer{np_core_dome_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        }
        guard n==0 || (n>=13 && n<=domeFloats.count && (n-13)%7==0) else{throw Failure.inconsistentCount}
        return try domeFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    // Native source route owns its immutable flight start. The session pointer
    // stays private; this bridge is synchronous on the existing render thread.
    func trophyFlight(_ trophy:UnsafeMutableRawPointer,portal:[Float],previous:[Float],camera:[Float],aspect:Float,planetScale:Float,shipScale:Float,into rows:inout [Float])throws->Int{
        guard portal.count==24,previous.count==24,camera.count==12,rows.count==104 else{throw Failure.inconsistentCount}
        let n=portal.withUnsafeBufferPointer{p in previous.withUnsafeBufferPointer{q in camera.withUnsafeBufferPointer{c in rows.withUnsafeMutableBufferPointer{d in
            np_trophy_flight(trophy,handle,p.baseAddress,q.baseAddress,c.baseAddress,aspect,planetScale,shipScale,d.baseAddress,Int32(d.count))
        }}}}
        guard n==0 || (n==104 && rows.allSatisfy({$0.isFinite}))else{throw Failure.inconsistentCount}
        return Int(n)
    }
    func trophySequence(_ trophy:UnsafeMutableRawPointer,approachStarted:Bool,into rows:inout [Float])throws->Int{
        guard rows.count==12468 else{throw Failure.inconsistentCount}
        let n=rows.withUnsafeMutableBufferPointer{np_trophy_sequence(trophy,handle,approachStarted ? 1:0,$0.baseAddress,Int32($0.count))}
        guard n==0 || (n>=64 && n<=rows.count && rows.prefix(Int(n)).allSatisfy({$0.isFinite}))else{throw Failure.inconsistentCount}
        return Int(n)
    }
    func trophyBossFrame(_ trophy:UnsafeMutableRawPointer,into rows:inout [Float])throws->Int{
        guard rows.count==4172 else{throw Failure.inconsistentCount}
        let n=rows.withUnsafeMutableBufferPointer{np_trophy_boss_frame(trophy,handle,$0.baseAddress,Int32($0.count))}
        guard n==0 || (n>=124 && n<=rows.count && rows.prefix(Int(n)).allSatisfy({$0.isFinite}))else{throw Failure.inconsistentCount}
        return Int(n)
    }
    private var portalFloats=[Float](repeating:0,count:24)
    func withPortalFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=portalFloats.withUnsafeMutableBufferPointer{np_core_portal_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard [0,24].contains(n),portalFloats.prefix(Int(n)).allSatisfy({$0.isFinite}) else{throw Failure.inconsistentCount}
        return try portalFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var specialFloats=[Float](repeating:0,count:20*64)
    func withSpecialFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var n=specialFloats.withUnsafeMutableBufferPointer{np_core_special_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard n>=0,n<=20*4096,n%20==0 else{throw Failure.inconsistentCount}
        if n>specialFloats.count{
            specialFloats=[Float](repeating:0,count:Int(n))
            n=specialFloats.withUnsafeMutableBufferPointer{np_core_special_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        }
        guard n>=0,n%20==0,n<=specialFloats.count,specialFloats.prefix(Int(n)).allSatisfy({$0.isFinite}) else{throw Failure.inconsistentCount}
        return try specialFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var defenseFloats=[Float](repeating:0,count:88)
    func withDefenseFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=defenseFloats.withUnsafeMutableBufferPointer{np_core_defense_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard [0,44,88].contains(n),defenseFloats.prefix(Int(n)).allSatisfy({$0.isFinite}) else{throw Failure.inconsistentCount}
        return try defenseFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var searchlightFloats=[Float](repeating:0,count:12)
    func withSearchlights<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=searchlightFloats.withUnsafeMutableBufferPointer{np_core_searchlights_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard (n==0 || n==12),searchlightFloats.prefix(Int(n)).allSatisfy({$0.isFinite}) else{throw Failure.inconsistentCount}
        return try searchlightFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var smokeFloats=[Float](repeating:0,count:156)
    func withSmokeFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=smokeFloats.withUnsafeMutableBufferPointer{np_core_smoke_read(handle,$0.baseAddress,Int32($0.count))}
        guard n==0 || n==156 else{throw Failure.inconsistentCount}
        if n>0 {guard smokeFloats[0]>=1,smokeFloats[0]<=24 else{throw Failure.inconsistentCount}}
        return try smokeFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var vortexFloats=[Float](repeating:0,count:56)
    func withVortexFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=vortexFloats.withUnsafeMutableBufferPointer{np_core_vortex_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard n==0 || n==56 else{throw Failure.inconsistentCount}
        if n>0{guard [0,540,1050,1950,3000].contains(vortexFloats[0]) else{throw Failure.inconsistentCount}}
        return try vortexFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var dustFloats=[Float](repeating:0,count:9*60000)
    func withDustFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=dustFloats.withUnsafeMutableBufferPointer{np_core_dust_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard n>=0,n<=dustFloats.count,n%9==0 else{throw Failure.inconsistentCount}
        return try dustFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var burrowFloats=[Float](repeating:0,count:32+18*17+160000)
    func withBurrowFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=burrowFloats.withUnsafeMutableBufferPointer{np_core_burrow_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard n>=0,n<=burrowFloats.count else{throw Failure.inconsistentCount}
        if n>0{
            guard n>=338,burrowFloats[0]==18,burrowFloats[1].isFinite,burrowFloats[1]>=0,burrowFloats[1]<=16000,
                  burrowFloats[2]>=0,burrowFloats[2]<=6,n==338+Int(burrowFloats[1])*10 else{throw Failure.inconsistentCount}
        }
        return try burrowFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var robotFloats=[Float](repeating:0,count:4+3*(20+48*17+63))
    func withRobotFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var n=robotFloats.withUnsafeMutableBufferPointer{np_core_robot_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        if n>robotFloats.count{robotFloats=Array(repeating:0,count:Int(n));n=robotFloats.withUnsafeMutableBufferPointer{np_core_robot_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}}
        guard n>=0,n<=robotFloats.count else{throw Failure.inconsistentCount}
        if n>0{
            guard n>=4,robotFloats[0].isFinite,robotFloats[0]>=0,robotFloats[0]<=Float(n/20),robotFloats[1]>=64,robotFloats[1]<=68 else{throw Failure.inconsistentCount}
            var i=4
            for _ in 0..<Int(robotFloats[0]){
                guard i+20<=n,robotFloats[i+16].isFinite,robotFloats[i+16]>=1,robotFloats[i+16]<=48 else{throw Failure.inconsistentCount}
                let curve=robotFloats[i+18];guard curve==0||curve==63 else{throw Failure.inconsistentCount}
                i+=20+Int(robotFloats[i+16])*17+Int(curve)
            }
            guard i==n else{throw Failure.inconsistentCount}
        }
        return try robotFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var relayFloats=[Float](repeating:0,count:69)
    func withRelayFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=relayFloats.withUnsafeMutableBufferPointer{np_core_relay_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard n>=0,n<=69,n%23==0 else{throw Failure.inconsistentCount}
        return try relayFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var relayLights=[Float](repeating:0,count:12)
    func withRelayLights<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=relayLights.withUnsafeMutableBufferPointer{np_core_relay_lights_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard n>=0,n<=12,n%4==0 else{throw Failure.inconsistentCount}
        return try relayLights.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    private var relayFX=[Float](repeating:0,count:3*16400*7)
    func withRelayFX<R>(eyeX:Float,eyeY:Float,eyeZ:Float,_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let n=relayFX.withUnsafeMutableBufferPointer{np_core_relay_fx_read(handle,presentedPhase,eyeX,eyeY,eyeZ,$0.baseAddress,Int32($0.count))}
        guard n>=0,n<=relayFX.count,n%21==0 else{throw Failure.inconsistentCount}
        return try relayFX.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    func withRelayFXReflected<R>(eyeX:Float,eyeY:Float,eyeZ:Float,planes:[Float],_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        guard planes.count==24 else{throw Failure.inconsistentCount}
        let n=planes.withUnsafeBufferPointer{p in relayFX.withUnsafeMutableBufferPointer{a in
            np_core_relay_fx_reflected(handle,presentedPhase,eyeX,eyeY,eyeZ,p.baseAddress,a.baseAddress,Int32(a.count))
        }}
        guard n>=0,n<=relayFX.count,n%21==0 else{throw Failure.inconsistentCount}
        return try relayFX.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(n)))}
    }
    func withDepthSprites<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var count=depthSpriteFloats.withUnsafeMutableBufferPointer{np_core_depth_sprite_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard count>=0 else{throw Failure.presentation(count)}
        if Int(count)>depthSpriteFloats.count{
            depthSpriteFloats=Array(repeating:0,count:max(Int(count),depthSpriteFloats.count*2))
            count=depthSpriteFloats.withUnsafeMutableBufferPointer{np_core_depth_sprite_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        }
        guard count>=0,Int(count)<=depthSpriteFloats.count,count%54==0 else{throw Failure.inconsistentCount}
        return try depthSpriteFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))}
    }
    func withGoldFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var count=goldFloats.withUnsafeMutableBufferPointer{np_core_gold_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard count>=0 else{throw Failure.presentation(count)}
        if Int(count)>goldFloats.count{
            goldFloats=Array(repeating:0,count:max(Int(count),goldFloats.count*2))
            count=goldFloats.withUnsafeMutableBufferPointer{np_core_gold_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        }
        guard count>=0,Int(count)<=goldFloats.count else{throw Failure.inconsistentCount}
        if count>0{
            guard count>=516,goldFloats[0].isFinite,goldFloats[1].isFinite,goldFloats[0]>=0,goldFloats[0]<=64,
                  goldFloats[1]>=0,goldFloats[1]<=Float(count),goldFloats[2].isFinite,goldFloats[2]>=0,goldFloats[2]<=Float(count),Int(goldFloats[2])%21==0,
                  Int(count)==516+Int(goldFloats[1])*5+Int(goldFloats[2]) else{throw Failure.inconsistentCount}
        }
        return try goldFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))}
    }
    func withLanceFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var count=lanceFloats.withUnsafeMutableBufferPointer{np_core_lance_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard count>=0 else{throw Failure.presentation(count)}
        if Int(count)>lanceFloats.count{
            lanceFloats=Array(repeating:0,count:max(Int(count),lanceFloats.count*2))
            count=lanceFloats.withUnsafeMutableBufferPointer{np_core_lance_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        }
        guard count>=0,Int(count)<=lanceFloats.count else{throw Failure.inconsistentCount}
        if count>0{
            guard count>=4,lanceFloats[0].isFinite,lanceFloats[1].isFinite,lanceFloats[0]>=0,lanceFloats[1]>=0,
                  lanceFloats[0]<=Float(count),lanceFloats[1]<=Float(count),
                  Int(count)==4+Int(lanceFloats[0])*16+Int(lanceFloats[1])*8 else{throw Failure.inconsistentCount}
        }
        return try lanceFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))}
    }
    func withFractureAsset<R>(kind:Int32,part:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R{
        var address:UnsafeRawPointer?,length:Int32=0
        guard let lease=np_core_fracture_asset_open(handle,kind,part,&address,&length) else{throw Failure.inconsistentCount}
        defer{np_asset_close(lease)}
        guard let address,length>0 else{throw Failure.inconsistentCount}
        return try body(UnsafeRawBufferPointer(start:address,count:Int(length)))
    }
    func withFractureFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let count=fractureFloats.withUnsafeMutableBufferPointer{np_core_fracture_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard count>=0,Int(count)<=fractureFloats.count else{throw Failure.inconsistentCount}
        if count>0{
            guard count>=4,fractureFloats[0].isFinite,fractureFloats[1].isFinite,
                  fractureFloats[0]>=0,fractureFloats[0]<=3,fractureFloats[1]>=0,fractureFloats[1]<=156,
                  Int(count)==4+Int(fractureFloats[0])*488+Int(fractureFloats[1])*8 else{throw Failure.inconsistentCount}
        }
        return try fractureFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))}
    }
    func withBossEngines<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        let count=bossEngineFloats.withUnsafeMutableBufferPointer{np_core_boss_engine_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard count>=0,Int(count)<=bossEngineFloats.count,count==0 || (count>=32 && (count-16)%16==0) else{throw Failure.inconsistentCount}
        return try bossEngineFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))}
    }
    struct TransitionPolicy:Equatable{
        let level,craft,generation,flags:Int32
        var active:Bool{flags&1 != 0}
        var preload:Bool{flags&2 != 0}
        var keep:Bool{flags&4 != 0}
        var eligible:Bool{flags&8 != 0}
        var finale:Bool{flags&16 != 0}
    }
    func finaleEscortOffset()throws->Float{let x=np_core_finale_offset(handle);guard x.isFinite,x>=0 else{throw Failure.campaign(-1)};return x}
    func takeFinaleNew()throws->Bool{let result=np_core_take_finale_new(handle);guard result>=0 else{throw Failure.campaign(result)};return result==1}
    func language(_ choice:Int32 = -1)throws->Int32{let result=np_core_ui_language(handle,choice);guard (0...3).contains(result)else{throw Failure.campaign(result)};return result}
    func transitionPolicy()throws->TransitionPolicy{
        var v=[Int32](repeating:0,count:4)
        let n=v.withUnsafeMutableBufferPointer{np_transition_policy(handle,$0.baseAddress,4)}
        guard n==4,v[0]>=1,v[0]<=25,v[1]>=0,v[1]<=2,v[3]>=0,v[3]<=31 else{throw Failure.presentation(n)}
        return TransitionPolicy(level:v[0],craft:v[1],generation:v[2],flags:v[3])
    }
    func bindTransition(_ world:UnsafeMutableRawPointer)throws->Bool{
        let result=np_transition_bind(world,handle)
        guard result>=0 else{throw Failure.presentation(result)}
        return result==1
    }
    func transitionFrame(_ world:UnsafeMutableRawPointer,phase:Float,into rows:inout [Float])throws->Int{
        let n=rows.withUnsafeMutableBufferPointer{np_transition_frame(world,handle,phase,$0.baseAddress,Int32($0.count))}
        guard n>=0 else{throw Failure.presentation(n)}
        return Int(n)
    }
    func withBossFrame<R>(_ body:(UnsafeBufferPointer<Float>)throws->R)throws->R{
        var count=bossFloats.withUnsafeMutableBufferPointer{np_core_boss_frame_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        guard count>=0 else{throw Failure.presentation(count)}
        if Int(count)>bossFloats.count{
            bossFloats=Array(repeating:0,count:max(Int(count),max(4096,bossFloats.count*2)))
            count=bossFloats.withUnsafeMutableBufferPointer{np_core_boss_frame_read(handle,presentedPhase,$0.baseAddress,Int32($0.count))}
        }
        guard count>=0,Int(count)<=bossFloats.count,count==0 || (count>=16 && (count-16)%44==0) else{throw Failure.inconsistentCount}
        return try bossFloats.withUnsafeBufferPointer{try body(UnsafeBufferPointer(start:$0.baseAddress,count:Int(count)))}
    }

}


/// Read-only routing of original Game mode. A render key changes only when
/// the actual resource family/ship changes; pause and boss summaries do NOT
/// destroy the loaded scene because their original world must still render.
struct NP1160CampaignRoute:Equatable{
    enum Scene:Int32 {case menu=0,playing,paused,gameOver,shop,victory,tunnel,jump,intro,orbit,retired}
    enum Kind:Int32 {case menu,combat,service,arrival,orbit,jump,finale,retired}
    struct Key:Equatable,Hashable{
        let kind:Kind,level:Int32,ship:Int32
    }
    let mode:Scene,scene:Scene,level:Int32,ship:Int32,busy:Bool,revision:Int32,uiRevision:Int32
    let finale:Bool,intro:Bool,trophy:Bool,coop:Bool,target:Int32,entry:Int32,summary:Bool,bossArrival:Bool,secured:Bool
    init(_ a:[Int32])throws{
        guard a.count==16,let m=Scene(rawValue:a[0]),let s=Scene(rawValue:a[1]),(1...25).contains(a[2]),(0...2).contains(a[3]) else{throw NP1160NativeSession.Failure.campaign(-1)}
        mode=m;scene=s;level=a[2];ship=a[3];busy=a[4] != 0;revision=a[5];uiRevision=a[6]
        finale=a[7] != 0;intro=a[8] != 0;trophy=a[9] != 0;coop=a[10] != 0;target=a[11];entry=a[12];summary=a[13] != 0;bossArrival=a[14] != 0;secured=a[15] != 0
    }
    var key:Key{
        // A tunnel and trophy chamber share the boss mission's existing pass;
        // the finale is also rendered by that pass, including the tunnel sky.
        let kind:Kind
        switch scene{
        case .menu:kind = .menu
        case .shop:kind = .service
        case .intro:kind = .arrival
        case .orbit:kind = .orbit
        case .jump:kind = .jump
        case .retired,.paused:kind = .retired
        case .playing,.tunnel,.gameOver,.victory:kind = .combat
        }
        return Key(kind:kind,level:kind == .orbit ? 1:level,ship:ship)
    }
    var paused:Bool{mode == .paused}
    var lost:Bool{mode == .gameOver}
    /// Each rendered scene has a first-frame gate; a loading screen never
    /// advances combat/arrival or presents a stale scene under a new mission.
    func canAdvance(ready:Key?,active:Bool,menuOverlay:Bool)->Bool{
        if !active{return false}
        if paused && !busy{return false}
        if key.kind == .menu || key.kind == .service{return busy}
        if menuOverlay{return false}
        return ready==key
    }
}
