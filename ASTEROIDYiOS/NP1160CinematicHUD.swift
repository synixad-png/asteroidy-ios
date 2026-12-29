#if NP1160_NATIVE_CORE
import SwiftUI
/// Existing world renderer supplies the real native 909 route/camera.
/// Typography fits the original logical canvas; projected aim uses the full
/// actual drawable, so it remains aligned on iPhone and iPad aspect ratios.
struct NP1160CinematicHUD:View{
    let core:NP1160NativeSession,skip:()->Void,paused:Bool,failed:(String)->Void
    @Environment(\.np1160Insets) private var insets
    @State private var r=[Float](repeating:0,count:32)
    @State private var labels=[String](repeating:" ",count:9)
    private let tick=Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    private let pearl=Color(red:244/255,green:240/255,blue:232/255)
    private func col(_ r:Double,_ g:Double,_ b:Double,_ a:Double=255)->Color{NP1160HudPainter.col(r,g,b,a)}
    private var danger:Color{switch Int(r[1]){case 3:return col(91,186,255);case 1:return col(242,81,159);case 5:return col(226,110,255);default:return col(255,117,76)}}
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale),aspect=Double(g.size.width/max(1,g.size.height))
            ZStack{
                if r[0]==2 && r[16]>0{
                    Canvas{c,size in
                        let x=CGFloat(r[17])*size.width/1280,y=CGFloat(r[18])*size.height/720,rad=9*k
                        c.stroke(Path(ellipseIn:CGRect(x:x-rad,y:y-rad,width:2*rad,height:2*rad)),with:.color(col(95,230,223)),lineWidth:k)
                        NP1160HudPainter.line(c,x-14*k,y,x-6*k,y,col(65,205,212),k)
                        NP1160HudPainter.line(c,x+6*k,y,x+14*k,y,col(65,205,212),k)
                    }.allowsHitTesting(false)
                }
                ZStack(alignment:.topLeading){
                    Canvas{c,_ in
                        func edge(_ x:CGFloat,_ y:CGFloat)->NP1160HUDViewport.Anchor{
                            if y>500{return x<320 ? .bottomLeft:x>960 ? .bottomRight:.bottomCenter}
                            return x<320 ? .topLeft:x>960 ? .topRight:.topCenter
                        }
                        func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:Int,_ color:Color=Color.white,_ anchor:UnitPoint = .topLeading){let q=layout.context(c,edge(x,y));q.draw(Text(s).font(NP1160UIFont.size(size)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)}
                        func box(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:Color){let q=layout.context(c,edge(x,y));q.fill(Path(CGRect(x:x,y:y,width:max(0,w),height:max(0,h))),with:.color(color))}
                        if r[0]==1{
                            box(32,25,48,3,danger);text(labels[0],90,12,0,pearl)
                            text(labels[1],638,632,0,pearl,.top);text(labels[2],638,654,1,pearl,.top)
                            text(labels[3],1125,20,0,pearl,.top)
                            box(570,690,140,2,danger.opacity(85/255));box(570,690,140*CGFloat(r[2]),2,danger)
                        }else if r[0]==2{
                            let topY=layout.point(0,87,.topLeft).y;NP1160HudPainter.line(c,CGFloat(layout.left),topY,g.size.width-CGFloat(layout.right),topY,col(225,167,77,239),k)
                            text(labels[0],118,16,1,pearl);text(labels[1],118,51,0,pearl);text(labels[2],1160,22,2,pearl,.topTrailing)
                            if r[1]<4{text(labels[3],640,117,1,pearl,.top)}
                            if r[7]>0{text(labels[4],640,165,1,pearl,.top)}
                            text(labels[5],118,610,0,pearl);NP1160HudPainter.gauge(layout.context(c,.bottomLeft),0,118,635,r[8],r[9],width:300,time:Double(r[1]))
                            if r[11]>0{text(labels[6],690,610,0,pearl);NP1160HudPainter.gauge(layout.context(c,.bottomCenter),0,690,635,r[12],r[13],width:300,time:Double(r[1]))}
                            if r[19]>0{text(labels[8],20,147,0,pearl);box(20,168,180*CGFloat(r[20]),2,col(82,230,221))}
                            let bottomY=layout.point(0,664,.bottomLeft).y;NP1160HudPainter.line(c,CGFloat(layout.left),bottomY,g.size.width-CGFloat(layout.right),bottomY,col(76,122,138,101),k)
                            text(labels[7],640,682,0,pearl,.top)
                        }else if r[0]==3{text(labels[0],640,678,0,pearl,.top)}
                    }.frame(maxWidth:.infinity,maxHeight:.infinity).allowsHitTesting(false)
                    if r[0]==1 && !paused{
                        Button(action:skip){Color.clear.contentShape(Rectangle()).frame(width:250,height:44)}.buttonStyle(.plain)
                            .accessibilityLabel(labels[3]).scaleEffect(k).frame(width:250*k,height:44*k).position(layout.point(1125,29,.topRight))
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
             .onAppear{sample(aspect)}.onReceive(tick){_ in sample(aspect)}
        }.ignoresSafeArea()
    }
    private func sample(_ aspect:Double){
        do{let next=try core.cinematicHUD(aspect:aspect);if next[0]>0{
            let s=try (0..<9).map{try core.cinematicHUDText(Int32($0))};if s != labels{labels=s}
        };r=next}catch{failed(String(describing:error))}
    }
}
#endif
