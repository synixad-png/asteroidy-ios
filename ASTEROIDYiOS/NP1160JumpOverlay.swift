#if NP1160_NATIVE_CORE
import SwiftUI
/// Existing NP1160 interstellar transition. The desktop source is a 2D
/// Canvas scene, so draw its same source line and panel geometry here.
struct NP1160JumpOverlay:View{
    let rows:[Float],labels:[String]
    @Environment(\.np1160Insets) private var insets
    private func col(_ r:Double,_ g:Double,_ b:Double,_ a:Double=255)->Color{Color(red:r/255,green:g/255,blue:b/255).opacity(a/255)}
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale)
            Canvas{context,_ in
                guard rows.count==300,labels.count==20,rows[0]>0 else{return}
                var c=context
                c.fill(Path(CGRect(x:0,y:0,width:1280,height:720)),with:.color(col(5,8,20)))
                c.translateBy(x:90,y:0)
                let light=col(238,231,219,240),dim=col(207,207,203,190),blue=col(211,168,96,246),panelColor=col(5,11,16,245)
                let cyan=col(82,230,221),rust=col(238,119,76)
                func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:Color){c.fill(Path(CGRect(x:x,y:y,width:w,height:h)),with:.color(color))}
                func line(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ color:Color,_ width:CGFloat=1){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(color),lineWidth:width)}
                func panel(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,hot:Bool=false){
                    rect(x,y,w,h,hot ? col(8,14,20,214):panelColor)
                    line(x,y,x+w,y,hot ? blue:col(211,168,96,110),hot ? 1.4:1.2)
                    line(x,y+h,x+w,y+h,hot ? col(211,168,96,120):col(158,143,112,70))
                    line(x,y,x,y+h,hot ? blue:col(158,143,112,85),hot ? 1.4:1)
                    line(x+w,y,x+w,y+h,hot ? blue:col(158,143,112,70))
                }
                func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:Int,_ color:Color,_ anchor:UnitPoint = .topLeading){c.draw(Text(s).font(NP1160UIFont.size(size)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:anchor)}
                for i in 0..<70{let n=16+i*4;line(CGFloat(rows[n]),CGFloat(rows[n+1]),CGFloat(rows[n+2]),CGFloat(rows[n+3]),i%3==0 ? rust:cyan,2)}
                for i in 0..<4{let r=CGFloat(rows[296+i]);c.stroke(Path(ellipseIn:CGRect(x:550-r,y:360-r*0.42,width:r*2,height:r*0.84)),with:.color(col(120,160,255,Double(35+i*25))),lineWidth:2)}
                rect(0,0,1100,720,col(3,10,18,110))
                panel(58,125,235,489);panel(303,125,526,489);panel(844,125,197,489)
                text(labels[0],124,143,1,light);line(124,174,262,174,col(158,143,112,88))
                let active=Int(rows[2])
                for i in 0..<3{
                    let y=CGFloat(236+i*84),on=i==active
                    panel(70,y,210,61,hot:on)
                    c.fill(Path(ellipseIn:CGRect(x:86,y:y+18,width:22,height:22)),with:.color(on ? blue:col(90,90,84,95)))
                    text(String(i+1),97,y+29,0,on ? col(22,30,36,245):panelColor,.center)
                    text(labels[1+i],121,y+18,0,on ? light:dim)
                    text(labels[4+i],121,y+37,0,on ? blue:dim)
                }
                text(labels[7],332,143,1,light);line(332,174,794,174,col(158,143,112,88))
                text(labels[8],334,214,4,light);text(labels[9],334,284,1,dim)
                panel(316,348,499,86,hot:true);text(labels[10],334,362,0,dim);text(labels[11],334,389,1,light)
                rect(334,458,450,10,col(73,66,54,55));rect(334,458,450*CGFloat(rows[3]),10,blue)
                text(labels[12],874,144,1,light);line(869,175,1013,175,col(158,143,112,88))
                text(labels[13],872,208,0,dim);text(labels[14],872,230,0,light)
                text(labels[15],872,270,0,dim);text(labels[16],930,270,0,light)
                rect(0,647,1100,73,col(3,12,20,245));line(0,646,1100,646,col(211,168,96,110))
                text(labels[17],59,662,5,light);text(labels[18],180,662,5,light);text(labels[19],761,688,0,dim)
            }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k).position(layout.point(640,360,.center)).background(col(5,8,20))
        }.allowsHitTesting(false)
    }
}
#endif
