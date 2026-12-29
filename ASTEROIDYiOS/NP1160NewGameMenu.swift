#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import GameController
/// Source UiNew860: fixed controls, draft and save confirmation owned by
/// the actual CoreSession; no separate mobile save or campaign start rules.
struct NP1160NewGameMenu:View{
    let core:NP1160NativeSession,audio:NP1160NativeAudioEngine
    let completed:()->Void,back:()->Void,failed:(String)->Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var r=[Float](repeating:0,count:88),captions=[String](repeating:"",count:22),logo:UIImage?
    @State private var textKey="",lastDpad=0,lastAccept=false,lastBack=false,finished=false
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255)
    var body:some View{
        GeometryReader{g in
            let k=min(g.size.width/1280,g.size.height/720),modal=r[1]>0
            ZStack{
                Color.black
                ZStack(alignment:.topLeading){
                    Color(red:11/255,green:20/255,blue:30/255)
                    if let logo{Image(uiImage:logo).resizable().frame(width:205,height:44).position(x:142.5,y:31)}
                    Canvas{c,_ in
                        func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ color:Color,_ width:CGFloat=1){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(color),lineWidth:width)}
                        func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ n:Int,_ color:Color,_ anchor:UnitPoint = .topLeading){c.draw(Text(s).font(NP1160UIFont.size(n)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)}
                        func bounds(_ i:Int)->CGRect{CGRect(x:CGFloat(r[i]),y:CGFloat(r[i+1]),width:CGFloat(r[i+2]),height:CGFloat(r[i+3]))}
                        func row(_ rect:CGRect,_ label:String,_ selected:Bool,_ mark:Bool=false){
                            line(rect.minX,rect.maxY,rect.maxX,rect.maxY,rule)
                            text(label,rect.minX+15,rect.midY,1,selected ? pearl:ink,.leading)
                            if mark{text("*",rect.maxX-15,rect.midY,0,muted,.center)}
                        }
                        line(40,64,1240,64,rule);line(40,64,136,64,Color(red:244/255,green:240/255,blue:232/255),2)
                        text(captions[10],1240,22,0,muted,.topTrailing)
                        text(captions[modal ? 11:10],40,92,3,ink)
                        line(40,151,1240,151,rule);line(40,652,1240,652,rule)
                        if r[8]>0{
                            let box=bounds(12),path=Path(roundedRect:box,cornerRadius:min(11,box.height*0.5))
                            c.fill(path,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)))
                            c.stroke(path,with:.color(Color(red:244/255,green:240/255,blue:232/255).opacity(191/255)),lineWidth:1)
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
                    }.frame(width:1280,height:720)
                    if !modal{
                        NP1160HomeCraftPreview(ship:Int(r[6]),failed:failed,center:SIMD2(930,377),logicalSize:SIMD2(590,360),craftScale:108)
                            .frame(width:590,height:360).position(x:930,y:377).allowsHitTesting(false)
                    }
                    ForEach(0..<(modal ? 2:10),id:\.self){i in
                        let b=modal ? 80+4*i:22+6*i
                        Button(action:{step(action:4,x:r[b]+r[b+2]/2,y:r[b+1]+r[b+3]/2)}){
                            Color.clear.contentShape(Rectangle()).frame(width:CGFloat(r[b+2]),height:CGFloat(r[b+3]))
                        }.buttonStyle(.plain)
                         .accessibilityLabel(modal ? captions[i==0 ? 14:10]:captions[i])
                         .position(x:CGFloat(r[b]+r[b+2]/2),y:CGFloat(r[b+1]+r[b+3]/2))
                    }
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear{
            do{
                guard NP1160UIFont.loaded else{throw NP1160NativeSession.Failure.create}
                let l=try NP1160NativeAssets.ownedData(.startupLogo);guard l.count==476*138*4,let p=CGDataProvider(data:l as CFData),let img=CGImage(width:476,height:138,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:476*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.last.rawValue),provider:p,decode:nil,shouldInterpolate:true,intent:.defaultIntent)else{throw NP1160NativeSession.Failure.create};logo=UIImage(cgImage:img)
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
            if current != textKey{captions=try (0..<22).map{try core.newText(Int32($0))};textKey=current}
            if r[10]>0{try audio.core.control(.menuCue)}
            if r[7]>0{guard try core.commitNewMenu()else{throw NP1160NativeSession.Failure.command(-1)};finished=true;completed()}
            else if r[0]==0{finished=true;back()}
        }catch{failed(String(describing:error))}
    }
}
#endif
