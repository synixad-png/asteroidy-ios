#if NP1160_NATIVE_CORE
import SwiftUI
import GameController

/// Source NP1160 post-mission service catalogue. All actions run on the
/// shared campaign session; no parallel mobile currency or unlock model.
struct NP1160PostShopMenu: View {
    let core: NP1160NativeSession
    let audio: NP1160NativeAudioEngine
    let changed: () -> Void
    let failed: (String) -> Void
    var tunnelRequired=false
    var tunnelReady=false
    private var waitingForTunnel:Bool{tunnelRequired && !tunnelReady}
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.np1160Insets) private var insets
    @State private var r=[Float](repeating:0,count:128)
    @State private var t=[String](repeating:"",count:45)
    @State private var last:Int32=0
    @State private var repeatAt=0.0
    @State private var finished=false
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255), muted=Color(red:169/255,green:188/255,blue:203/255), pearl=Color(red:1,green:250/255,blue:242/255)
    private func rect(_ i:Int)->CGRect{CGRect(x:CGFloat(r[i]),y:CGFloat(r[i+1]),width:CGFloat(r[i+2]),height:CGFloat(r[i+3]))}
    var body:some View {
        GeometryReader { g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale), focus=Int(r[4]), ship=Int(r[2])
            ZStack{
                Color(red:11/255,green:20/255,blue:30/255)
                ZStack(alignment:.topLeading){
                    Color(red:11/255,green:20/255,blue:30/255)
                    Canvas { c,_ in
                        func text(_ id:Int,_ x:CGFloat,_ y:CGFloat,_ size:Int,_ color:Color,_ anchor:UnitPoint = .topLeading){c.draw(Text(t[id]).font(NP1160UIFont.size(size)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)}
                        func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(muted.opacity(0.45)),lineWidth:1)}
                        text(24,40,92,3,ink);text(25,1240,22,0,muted,.topTrailing)
                        line(40,64,1240,64);line(40,151,1240,151);line(40,652,1240,652)
                        text(26,40,168,0,muted);text(27,40,192,1,ink)
                        text(28,40,365,1,ink);text(29,40,400,0,muted);text(30,40,428,0,ink);text(31,40,456,0,muted);text(32,40,486,0,muted);text(41,40,574,0,muted)
                        text(33,340,168,0,muted);text(34,890,168,0,muted);text(35,890,206,1,ink);text(37,890,430,1,ink);text(38,890,465,0,muted)
                        for i in 0..<16 where r[32+6*i]>0{let b=rect(34+6*i);line(b.minX,b.maxY,b.maxX,b.maxY)}
                        if r[18]>0{
                            let j=rect(24),p=Path(roundedRect:j,cornerRadius:min(11,j.height*0.5))
                            c.fill(p,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)));c.stroke(p,with:.color(pearl.opacity(191/255)),lineWidth:1)
                        }
                        for i in 0..<12{let b=rect(34+6*i);text(i*2,b.minX+12,b.midY,0,focus==i ? pearl:ink,.leading);text(i*2+1,b.maxX-12,b.midY,0,focus==i ? pearl:muted,.trailing)}
                        for (i,id) in [(12,43),(13,42),(14,39),(15,40)] where r[32+6*i]>0{
                            let b=rect(34+6*i);text(id,b.minX+15,b.midY,1,r[33+6*i]>0 ? (focus==i ? pearl:ink):muted,.leading)
                        }
                        text(44,40,681,0,muted)
                    }.frame(width:1280,height:720)
                    NP1160HomeCraftPreview(ship:ship,failed:failed,center:SIMD2(170,290),logicalSize:SIMD2(270,130),craftScale:ship==0 ? 56:ship==1 ? 44:48,roll:-24,pitch:51,yaw:8,wobble:12,plume:0.22)
                        .frame(width:270,height:130).position(x:170,y:290).allowsHitTesting(false)
                    Text(t[36]).font(NP1160UIFont.size(0)).foregroundColor(ink).multilineTextAlignment(.leading)
                        .frame(width:350,height:150,alignment:.topLeading).position(x:1065,y:340).allowsHitTesting(false)
                    ForEach(0..<16,id:\.self){i in
                        if r[33+6*i]>0{
                            let b=rect(34+6*i)
                            Button{step(4,x:Float(b.midX),y:Float(b.midY))}label:{Color.clear.contentShape(Rectangle()).frame(width:b.width,height:b.height)}
                                .buttonStyle(.plain).accessibilityLabel(t[i<12 ? i*2:i==12 ? 43:i==13 ? 42:i==14 ? 39:40])
                                .accessibilityIdentifier(i==12 ? "np1160.service.continue":"np1160.service.item.\(i)")
                                .disabled(i==12 && waitingForTunnel).position(x:b.midX,y:b.midY)
                            if i==12 && waitingForTunnel{
                                ProgressView().tint(pearl).position(x:b.maxX-20,y:b.midY).allowsHitTesting(false)
                            }
                        }
                    }
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k).position(layout.point(640,360,.center))
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear{step(1)}.onReceive(tick){_ in
            var key:Int32=0
            let now=ProcessInfo.processInfo.systemUptime
            if let pad=GCController.current?.extendedGamepad{
                let d=pad.dpad, s=pad.leftThumbstick
                key=pad.buttonB.isPressed ? 27:pad.buttonA.isPressed ? 13:pad.buttonY.isPressed ? 9:pad.buttonMenu.isPressed ? 6:d.up.isPressed || s.yAxis.value>0.55 ? 38:d.down.isPressed || s.yAxis.value < -0.55 ? 40:d.left.isPressed || s.xAxis.value < -0.55 ? 37:d.right.isPressed || s.xAxis.value>0.55 ? 39:0
            }
            let send=key != 0 && (key != last || ((37...40).contains(key) && now>=repeatAt))
            if send{repeatAt=now+0.22}
            last=key
            // START and selected Continue must wait for the real source route.
            let blocked=waitingForTunnel && (key==6 || (key==13 && Int(r[4])==12))
            step(send && !blocked ? 2:0,key:key)
        }
    }
    private func step(_ action:Int32,key:Int32=0,x:Float=0,y:Float=0){
        guard !finished else{return}
        do{
            r=try core.postShopFrame(seconds:ProcessInfo.processInfo.systemUptime,action:action,key:key,x:x,y:y,reduced:reduced)
            if action != 0 || t[24].isEmpty{t=try (0..<45).map{try core.postShopText(index:Int32($0))}}
            if r[20]>0{try audio.core.control(.menuCue)}
            // A deferred PC scene transition can refuse entry if its source
            // isn't prepared. Only the actual native mode change ends input.
            if r[0] != 4{finished=true;changed()}else if action != 0 && r[7]>0{changed()}
        }catch{finished=true;failed(String(describing:error))}
    }
}
#endif
