#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import GameController

/// Existing NP1160 ship selection and unified shop. Not a new hangar scene.
struct NP1160EquipmentMenu: View {
    let core: NP1160NativeSession
    let audio: NP1160NativeAudioEngine
    let page: Int32 // 0 ship selection, 1 store
    let completed: () -> Void
    let back: () -> Void
    let failed: (String) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.np1160Insets) private var insets
    @State private var r=[Float](repeating:0,count:120)
    @State private var labels=[String](repeating:"",count:38)
    @State private var logo:UIImage?
    @State private var art:UIImage?
    @State private var lastDpad:Int32=0
    @State private var lastAccept=false
    @State private var lastBack=false
    @State private var lastMode=false
    @State private var lastL=false
    @State private var lastR=false
    @State private var finished=false
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255)
    private func rect(_ i:Int)->CGRect{CGRect(x:CGFloat(r[i]),y:CGFloat(r[i+1]),width:CGFloat(r[i+2]),height:CGFloat(r[i+3]))}
    var body:some View {
        GeometryReader { g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale),ship=Int(r[2]),cat=Int(r[15]),count=Int(r[16]),row=Int(r[17]),focus=Int(r[18])
            ZStack {
                Color(red:11/255,green:20/255,blue:30/255)
                ZStack(alignment:.topLeading) {
                    Color(red:11/255,green:20/255,blue:30/255)
                    if page==0,let art {
                        // Source MainArt229 crop (455,0,825,720), scaled to the original page.
                        GeometryReader { _ in
                            Image(uiImage:art).resizable().frame(width:1280*1280/825,height:720).offset(x:-455*1280/825)
                        }.frame(width:1280,height:720).clipped()
                        Color(red:5/255,green:8/255,blue:12/255).opacity(168/255)
                    }
                    if page==1,let logo { Image(uiImage:logo).resizable().frame(width:205,height:44).position(x:142.5,y:31) }
                    Canvas { c,_ in paint(c,ship:ship,cat:cat,count:count,focus:focus)
                    }.frame(width:1280,height:720)
                    if page==0 {
                        ForEach(0..<3,id:\.self) { i in
                            let b=rect(34+6*i)
                            NP1160HomeCraftPreview(ship:i,failed:failed,center:SIMD2(Float(b.midX),Float(b.minY+170)),logicalSize:SIMD2(278,134),craftScale:48,roll:-18,pitch:43,yaw:5,wobble:0,plume:0.15)
                                .frame(width:278,height:134).position(x:b.midX,y:b.minY+170).allowsHitTesting(false)
                        }
                    }else if count>0 && cat==4 {
                        let b=rect(28)
                        NP1160HomeCraftPreview(ship:row,failed:failed,center:SIMD2(Float(b.midX),Float(b.midY-12)),logicalSize:SIMD2(590,219),craftScale:row==0 ? 90:row==1 ? 70:77)
                            .frame(width:b.width,height:b.height).position(x:b.midX,y:b.midY-12).allowsHitTesting(false)
                    }else if count>0 {
                        Text(labels[31]).font(NP1160UIFont.size(1)).foregroundColor(ink).multilineTextAlignment(.leading)
                            .frame(width:590,height:110,alignment:.topLeading).position(x:945,y:381).allowsHitTesting(false)
                    }
                    ForEach(0..<(page==0 ? 6:14),id:\.self) { i in
                        if r[33+6*i]>0 {
                            let b=rect(34+6*i)
                            Button { step(action:4,x:Float(b.midX),y:Float(b.midY)) } label: {Color.clear.contentShape(Rectangle()).frame(width:b.width,height:b.height)}
                                .buttonStyle(.plain).accessibilityLabel(buttonLabel(i))
                                .position(x:b.midX,y:b.midY)
                        }
                    }
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k).position(layout.point(640,360,.center))
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear{
            do {
                guard NP1160UIFont.loaded else { throw NP1160NativeSession.Failure.create }
                if page==0{art=UIImage(data:try NP1160NativeAssets.ownedData(.mainArt))}
                else{
                    logo=try NP1160MenuLogo.load()
                }
                step(action:1)
            }catch{failed(String(describing:error))}
        }.onReceive(tick){_ in
            guard !finished else{return}
            var key:Int32=0
            if let pad=GCController.current?.extendedGamepad{
                let d:Int32=pad.dpad.up.isPressed ? 38:pad.dpad.down.isPressed ? 40:pad.dpad.left.isPressed ? 37:pad.dpad.right.isPressed ? 39:0
                let a=pad.buttonA.isPressed,b=pad.buttonB.isPressed,m=pad.rightThumbstickButton?.isPressed ?? false
                let l=pad.leftShoulder.isPressed,rr=pad.rightShoulder.isPressed
                if d != 0 && d != lastDpad{key=d};if a && !lastAccept{key=13};if b && !lastBack{key=27}
                if page==0 && m && !lastMode{key=9};if page==1 && l && !lastL{key=33};if page==1 && rr && !lastR{key=34}
                lastDpad=d;lastAccept=a;lastBack=b;lastMode=m;lastL=l;lastR=rr
            }else{lastDpad=0;lastAccept=false;lastBack=false;lastMode=false;lastL=false;lastR=false}
            step(action:key==0 ? 0:2,key:key)
        }
    }
    private func buttonLabel(_ i:Int)->String{
        if page==0{let index:Int=i<3 ? i*5:i==3 ? 20:i==4 ? 22:23;return labels[index]}
        if i<6{return labels[i]};if i<12{return labels[6+3*(i-6)]};return labels[i==12 ? 34:36]
    }
    private func paint(_ c:GraphicsContext,ship:Int,cat:Int,count:Int,focus:Int){
                        func fill(_ b:CGRect,_ color:Color){c.fill(Path(b),with:.color(color))}
                        func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ color:Color,_ width:CGFloat=1){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(color),lineWidth:width)}
                        func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:Int,_ color:Color,_ anchor:UnitPoint = .topLeading){c.draw(Text(s).font(NP1160UIFont.size(size)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)}
                        if page==0 {
                            let pale=Color(red:238/255,green:231/255,blue:219/255),soft=Color(red:208/255,green:207/255,blue:203/255)
                            let gold=Color(red:246/255,green:211/255,blue:168/255),accent=Color(red:236/255,green:232/255,blue:123/255)
                            fill(CGRect(x:0,y:0,width:1280,height:108),Color.black.opacity(188/255))
                            fill(CGRect(x:0,y:575,width:1280,height:145),Color.black.opacity(156/255))
                            text(labels[15],86,42,2,pale);text(labels[16],92,89,0,gold)
                            text(labels[17],86,142,3,pale);text(labels[18],88,193,0,soft)
                            for i in 0..<3 {
                                let b=rect(34+6*i),selected=i==ship
                                fill(b,selected ? Color(red:16/255,green:24/255,blue:33/255).opacity(222/255):Color(red:7/255,green:11/255,blue:16/255).opacity(205/255))
                                c.stroke(Path(b),with:.color(selected ? gold:soft.opacity(0.35)),lineWidth:1)
                                line(b.minX,b.minY,b.minX,b.maxY,selected ? gold:accent,2)
                                if selected {fill(CGRect(x:b.minX,y:b.minY,width:b.width,height:54),gold.opacity(46/255))}
                                text(labels[5*i],b.midX,b.minY+24,2,pale,.top)
                                text(labels[5*i+1],b.midX,b.minY+71,0,soft,.top)
                                text(labels[5*i+2],b.minX+18,b.minY+228,1,pale)
                                text(labels[5*i+3],b.minX+18,b.minY+272,0,pale)
                                text(labels[5*i+4],b.minX+18,b.minY+304,0,soft)
                                if selected{text(labels[19],b.minX+17,b.maxY-29,0,gold)}
                            }
                            fill(rect(52),Color.black.opacity(214/255));fill(rect(58),Color.black.opacity(214/255));fill(rect(64),accent.opacity(236/255))
                            text(labels[20],106,610,1,pale);text(labels[21],106,642,0,soft)
                            text(labels[22],493,617,1,pale);text(labels[23],806,617,1,Color.black)
                            text(labels[24],86,691,0,soft);text(labels[25],705,691,0,soft)
                        }else{
                            line(40,64,1240,64,rule);line(40,64,136,64,pearl,2)
                            text(labels[24],1240,22,0,muted,.topTrailing);text(labels[25],40,92,3,ink)
                            text(labels[26],1230,110,0,muted,.topTrailing)
                            line(40,151,1240,151,rule);line(40,652,1240,652,rule)
                            text(labels[27],40,219,0,muted);text(labels[28],650,219,0,muted)
                            for i in 0..<14 where i<6 || i==13 || (count>0 && (i==12 || i-6<count)){
                                let b=rect(34+6*i);line(b.minX,b.maxY,b.maxX,b.maxY,rule)
                            }
                            if r[21]>0{
                                let b=rect(24),p=Path(roundedRect:b,cornerRadius:min(11,b.height*0.5))
                                c.fill(p,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)))
                                c.stroke(p,with:.color(Color(red:244/255,green:240/255,blue:232/255).opacity(191/255)),lineWidth:1)
                            }
                            for i in 0..<6{
                                let b=rect(34+6*i)
                                text(labels[i],b.minX+15,b.midY,0,focus==i ? pearl:ink,.leading)
                            }
                            for i in 0..<max(0,min(6,count)){
                                let b=rect(34+6*(i+6)),chosen=focus==i+6
                                text(labels[6+3*i],b.minX+15,b.minY+8,0,chosen ? pearl:ink)
                                text(labels[7+3*i],b.minX+15,b.minY+30,0,chosen ? pearl:muted)
                                text(labels[8+3*i],b.maxX-15,b.minY+30,0,chosen ? pearl:ink,.topTrailing)
                            }
                            if count>0{
                                text(labels[29],650,245,1,ink);text(labels[30],650,277,0,muted)
                                if cat==4 { text(labels[31],650,530,0,ink) }
                                else {
                                    text(labels[32],650,450,0,muted);text(labels[33],650,480,1,ink)
                                }
                                let b=rect(34+6*12)
                                text(labels[34],b.minX+15,b.midY,1,r[19]>0 ? (focus==12 ? pearl:ink):muted,.leading)
                            }
                            text(labels[35],650,629,0,muted)
                            let b=rect(34+6*13);text(labels[36],b.minX+15,b.midY,1,focus==13 ? pearl:ink,.leading)
                            text(labels[37],195,683,0,muted)
                        }
    }
    private func step(action:Int32,key:Int32=0,x:Float=0,y:Float=0){
        guard !finished else{return}
        do{
            r=try core.equipmentFrame(seconds:ProcessInfo.processInfo.systemUptime,page:page,action:action,key:key,x:x,y:y,reduced:reduced)
            if action != 0 || labels[0].isEmpty{
                let v=try (0..<(page==0 ? 26:38)).map{try core.equipmentText(page:page,index:Int32($0))}
                labels=v+Array(repeating:"",count:38-v.count)
            }
            if r[23]>0{try audio.core.control(.menuCue)}
            if r[6]>0{finished=true;completed()}else if r[0]==0{finished=true;back()}
        }catch{failed(String(describing:error))}
    }
}
#endif
