#if NP1160_NATIVE_CORE
import SwiftUI
import GameController
import UIKit

/// Retains the source UI860 panel, focus, jelly, and explicit cancel-first
/// exit modal. Controller edges belong to this overlay while it is active.
struct NP1160PauseMenu:View{
    let core:NP1160NativeSession,audio:NP1160NativeAudioEngine,isFailure:Bool
    let choose:(Int)->Void,failed:(String)->Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.np1160Insets) private var insets
    @State private var r=[Float](repeating:0,count:64)
    @State private var labels=[String](repeating:"",count:16)
    @State private var edges=0
    @State private var loaded=false
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255),danger=Color(red:244/255,green:107/255,blue:94/255)
    private func rect(_ i:Int)->CGRect{CGRect(x:CGFloat(r[i]),y:CGFloat(r[i+1]),width:CGFloat(r[i+2]),height:CGFloat(r[i+3]))}
    private func panel(_ c:GraphicsContext,_ b:CGRect,_ alpha:Double){
        c.fill(Path(b),with:.color(Color(red:11/255,green:20/255,blue:30/255).opacity(alpha)))
        c.stroke(Path(b),with:.color(rule),lineWidth:1)
    }
    private func jelly(_ c:GraphicsContext){
        let box=rect(8),path=Path(roundedRect:box,cornerRadius:min(11,box.height*0.5))
        c.fill(path,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)))
        c.stroke(path,with:.color(pearl.opacity(191/255)),lineWidth:1)
    }
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale)
            ZStack{
                Color(red:1/255,green:8/255,blue:16/255).opacity(Double(r[6])/255)
                ZStack(alignment:.topLeading){
                    Canvas{c,_ in
                        guard r[0]>0 else{return}
                        func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(rule),lineWidth:1)}
                        func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ n:Int,_ color:Color,_ anchor:UnitPoint = .topLeading){c.draw(Text(s).font(NP1160UIFont.size(n)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)}
                        panel(c,CGRect(x:292,y:170,width:696,height:386),245/255)
                        text(labels[4],316,192,0,isFailure ? danger:muted);text(labels[5],316,222,2,ink)
                        line(316,282,964,282)
                        for i in 0..<4{let b=rect(13+i*5);line(b.minX,b.maxY,b.maxX,b.maxY)}
                        if r[4]==0{jelly(c)}
                        for i in 0..<4{let b=rect(13+i*5),id=r[12+i*5];text(labels[i],b.minX+15,b.midY,1,r[4]==0 && r[1]==id ? pearl:(isFailure && id==2 ? danger:ink),.leading)}
                        if r[40]>0{
                            let b=rect(41);line(b.minX,b.maxY,b.maxX,b.maxY)
                            text(labels[12],b.minX+15,b.midY,1,r[4]==0&&r[1]==9 ? pearl:ink,.leading)
                            text(labels[13],316,488,0,muted);text(labels[14],316,510,0,muted);text(labels[15],316,532,0,muted)
                        }else{text(labels[6],316,451,0,muted);text(labels[7],316,500,0,muted)}
                        if r[4]>0{
                            c.fill(Path(CGRect(x:0,y:0,width:1280,height:720)),with:.color(Color(red:1/255,green:8/255,blue:15/255).opacity(175/255)))
                            panel(c,CGRect(x:330,y:260,width:620,height:210),1)
                            text(labels[8],640,282,2,ink,.top);text(labels[9],640,336,0,muted,.top)
                            for i in 0..<2{let b=rect(32+i*4);line(b.minX,b.maxY,b.maxX,b.maxY)}
                            jelly(c)
                            for i in 0..<2{let b=rect(32+i*4);text(labels[10+i],b.minX+15,b.midY,1,r[5]==Float(7+i) ? pearl:ink,.leading)}
                        }
                    }.frame(width:1280,height:720)
                    if r[0]>0 && r[4]==0{
                        ForEach(0..<4,id:\.self){i in hit(rect(13+i*5),labels[i])}
                        if r[40]>0{hit(rect(41),labels[12])}
                    }else if r[4]>0{
                        ForEach(0..<2,id:\.self){i in hit(rect(32+i*4),labels[10+i])}
                    }
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k).position(layout.point(640,360,.center))
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear{
            // A held opening button cannot also activate Continue.
            edges=buttons();step(0);loaded=true
        }.onReceive(tick){_ in
            guard loaded else{return}
            let current=buttons(),edge=current & ~edges;edges=current
            if edge&32 != 0 || edge&64 != 0{step(4)}
            else if edge&16 != 0{step(3)}
            else if edge&1 != 0{step(1,dx:-1)}
            else if edge&2 != 0{step(1,dx:1)}
            else if edge&4 != 0{step(1,dy:-1)}
            else if edge&8 != 0{step(1,dy:1)}
            else{step(0)}
        }
    }
    private func buttons()->Int{
        guard let p=GCController.current?.extendedGamepad else{return 0}
        return (p.dpad.left.isPressed ? 1:0)|(p.dpad.right.isPressed ? 2:0)|(p.dpad.up.isPressed ? 4:0)|(p.dpad.down.isPressed ? 8:0)|(p.buttonA.isPressed ? 16:0)|(p.buttonB.isPressed ? 32:0)|(p.buttonMenu.isPressed ? 64:0)
    }
    private func hit(_ b:CGRect,_ label:String)->some View{
        Button(action:{step(2,x:Float(b.midX),y:Float(b.midY))}){Color.clear.contentShape(Rectangle()).frame(width:b.width,height:b.height)}
            .buttonStyle(.plain).accessibilityLabel(label).position(x:b.midX,y:b.midY)
    }
    private func step(_ action:Int32,dx:Int32=0,dy:Int32=0,x:Float=0,y:Float=0){
        do{
            r=try core.pauseFrame(seconds:ProcessInfo.processInfo.systemUptime,action:action,dx:dx,dy:dy,x:x,y:y,reduced:reduced)
            if r[0]==0{return}
            let text=try (0..<16).map{try core.pauseText(Int32($0))}
            if labels != text{labels=text}
            if r[3]>0{try audio.core.control(.menuCue)}
            if r[2]>=0{loaded=false;choose(Int(r[2]))}
        }catch{failed(String(describing:error))}
    }
}

