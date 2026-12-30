#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import GameController
import OSLog

/// Touch projection of the original PC DEV rows and arrival picker. All actions
/// execute the original Game.DevClick/DevInput and original preview clock.
struct NP1160DevMenu:View {
    let core:NP1160NativeSession,audio:NP1160NativeAudioEngine
    let completed:(Bool)->Void,failed:(String)->Void
    @State private var perfCopied=false
    @State private var profileEnabled=NP1160RenderPassProfiler.enabled
    @Environment(\.np1160Insets) private var perfInsets
    @State private var r=[Float](repeating:0,count:144)
    @State private var labels=[String](repeating:"",count:45)
    @State private var logo:UIImage?
    @State private var previewCore:NP1160NativeSession?
    @State private var previewDriver:NP1160FrameDriver?
    @State private var previewRoute:NP1160CampaignRoute?
    @State private var previewReady=false
    @State private var finished=false
    @State private var lastKey:Int32=0
    #if targetEnvironment(simulator)
    @State private var simulatorMenuLogged=false
    @State private var simulatorPreviewLogged=false
    @State private var simulatorPreviewStart=0.0
    #endif
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255)
    private func box(_ b:Int)->CGRect{CGRect(x:CGFloat(r[b]),y:CGFloat(r[b+1]),width:CGFloat(r[b+2]),height:CGFloat(r[b+3]))}
    var body:some View {
        ZStack{
            Color(red:11/255,green:20/255,blue:30/255)
            if let d=previewDriver,let route=previewRoute,r[2]>0 {
                NP1160CampaignMetalHost(driver:d,route:route,ready:{_ in DispatchQueue.main.async{previewReady=true}},presented:{},displayed:{_ in},failed:failed).ignoresSafeArea()
                if !previewReady{ProgressView().tint(.white)}
                VStack{Spacer();HStack{Spacer();Button(labels[44]){step(action:3,key:27)}.font(NP1160UIFont.size(1)).foregroundStyle(pearl).padding(18).background(.black.opacity(0.65),in:Capsule()).padding(18)}}
            }else{
                GeometryReader{g in
                    let k=min(g.size.width/1280,g.size.height/720)
                    ZStack(alignment:.topLeading){
                        Color(red:11/255,green:20/255,blue:30/255)
                        if let logo{Image(uiImage:logo).resizable().frame(width:205,height:44).position(x:142.5,y:31)}
                        Canvas{c,_ in
                            func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ cl:Color,_ w:CGFloat=1){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(cl),lineWidth:w)}
                            func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ n:Int,_ cl:Color,_ anchor:UnitPoint = .topLeading){c.draw(Text(s).font(NP1160UIFont.size(n)).foregroundColor(cl),at:CGPoint(x:x,y:y),anchor:anchor)}
                            line(40,64,1240,64,rule);line(40,64,136,64,pearl,2)
                            text(labels[40],266,22,0,ink);text(labels[41],145,112,3,ink)
                            let count=min(16,max(0,Int(r[5])))
                            for row in 0..<count {
                                let b=16+8*row,rect=box(b+1),isSelected=r[b+5]>0
                                if isSelected{let p=Path(roundedRect:rect,cornerRadius:min(11,rect.height/2));c.fill(p,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)));c.stroke(p,with:.color(pearl.opacity(191/255)),lineWidth:1)}
                                line(rect.minX,rect.maxY,rect.maxX,rect.maxY,rule)
                                text(labels[2*row],rect.minX+20,rect.midY,0,isSelected ? pearl:ink,.leading)
                                if r[b+6]>=0 {
                                    let x:CGFloat=670,y=rect.midY,t=CGFloat(r[b+6]);line(x,y,x+420,y,rule,5);line(x,y,x+420*t,y,pearl,5);c.fill(Path(ellipseIn:CGRect(x:x+420*t-6,y:y-6,width:12,height:12)),with:.color(pearl));text(labels[2*row+1],650,y,0,pearl,.trailing)
                                }else{text("‹ "+labels[2*row+1]+" ›",rect.maxX-20,rect.midY,0,isSelected ? pearl:muted,.trailing)}
                            }
                            line(40,668,1240,668,rule);text(labels[43],40,684,0,muted)
                        }.frame(width:1280,height:720)
                        if r[1]==0{let a=box(12);Button(labels[42]){step(action:2,x:Float(a.midX),y:Float(a.midY))}.font(NP1160UIFont.size(0)).foregroundStyle(pearl).frame(width:a.width,height:a.height).background(rule.opacity(0.3),in:Capsule()).position(x:a.midX,y:a.midY)}
                        ForEach(0..<min(16,max(0,Int(r[5]))),id:\.self){row in
                            let b=16+8*row,a=box(b+1)
                            if r[b+6]>=0{
                                Color.clear.contentShape(Rectangle()).frame(width:420,height:a.height).position(x:880,y:a.midY).gesture(DragGesture(minimumDistance:0).onChanged{v in step(action:2,x:Float(670+max(0,min(420,v.location.x))),y:Float(a.midY))})
                            }else{
                                HStack(spacing:0){Button{step(action:2,x:Float(a.minX+100),y:Float(a.midY))}label:{Color.clear.contentShape(Rectangle()).frame(width:a.width/2,height:a.height)}.accessibilityLabel(labels[2*row]+" ‹");Button{step(action:2,x:Float(a.maxX-100),y:Float(a.midY))}label:{Color.clear.contentShape(Rectangle()).frame(width:a.width/2,height:a.height)}.accessibilityLabel(labels[2*row]+" ›")}.buttonStyle(.plain).position(x:a.midX,y:a.midY)
                            }
                        }
                    }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k).frame(maxWidth:.infinity,maxHeight:.infinity)
                    .overlay(alignment:.topTrailing){
                        HStack(spacing:5){
                            Button(profileEnabled ? "PROFILE ON":"PROFILE OFF"){
                                profileEnabled.toggle();NP1160RenderPassProfiler.enabled=profileEnabled
                            }.font(NP1160UIFont.size(0)).foregroundStyle(pearl)
                                .frame(minWidth:110,minHeight:44).background(.black.opacity(0.65),in:Capsule())
                            Button(perfCopied ? "COPIED":"COPY PERF"){
                            let build=Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
                            let header="NP1160 build "+build+" | "+UIDevice.current.model+" | iOS "+UIDevice.current.systemVersion
                            let rows=NP1160CombatPerformanceMeter.report()
                            UIPasteboard.general.string=header+"\n"+(rows.isEmpty ? "No combat samples yet":rows)
                            perfCopied=true
                        }.font(NP1160UIFont.size(0)).foregroundStyle(pearl)
                            .frame(minWidth:110,minHeight:44).background(.black.opacity(0.65),in:Capsule())
                            .accessibilityIdentifier("np1160.dev.copyPerformance")
                        }.padding(.top,max(5,CGFloat(perfInsets.top))).padding(.trailing,max(12,CGFloat(perfInsets.right)+8))
                    }
                }.ignoresSafeArea()
            }
        }.ignoresSafeArea().onAppear{do{logo=try NP1160MenuLogo.load();step()}catch{failed(String(describing:error))}}
        .onReceive(tick){_ in
            guard !finished else{return}
            var key:Int32=0
            if let p=GCController.current?.extendedGamepad{
                key=p.dpad.up.isPressed ? 38:p.dpad.down.isPressed ? 40:p.dpad.left.isPressed ? 37:p.dpad.right.isPressed ? 39:p.buttonA.isPressed ? 13:p.buttonB.isPressed ? 27:p.buttonY.isPressed ? 9:0
            }
            if key != 0 && key != lastKey{step(action:3,key:key)}else{step()};lastKey=key
        }.onDisappear{if !finished{_ = try? core.devFrame(seconds:ProcessInfo.processInfo.systemUptime,action:4)}}
    }
    private func step(action:Int32=0,key:Int32=0,x:Float=0,y:Float=0){
        guard !finished else{return}
        do {
            let old=r;r=try core.devFrame(seconds:ProcessInfo.processInfo.systemUptime,action:action,key:key,x:x,y:y,advance:previewReady)
            if r[0]==0{finished=true;completed(r[4]>0);return}
            if r[2]>0{
                if previewCore==nil{let p=try NP1160NativeSession(devPreviewFrom:core);_ = try p.settings(.load);previewReady=false;previewCore=p;previewDriver=NP1160FrameDriver(core:p);previewRoute=try p.campaignRoute()}
            }else if previewCore != nil{previewReady=false;previewRoute=nil;previewDriver=nil;previewCore=nil}
            if old != r || labels[40].isEmpty{
                for i in 0..<min(16,max(0,Int(r[5]))){labels[2*i]=try core.devText(Int32(2*i));labels[2*i+1]=try core.devText(Int32(2*i+1))}
                for i in 40...44{labels[i]=try core.devText(Int32(i))}
            }
            #if targetEnvironment(simulator)
            if ProcessInfo.processInfo.environment["NP1160_TEST_DEV_TOUCH"]=="1"{
                if !simulatorMenuLogged && r[0]>0 && r[1]==0 && r[2]==0 && !labels[40].isEmpty{
                    simulatorMenuLogged=true
                    Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_DEV_TOUCH_MENU_READY rows=\(Int(r[5]),privacy:.public)")
                    DispatchQueue.main.asyncAfter(deadline:.now()+2){guard !finished else{return};let b=box(12);step(action:2,x:Float(b.midX),y:Float(b.midY));if r[1]>0{let a=box(16+2*8+1);step(action:2,x:Float(a.midX),y:Float(a.midY))}}
                }
                if previewReady && !simulatorPreviewLogged && r[2]>0{
                    if simulatorPreviewStart==0{simulatorPreviewStart=ProcessInfo.processInfo.systemUptime}
                    if ProcessInfo.processInfo.systemUptime-simulatorPreviewStart>=1{
                        simulatorPreviewLogged=true
                        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_DEV_TOUCH_PREVIEW_GPU_READY")
                    }
                }
            }
            #endif
        }catch{failed(String(describing:error))}
    }
}
#endif

