#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import GameController
import OSLog

/// Source MusicLibrary policy and original procedural music bank. Playback
/// remains the source AudioWorker, not a second mobile player or music asset.
struct NP1160MusicLibraryMenu: View {
    let core:NP1160NativeSession,audio:NP1160NativeAudioEngine
    let completed:()->Void,failed:(String)->Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var r=[Float](repeating:0,count:148)
    @State private var labels=[String](repeating:"",count:53)
    @State private var logo:UIImage?
    @State private var lastDpad:Int32=0
    @State private var lastA=false
    @State private var lastB=false
    @State private var finished=false
    @State private var revision:Int32 = -1
    #if targetEnvironment(simulator)
    @State private var nightTraceLogged=false
    @State private var allMusicIndex=0
    @State private var allMusicWaiting=false
    @State private var allMusicStarted=false
    @State private var allMusicLogTime=0.0
    #endif
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255)
    private func rect(_ i:Int)->CGRect{CGRect(x:CGFloat(r[i]),y:CGFloat(r[i+1]),width:CGFloat(r[i+2]),height:CGFloat(r[i+3]))}
    var body:some View {
        let count=19,focus=Int(r[1]),selected=focus<count ? max(0,focus):Int(r[2])
        ZStack(alignment:.topLeading){
            Color(red:11/255,green:20/255,blue:30/255)
            if let logo{Image(uiImage:logo).resizable().frame(width:205,height:44).position(x:142.5,y:31)}
            Canvas{c,_ in
                func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ color:Color,_ width:CGFloat=1){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(color),lineWidth:width)}
                func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ n:Int,_ color:Color,_ anchor:UnitPoint = .topLeading){c.draw(Text(s).font(NP1160UIFont.size(n)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)}
                line(40,64,1240,64,rule);line(40,64,136,64,pearl,2)
                text(labels[38],1240,22,0,muted,.topTrailing);text(labels[39],40,92,3,ink)
                line(40,151,1240,151,rule);line(40,652,1240,652,rule)
                text(labels[40],40,157,0,muted);text(labels[41],638,157,0,muted)
                for i in 0..<22{let b=rect(18+6*i);line(b.minX,b.maxY,b.maxX,b.maxY,rule)}
                if r[8]>0{let b=rect(12),p=Path(roundedRect:b,cornerRadius:min(11,b.height*0.5));c.fill(p,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)));c.stroke(p,with:.color(pearl.opacity(191/255)),lineWidth:1)}
                for i in 0..<19{let b=rect(18+6*i);text(labels[i],b.minX+15,b.midY,0,focus==i ? pearl:ink,.leading);text(labels[i+19],b.maxX-15,b.midY,0,muted,.trailing)}
                text(labels[42],638,192,3,ink)
                if labels[44].isEmpty{text(labels[43],638,268,2,ink)}else{text(labels[43],638,250,2,ink);text(labels[44],638,292,1,ink)}
                text(labels[45],638,325,1,muted);text(labels[46],638,370,1,ink)
                line(638,411,1238,411,rule);text(labels[47],638,430,0,ink);text(labels[48],638,463,0,muted)
                for i in 19..<22{let b=rect(18+6*i);text(labels[49+i-19],b.minX+15,b.midY,1,focus==i ? pearl:ink,.leading)}
                text(labels[52],185,680,0,muted)
            }.frame(width:1280,height:720)
            ForEach(0..<22,id:\.self){i in
                let b=rect(18+6*i)
                Button{step(action:4,x:Float(b.midX),y:Float(b.midY))}label:{Color.clear.contentShape(Rectangle()).frame(width:b.width,height:b.height)}
                    .buttonStyle(.plain).accessibilityLabel(i<19 ? labels[i]:labels[49+i-19]).position(x:b.midX,y:b.midY)
            }
        }.frame(width:1280,height:720).onAppear{
            do{
                logo=try NP1160MenuLogo.load()
                step(action:1)
                #if targetEnvironment(simulator)
                if ProcessInfo.processInfo.environment["NP1160_TEST_NIGHT_TRACE"]=="1"{
                    let b=rect(18+6*17);step(action:4,x:Float(b.midX),y:Float(b.midY))
                }else if ProcessInfo.processInfo.environment["NP1160_TEST_ALL_MUSIC"]=="1"{
                    Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ALL_MUSIC_MENU_APPEARED")
                }
                #endif
            }catch{failed(String(describing:error))}
        }.onDisappear{
            if !finished{
                if let last=try? core.musicFrame(seconds:ProcessInfo.processInfo.systemUptime,action:2,key:27){try? audio.core.update(core:core,presented:false,preview:Int32(last[5]),revision:Int32(last[6]))}
            }
        }.onReceive(tick){_ in
            guard !finished else{return}
            var key:Int32=0
            if let pad=GCController.current?.extendedGamepad{
                let d:Int32=pad.dpad.up.isPressed ? 38:pad.dpad.down.isPressed ? 40:pad.dpad.left.isPressed ? 37:pad.dpad.right.isPressed ? 39:0
                let a=pad.buttonA.isPressed,b=pad.buttonB.isPressed
                if d != 0 && d != lastDpad{key=d};if a && !lastA{key=13};if b && !lastB{key=27}
                lastDpad=d;lastA=a;lastB=b
            }else{lastDpad=0;lastA=false;lastB=false}
            step(action:key==0 ? 0:2,key:key)
        }
    }
    private func step(action:Int32,key:Int32=0,x:Float=0,y:Float=0){
        guard !finished else{return}
        do{
            r=try core.musicFrame(seconds:ProcessInfo.processInfo.systemUptime,action:action,key:key,x:x,y:y,reduced:reduced)
            try audio.core.update(core:core,presented:false,preview:Int32(r[5]),revision:Int32(r[6]))
            if r[10]>0{try audio.core.control(.menuCue)}
            if action != 0 || Int32(r[6]) != revision {
                labels=try (0..<53).map{try core.musicText(Int32($0))};revision=Int32(r[6])
            }else{
                labels[47]=try core.musicText(47);labels[48]=try core.musicText(48)
                if Int(r[3])>=0,Int(r[3])<19{labels[19+Int(r[3])]=try core.musicText(19+Int32(r[3]))}
            }
            #if targetEnvironment(simulator)
            if ProcessInfo.processInfo.environment["NP1160_TEST_NIGHT_TRACE"]=="1"{
                let state=try audio.core.state()
                if state.failed{throw NP1160NativeAudioSession.Failure.detail(audio.core.failureDescription())}
                if !nightTraceLogged && r[3]==17 && r[5]==18 && state.playing &&
                    ["ODSŁUCH","PREVIEW","VORHÖREN","ПРОСЛУШИВАНИЕ"].contains(labels[36].uppercased()) &&
                    labels[47].contains("NIGHT TRACE") && labels[47].contains("·") && !labels[47].hasSuffix("0:00"){
                    nightTraceLogged=true
                    Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_NIGHT_TRACE_PREVIEW_READY \(labels[47],privacy:.public)")
                }
            }
            if ProcessInfo.processInfo.environment["NP1160_TEST_ALL_MUSIC"]=="1" && allMusicIndex<19 && !allMusicWaiting {
                let state=try audio.core.state()
                if state.failed{throw NP1160NativeAudioSession.Failure.detail(audio.core.failureDescription())}
                let now=ProcessInfo.processInfo.systemUptime
                if now-allMusicLogTime>=10 {
                    allMusicLogTime=now
                    Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ALL_MUSIC_STATE index=\(allMusicIndex,privacy:.public) ready=\(state.ready,privacy:.public) work=\(state.work,privacy:.public) playing=\(state.playing,privacy:.public) queued=\(state.queued,privacy:.public) selected=\(Int(r[3]),privacy:.public) preview=\(Int(r[5]),privacy:.public) text=\(labels[47],privacy:.public)")
                }
                if !allMusicStarted && state.ready {
                    allMusicStarted=true;allMusicWaiting=true
                    DispatchQueue.main.async {guard !finished else{return};let b=rect(18);allMusicWaiting=false;step(action:4,x:Float(b.midX),y:Float(b.midY))}
                }
                if allMusicStarted && Int(r[3])==allMusicIndex && r[4]>0 && state.playing &&
                    ["ODSŁUCH","PREVIEW","VORHÖREN","ПРОСЛУШИВАНИЕ"].contains(labels[19+allMusicIndex].uppercased()) &&
                    labels[47].contains("·") && !labels[47].hasSuffix("0:00") {
                    Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_MUSIC_TRACK_READY index=\(allMusicIndex,privacy:.public) \(labels[47],privacy:.public)")
                    allMusicIndex+=1
                    if allMusicIndex==19 {
                        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ALL_MUSIC_NATIVE_PREVIEW_READY count=19")
                    }else{
                        allMusicWaiting=true
                        DispatchQueue.main.async {
                            guard !finished else{return}
                            let b=rect(18+6*allMusicIndex)
                            allMusicWaiting=false
                            step(action:4,x:Float(b.midX),y:Float(b.midY))
                        }
                    }
                }
            }
            #endif
            if r[0]==0{finished=true;completed()}
        }catch{failed(String(describing:error))}
    }
}
#endif