struct NP1160RankingMenu:View{
    let core:NP1160NativeSession,audio:NP1160NativeAudioEngine
    let back:()->Void,failed:(String)->Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.np1160Insets) private var insets
    @State private var r=[Float](repeating:0,count:40)
    @State private var labels=[String](repeating:"",count:64)
    @State private var edges=0
    @State private var loaded=false
    @State private var lastFilter = -1
    @State private var logo:UIImage?
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255)
    private func rect(_ i:Int)->CGRect{CGRect(x:CGFloat(r[i]),y:CGFloat(r[i+1]),width:CGFloat(r[i+2]),height:CGFloat(r[i+3]))}
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale)
            ZStack{
                Color(red:11/255,green:20/255,blue:30/255)
                ZStack(alignment:.topLeading){
                    Color(red:11/255,green:20/255,blue:30/255)
                    if let logo{Image(uiImage:logo).resizable().frame(width:205,height:44).position(x:142.5,y:31)}
                    Canvas{c,_ in
                        func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(rule),lineWidth:1)}
                        func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ n:Int,_ color:Color,_ anchor:UnitPoint = .topLeading){c.draw(Text(s).font(NP1160UIFont.size(n)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)}
                        if logo==nil{text("NEBULANCE PRIME",40,20,1,ink)};text(labels[4],1240,22,0,muted,.topTrailing)
                        line(40,64,1240,64);text(labels[5],40,92,3,ink);line(40,151,1240,151);line(40,652,1240,652)
                        for i in 0..<4{let b=rect(12+i*4);line(b.minX,b.maxY,b.maxX,b.maxY)}
                        let box=rect(8),path=Path(roundedRect:box,cornerRadius:min(11,box.height*0.5))
                        c.fill(path,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)));c.stroke(path,with:.color(pearl.opacity(191/255)),lineWidth:1)
                        for i in 0..<4{let b=rect(12+i*4);text(labels[i],b.minX+15,b.midY,1,r[0]==Float(i) ? pearl:ink,.leading)}
                        text(labels[13],1240,185,0,muted,.topTrailing)
                        let xs:[CGFloat]=[50,155,450,610,970]
                        for i in 0..<5{text(labels[6+i],xs[i],242,0,muted)}
                        for i in 0..<min(10,max(0,Int(r[4]))){
                            let y=CGFloat(276+i*35);line(40,y+31,1240,y+31)
                            for j in 0..<5{text(labels[14+5*i+j],xs[j],y,0,j==4 ? muted:ink)}
                        }
                        if r[4]==0{text(labels[11],640,330,1,muted,.top)}
                        text(labels[12],300,680,0,muted)
                    }.frame(width:1280,height:720)
                    ForEach(0..<4,id:\.self){i in
                        let b=rect(12+i*4)
                        Button(action:{step(2,x:Float(b.midX),y:Float(b.midY))}){Color.clear.contentShape(Rectangle()).frame(width:b.width,height:b.height)}
                            .buttonStyle(.plain).accessibilityLabel(labels[i]).position(x:b.midX,y:b.midY)
                    }
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k).position(layout.point(640,360,.center))
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear{do{logo=try NP1160MenuLogo.load()}catch{failed(String(describing:error));return};edges=buttons();step(6);loaded=true}
        .onReceive(tick){_ in
            guard loaded else{return}
            let current=buttons(),edge=current & ~edges;edges=current
            if edge&32 != 0{step(4)}
            else if edge&16 != 0{step(3)}
            else if edge&1 != 0{step(1,dx:-1)}
            else if edge&2 != 0{step(1,dx:1)}
            else if edge&4 != 0{step(1,dy:-1)}
            else if edge&8 != 0{step(1,dy:1)}
            else{step(0)}
        }
    }
    private func buttons()->Int{
        guard let p=GCController.current?.extendedGamepad else{return 0}
        return (p.dpad.left.isPressed ? 1:0)|(p.dpad.right.isPressed ? 2:0)|(p.dpad.up.isPressed ? 4:0)|(p.dpad.down.isPressed ? 8:0)|(p.buttonA.isPressed ? 16:0)|(p.buttonB.isPressed ? 32:0)
    }
    private func step(_ action:Int32,dx:Int32=0,dy:Int32=0,x:Float=0,y:Float=0){
        do{
            r=try core.rankingFrame(seconds:ProcessInfo.processInfo.systemUptime,action:action,dx:dx,dy:dy,x:x,y:y,reduced:reduced)
            let filter=Int(r[1])
            if lastFilter != filter || action==6{labels=try (0..<64).map{try core.rankingText(Int32($0))};lastFilter=filter}
            if r[3]>0{try audio.core.control(.menuCue)}
            if r[2]==3{loaded=false;back()}
        }catch{failed(String(describing:error))}
    }
}
#endif
