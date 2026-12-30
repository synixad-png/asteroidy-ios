#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import CoreText
import CryptoKit
import GameController
import OSLog
/// The current NP1160 source menu uses DejaVu Sans. Register the actual
/// open-license fonts once; no fallback to unrelated system font.
enum NP1160UIFont{
    static let loaded:Bool = {
        for name in ["DejaVuSans","DejaVuSans-Bold"]{
            guard let url=Bundle.main.url(forResource:name,withExtension:"ttf",subdirectory:"NP1160Fonts") ?? Bundle.main.url(forResource:name,withExtension:"ttf",subdirectory:"Assets/NP1160Fonts") ?? Bundle.main.url(forResource:name,withExtension:"ttf")else{return false}
            _=CTFontManagerRegisterFontsForURL(url as CFURL,.process,nil)
        }
        return UIFont(name:"DejaVuSans",size:20) != nil && UIFont(name:"DejaVuSans-Bold",size:20) != nil
    }()
    static func size(_ n:Int)->Font{let sizes:[CGFloat]=[14,20,32,44,76,16,10,12];return .custom(n>=2 && n<=5 ? "DejaVuSans-Bold":"DejaVuSans",size:sizes[n])}
}
/// One decoded source logo for all native menu routes.
enum NP1160MenuLogo {
    private static let image:UIImage? = {
        guard let l=try? NP1160NativeAssets.ownedData(.startupLogo),l.count==476*138*4,
              let p=CGDataProvider(data:l as CFData),
              let img=CGImage(width:476,height:138,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:476*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.last.rawValue),provider:p,decode:nil,shouldInterpolate:true,intent:.defaultIntent)
        else{return nil}
        return UIImage(cgImage:img)
    }()
    static func load()throws->UIImage{guard let image else{throw NP1160NativeSession.Failure.create};return image}
}
struct NP1160HomeMenu:View{
    let core:NP1160NativeSession,audio:NP1160NativeAudioEngine
    let choose:(Int)->Void,failed:(String)->Void,openDev:()->Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.np1160Insets) private var insets
    @State private var r=[Float](repeating:0,count:96)
    @State private var captions=[String](repeating:"",count:21)
    @State private var art:UIImage?
    @State private var logo:UIImage?
    @State private var lastTextKey=""
    @State private var lastDpad=0
    @State private var lastAccept=false
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let ink=Color(red:241/255,green:245/255,blue:247/255),muted=Color(red:169/255,green:188/255,blue:203/255),rule=Color(red:82/255,green:104/255,blue:119/255),pearl=Color(red:1,green:250/255,blue:242/255)
    init(core:NP1160NativeSession,audio:NP1160NativeAudioEngine,choose:@escaping(Int)->Void,failed:@escaping(String)->Void,openDev:@escaping()->Void={}){
        self.core=core;self.audio=audio;self.choose=choose;self.failed=failed;self.openDev=openDev
    }
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale)
            ZStack{
                Color(red:7/255,green:16/255,blue:25/255)
                if let art{Image(uiImage:art).resizable().scaledToFill().frame(width:g.size.width,height:g.size.height).clipped()}
                Color(red:7/255,green:16/255,blue:25/255).opacity(180/255)
                ZStack(alignment:.topLeading){
                    if let logo{Image(uiImage:logo).resizable().frame(width:205,height:44).scaleEffect(k).frame(width:205*k,height:44*k).position(layout.point(142.5,31,.topLeft))}
                    Canvas{context,_ in
                        let menuAnchor:NP1160HUDViewport.Anchor=layout.compactPhone ? .topLeft:.center
                        let c=layout.context(context,menuAnchor)
                        func edge(_ x:CGFloat,_ y:CGFloat)->NP1160HUDViewport.Anchor{
                            if y<130{return x>800 ? .topRight:.topLeft}
                            if y>=565{return x>=495 ? .bottomRight:.bottomLeft}
                            return .center
                        }
                        func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ color:Color,_ width:CGFloat=1,_ fixed:NP1160HUDViewport.Anchor?=nil){
                            var p=Path()
                            let a=layout.point(Double(x),Double(y),fixed ?? edge(x,y)),b=layout.point(Double(x2),Double(y2),fixed ?? edge(x2,y2))
                            p.move(to:a);p.addLine(to:b);context.stroke(p,with:.color(color),lineWidth:width*k)
                        }
                        func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ n:Int,_ color:Color,_ anchor:UnitPoint = .topLeading,_ fixed:NP1160HUDViewport.Anchor?=nil){
                            let q=layout.context(context,fixed ?? edge(x,y))
                            q.draw(Text(s).font(NP1160UIFont.size(n)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)
                        }
                        line(40,64,1240,64,rule);line(40,64,136,64,Color(red:244/255,green:240/255,blue:232/255),2)
                        line(40,668,1240,668,rule)
                        text(captions[11],267,22,0,ink);text(captions[12],40,90,0,muted);text(captions[11],40,112,3,ink)
                        if r[8]>0{
                            let box=CGRect(x:CGFloat(r[12]),y:CGFloat(r[13]),width:CGFloat(r[14]),height:CGFloat(r[15]))
                            let path=Path(roundedRect:box,cornerRadius:min(11,box.height*0.5))
                            c.fill(path,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255)))
                            c.stroke(path,with:.color(Color(red:244/255,green:240/255,blue:232/255).opacity(191/255)),lineWidth:1)
                        }
                        for i in 0..<8{
                            let b=24+i*6;guard r[b+1]>0 else{continue}
                            let x=CGFloat(r[b+2]),y=CGFloat(r[b+3]),w=CGFloat(r[b+4]),h=CGFloat(r[b+5])
                            line(x,y+h,x+w,y+h,rule,1,menuAnchor)
                            text(captions[i],x+15,y+h*0.5,1,r[b]==r[0] ? pearl:ink,.leading,menuAnchor)
                        }
                        text(captions[13],1240,89,0,muted,.topTrailing);text(captions[18],1240,111,2,ink,.topTrailing)
                        line(495,565,1240,565,rule);text(captions[14],495,580,0,muted);text(captions[15],870,580,0,muted)
                        text(captions[19],495,604,2,ink);text(captions[20],870,604,2,ink)
                        text(captions[16],40,684,0,muted);text(captions[17],1240,684,0,muted,.topTrailing)
                    }.frame(maxWidth:.infinity,maxHeight:.infinity)
                    NP1160HomeCraftPreview(ship:Int(r[4]),failed:failed).frame(width:770,height:400).scaleEffect(k).frame(width:770*k,height:400*k).position(layout.point(855,355,layout.compactPhone ? .topRight:.center)).allowsHitTesting(false)
                    Button("DEV",action:openDev).font(NP1160UIFont.size(0)).foregroundStyle(pearl)
                        .frame(width:layout.devButtonRect.width,height:layout.devButtonRect.height)
                        .background(rule.opacity(0.25),in:Capsule())
                        .position(x:layout.devButtonRect.midX,y:layout.devButtonRect.midY)
                        .accessibilityIdentifier("np1160.home.dev")
                        #if targetEnvironment(simulator)
                        .onAppear{
                            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_HOME_DEV_VISIBLE x=\(layout.devButtonRect.midX,privacy:.public) y=\(layout.devButtonRect.midY,privacy:.public) width=\(layout.width,privacy:.public)")
                        }
                        #endif
                    ForEach(0..<8,id:\.self){i in
                        let b=24+i*6
                        if r[b+1]>0{
                            Button(action:{step(action:4,x:r[b+2]+r[b+4]/2,y:r[b+3]+r[b+5]/2)}){
                                Color.clear.contentShape(Rectangle()).frame(width:CGFloat(r[b+4]),height:CGFloat(r[b+5]))
                            }.buttonStyle(.plain).accessibilityLabel(captions[i]).scaleEffect(k).frame(width:CGFloat(r[b+4])*k,height:CGFloat(r[b+5])*k)
                            .position(layout.point(Double(r[b+2]+r[b+4]/2),Double(r[b+3]+r[b+5]/2),layout.compactPhone ? .topLeft:.center))
                        }
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.ignoresSafeArea().onAppear{
            do{
                guard NP1160UIFont.loaded else{throw NP1160NativeSession.Failure.create}
                let data=try NP1160NativeAssets.ownedData(.mainArt)
                guard SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined()=="1445dcb103a7e08eca8b337c6e9e1c7ed237fdafc2c8ac723e3a5a2545450e7d",let im=UIImage(data:data)else{throw NP1160NativeSession.Failure.create};art=im
                logo=try NP1160MenuLogo.load()
                try audio.core.update(core:core,presented:false);step(action:6)
                #if targetEnvironment(simulator)
                if ProcessInfo.processInfo.environment["NP1160_TEST_DEV_TOUCH"]=="1"{
                    DispatchQueue.main.async{openDev()}
                }
                #endif
            }catch{failed(String(describing:error))}
        }.onReceive(tick){_ in
            var action:Int32=0
            if let pad=GCController.current?.extendedGamepad{
                let d=pad.dpad.up.isPressed ? -1:pad.dpad.down.isPressed ? 1:0,accept=pad.buttonA.isPressed
                if d != 0 && d != lastDpad{action=d<0 ? 1:2}
                if accept && !lastAccept{action=5}
                lastDpad=d;lastAccept=accept
            }else{lastDpad=0;lastAccept=false}
            step(action:action)
        }
    }
    private func step(action:Int32,x:Float=0,y:Float=0){
        do{
            r=try core.homeFrame(seconds:ProcessInfo.processInfo.systemUptime,action:action,x:x,y:y,reduced:reduced)
            let key="\(r[4]):\(r[5]):\(r[6]):\(r[11])"
            if key != lastTextKey{
                captions=try (0..<21).map{try core.homeText(Int32($0))}
                lastTextKey=key
                #if targetEnvironment(simulator)
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_HOME_TEXT_READY")
                #endif
            }
            if r[3]>0{try audio.core.control(.menuCue)}
            if r[2]>=0{choose(Int(r[2]))}
        }catch{failed(String(describing:error))}
    }
}
#endif


