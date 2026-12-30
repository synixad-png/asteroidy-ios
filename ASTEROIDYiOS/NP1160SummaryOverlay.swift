#if NP1160_NATIVE_CORE
import SwiftUI
#if targetEnvironment(simulator)
import Darwin
import OSLog

/// Passive test-only readiness handshake. No game input or state change:
/// the test runner still sends ordinary screen touches through XCTest.
enum NP1160TestTouchSignal {
    static let enabled=ProcessInfo.processInfo.environment["NP1160_TEST_COORD_TOUCH"]=="1"
    static func publish(_ event:String,state:UInt64=1){
        guard enabled,state>0 else{return}
        let name="com.synixad.nebulance.test.coordinate."+event
        var token:Int32=0
        guard NP1160TestNotify.register(name,&token)==0 else{return}
        defer{NP1160TestNotify.cancel(token)}
        guard NP1160TestNotify.set(token,state)==0,NP1160TestNotify.post(name)==0 else{return}
        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_COORD_TOUCH_SIGNAL event=\(event,privacy:.public) state=\(state,privacy:.public)")
    }
    static func target(_ event:String,point:CGPoint,size:CGSize){
        let x=Double(point.x/size.width),y=Double(point.y/size.height)
        guard x.isFinite,y.isFinite,x>0,y>0,x<1,y<1 else{return}
        publish(event,state:(UInt64((x*1_000_000).rounded())<<32)|UInt64((y*1_000_000).rounded()))
    }
}
#endif
/// Existing mission and boss-cave summary, over the live world (no backdrop).
/// The host supplies the state from the same authoritative campaign session.
struct NP1160SummaryOverlay:View{
    let r:[Float], labels:[String]
    let touchPrompt:String?
    let confirm:()->Void
    @Environment(\.np1160Insets) private var insets
    private let pearl=Color(red:244/255,green:240/255,blue:232/255)
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets)
            Canvas{context,_ in
                let c=layout.context(context,.center)
                guard r.count==64,labels.count==19,r[0]>0 else{return}
                let t=r[2]
                func text(_ id:Int,_ x:Float,_ y:Float,_ size:Float,_ opacity:Float,_ bold:Bool,_ anchor:UnitPoint = .center){
                    if opacity<=0{return}
                    let f=Font.custom(bold ? "DejaVuSans-Bold":"DejaVuSans",size:CGFloat(max(1,size)))
                    let layer=id==18 ? layout.context(context,.bottomCenter):c
                    layer.draw(Text(id==18 ? touchPrompt ?? labels[id]:labels[id]).font(f).foregroundColor(pearl.opacity(Double(opacity))),at:CGPoint(x:CGFloat(x),y:CGFloat(y)),anchor:anchor)
                }
                func line(_ x:Float,_ y:Float,_ x2:Float,_ y2:Float,_ color:Color,_ width:CGFloat=1){
                    var p=Path();p.move(to:CGPoint(x:CGFloat(x),y:CGFloat(y)));p.addLine(to:CGPoint(x:CGFloat(x2),y:CGFloat(y2)));c.stroke(p,with:.color(color),lineWidth:width)
                }
                func hash(_ i:Int)->Float{
                    var x=UInt32(truncatingIfNeeded:i &* 1664525 &+ 1013904223);x ^= x>>16;x=x &* 2246822519;x ^= x>>13;return Float(x&65535)/65535
                }
                for depth in 0..<3{let d=Float(depth), speed:Float=5.5+d*13
                    for i in 0..<28{
                        let h=hash(i*87+depth*131+6),h2=hash(i*59+depth*37+8)
                        let x=(h*1390+t*speed+d*45).truncatingRemainder(dividingBy:1390)-55
                        let y=(h2*810+sin(t*(0.45+d*0.14)+Float(i))*8+810).truncatingRemainder(dividingBy:810)-45
                        let twinkle:Float=0.68+0.32*sin(t*(1.1+d*0.65)+Float(i)*2.7)
                        let alpha=min(150,max(0,(28+d*26)*twinkle)),diameter:CGFloat=depth==2 ? 2:1.15
                        c.fill(Path(CGRect(x:CGFloat(x),y:CGFloat(y),width:diameter,height:diameter)),with:.color(Color(red:174/255,green:224/255,blue:1).opacity(Double(alpha/255))))
                    }
                }
                let age=t-0.1
                if r[1]>0 && age>=0 && age<=0.9{
                    let cy=r[6]+19
                    for ring in 0..<2{
                        let phase=age-Float(ring)*0.12
                        if phase>=0{
                            let life=min(1,phase/0.12)*exp(-phase*3.1),radius:Float=65+phase*(ring==0 ? 515:370)
                            let color=Color(red:1,green:Double(190+ring*30)/255,blue:Double(ring==0 ? 98:160)/255).opacity(Double(min(210,max(0,190*life))/255))
                            for i in 0..<28{let a=Float(i)*2*Float.pi/28,b=Float(i+1)*2*Float.pi/28
                                line(640+radius*cos(a),cy+radius*0.26*sin(a),640+radius*cos(b),cy+radius*0.26*sin(b),color,ring==0 ? 2.3:1.15)
                            }
                        }
                    }
                    let strike=exp(-age*7.8)
                    if strike>0.018{let reach:Float=170+580*(1-exp(-age*16));let wide=Color(red:1,green:169/255,blue:61/255).opacity(Double(min(220,165*strike)/255)),sharp=Color(red:1,green:247/255,blue:188/255).opacity(Double(min(245,245*strike)/255))
                        line(640-reach,cy-3,470,cy-3,wide,7);line(810,cy-3,640+reach,cy-3,wide,7)
                        line(640-reach,cy-3,465,cy-3,sharp,2.4);line(815,cy-3,640+reach,cy-3,sharp,2.4)
                    }
                    for i in 0..<16{let a=Float(i)*Float.pi/8,d:Float=38+age*(340+Float(i%4)*65)
                        line(640+cos(a)*d*0.65,cy+sin(a)*d*0.15,640+cos(a)*d,cy+sin(a)*d*0.25,Color(red:1,green:226/255,blue:135/255).opacity(Double(min(220,210*exp(-age*10))/255)),2.5)
                    }
                }
                text(14,r[5],r[6],r[7],r[8],true);text(15,r[9],r[10],24,r[11],false)
                let span=364*r[12],accent=pearl.opacity(Double(140*r[12]/255));line(640-span,269,605,269,accent,1.4);line(675,269,640+span,269,accent,1.4)
                for i in 0..<7{let b=16+i*4
                    if r[b]>0{text(i*2,r[b+2]-42,r[b+1],23,r[b],false,.trailing);text(i*2+1,r[b+2]+195,r[b+1],25,r[b],true,.trailing);line(r[b+2]-13,r[b+1]+6,r[b+2]+35,r[b+1]+6,pearl.opacity(Double(min(120,max(0,r[b+3]*140))/255)))}
                }
                text(16,r[45],r[46],r[47],r[44],true);text(17,r[49],r[50],20,r[48],false);text(18,640,678,r[52],r[51],false)
            }.frame(maxWidth:.infinity,maxHeight:.infinity).allowsHitTesting(false)
            .overlay{
                // Entire real summary is a touch target, not a clickable
                // imitation or a separate progression implementation.
                if r.count==64 && r[0]>0{
                    Button(action:confirm){Color.clear.contentShape(Rectangle()).frame(maxWidth:.infinity,maxHeight:.infinity)}
                        .buttonStyle(.plain)
                        .accessibilityLabel(touchPrompt ?? labels.last ?? "Continue")
                        .accessibilityIdentifier("np1160.summary.continue")
                        .disabled(r[3]<=0)
                        #if targetEnvironment(simulator)
                        .onAppear{if r[3]>0{NP1160TestTouchSignal.publish("summaryArmed")}}
                        .onChange(of:r[3]){_,value in if value>0{NP1160TestTouchSignal.publish("summaryArmed")}}
                        #endif

                }
            }
        }
    }
}
#endif
