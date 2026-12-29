#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import GameController
import OSLog
/// Source UiNew860: fixed controls, draft and save confirmation owned by
/// the actual CoreSession; no separate mobile save or campaign start rules.
struct NP1160NewGameMenu:View{
    let core:NP1160NativeSession,audio:NP1160NativeAudioEngine
    let completed:()->Void,back:()->Void,failed:(String)->Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.np1160Insets) private var insets
    @State private var r=[Float](repeating:0,count:88)
    @State private var captions=[String](repeating:"",count:22)
    @State private var logo:UIImage?
    @State private var textKey=""
    @State private var lastDpad=0
    @State private var lastAccept=false
    @State private var lastBack=false
    @State private var finished=false
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255)
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale),modal=r[1]>0
            ZStack{
                Color(red:11/255,green:20/255,blue:30/255)
                ZStack(alignment:.topLeading){
                    if let logo{Image(uiImage:logo).resizable().frame(width:205,height:44).scaleEffect(k).frame(width:205*k,height:44*k).position(layout.point(142.5,31,.topLeft))}
                    Canvas{context,_ in
                        func edge(_ x:CGFloat,_ y:CGFloat)->NP1160HUDViewport.Anchor{
                            if y<152{return x>800 ? .topRight:.topLeft}
                            if y>=652{return x>=495 ? .bottomRight:.bottomLeft}
                            return .center
                        }
                        func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ color:Color,_ width:CGFloat=1){
                            var p=Path()
                            let a=layout.point(Double(x),Double(y),edge(x,y)),b=layout.point(Double(x2),Double(y2),edge(x2,y2))
                            p.move(to:a);p.addLine(to:b);context.stroke(p,with:.color(color),lineWidth:width*k)
                        }
                        func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ n:Int,_ color:Color,_ anchor:UnitPoint = .topLeading){
                            let q=layout.context(context,edge(x,y))
                            q.draw(Text(s).font(NP1160UIFont.size(n)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)
                        }
                        func bounds(_ i:Int)->CGRect{CGRect(x:CGFloat(r[i]),y:CGFloat(r[i+1]),width:CGFloat(r[i+2]),height:CGFloat(r[i+3]))}
                        func row(_ rect:CGRect,_ label:String,_ selected:Bool,_ mark:Bool=false){
                            let rowAnchor:NP1160HUDViewport.Anchor=rect.midY>=652 ? .bottomLeft:.center
                            let q=layout.context(context,rowAnchor)
                            NP1160HudPainter.line(q,rect.minX,rect.maxY,rect.maxX,rect.maxY,rule)
                            q.draw(Text(label).font(NP1160UIFont.size(1)).foregroundColor(selected ? pearl:ink),at:CGPoint(x:rect.minX+15,y:rect.midY),anchor:.leading)
                            if mark{q.draw(Text("*").font(NP1160UIFont.size(0)).foregroundColor(muted),at:CGPoint(x:rect.maxX-15,y:rect.midY),anchor:.center)}
                        }
                        line(40,64,1240,64,rule);line(40,64,136,64,Color(red:244/255,green:240/255,blue:232/255),2)
                        text(captions[10],1240,22,0,muted,.topTrailing)
                        text(captions[modal ? 11:10],40,92,3,ink)
                        line(40,151,1240,151,rule);line(40,652,1240,652,rule)
                        if r[8]>0{
                            let box=bounds(12),path=Path(roundedRect:box,cornerRadius:min(11,box.height*0.5)),q=layout.context(context,edge(box.midX,box.midY))
                            q.fill(path,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)))
                            q.stroke(path,with:.color(Color(red:244/255,green:240/255,blue:232/255).opacity(191/255)),lineWidth:1)
                        }
                        if modal{
                            text(captions[12],250,242,3,ink);text(captions[13],250,310,1,muted)
                            row(bounds(80),captions[14],r[3]==0);row(bounds(84),captions[10],r[3]==1)
                        }else{
                            text(captions[15],40,190,0,muted);text(captions[16],40,276,0,muted);text(captions[17],40,362,0,muted)
                            text(captions[18],650,164,3,ink);text(captions[19],650,215,0,muted)
                            text(captions[20],40,482,1,muted)
                            for i in 0..<10{let p=20+i*6;row(bounds(p+2),captions[i],r[2]==Float(i),r[p+1]>0)}
                            text(captions[21],201,679,0,muted)
                        }
                    }.frame(maxWidth:.infinity,maxHeight:.infinity)
                    if !modal{
                        NP1160HomeCraftPreview(ship:Int(r[6]),failed:failed,center:SIMD2(930,377),logicalSize:SIMD2(590,360),craftScale:108)
                            .frame(width:590,height:360).scaleEffect(k).frame(width:590*k,height:360*k).position(layout.point(930,377,.center)).allowsHitTesting(false)
                    }
                    ForEach(0..<(modal ? 2:10),id:\.self){i in
                        let b=modal ? 80+4*i:22+6*i
                        Button(action:{step(action:4,x:r[b]+r[b+2]/2,y:r[b+1]+r[b+3]/2)}){
                            Color.clear.contentShape(Rectangle()).frame(width:CGFloat(r[b+2]),height:CGFloat(r[b+3]))
                        }.buttonStyle(.plain)
                         .accessibilityLabel(modal ? captions[i==0 ? 14:10]:captions[i])
                         .scaleEffect(k).frame(width:CGFloat(r[b+2])*k,height:CGFloat(r[b+3])*k)
                         .position(layout.point(Double(r[b]+r[b+2]/2),Double(r[b+1]+r[b+3]/2),r[b+1]+r[b+3]/2>=652 ? .bottomLeft:.center))
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear{
            do{
                guard NP1160UIFont.loaded else{throw NP1160NativeSession.Failure.create}
                logo=try NP1160MenuLogo.load()
                step(action:1)
            }catch{failed(String(describing:error))}
        }.onReceive(tick){_ in
            guard !finished else{return}
            var key:Int32=0
            if let pad=GCController.current?.extendedGamepad{
                let d:Int32=pad.dpad.up.isPressed ? 38:pad.dpad.down.isPressed ? 40:pad.dpad.left.isPressed ? 37:pad.dpad.right.isPressed ? 39:0
                let a=pad.buttonA.isPressed,b=pad.buttonB.isPressed
                if d != 0 && Int(d) != lastDpad{key=d};if a && !lastAccept{key=13};if b && !lastBack{key=27}
                lastDpad=Int(d);lastAccept=a;lastBack=b
            }else{lastDpad=0;lastAccept=false;lastBack=false}
            step(action:key==0 ? 0:2,key:key)
        }
    }
    private func step(action:Int32,key:Int32=0,x:Float=0,y:Float=0){
        guard !finished else{return}
        do{
            r=try core.newFrame(seconds:ProcessInfo.processInfo.systemUptime,action:action,key:key,x:x,y:y,reduced:reduced)
            let current="\(r[4]):\(r[5]):\(r[6]):\(r[11])"
            if current != textKey{captions=try (0..<22).map{try core.newText(Int32($0))};textKey=current
                #if targetEnvironment(simulator)
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_NEW_GAME_TEXT_READY")
                #endif
            }
            if r[10]>0{try audio.core.control(.menuCue)}
            if r[7]>0{guard try core.commitNewMenu()else{throw NP1160NativeSession.Failure.command(-1)};finished=true;completed()}
            else if r[0]==0{finished=true;back()}
        }catch{failed(String(describing:error))}
    }
}
#endif
