#if NP1160_NATIVE_CORE
import SwiftUI
import UIKit
import CryptoKit
/// Existing NP1160 wheel, original five-icon baked atlas and exact source
/// petal coordinates. All state is from the actual C# armory owner.
struct NP1160WheelOverlay:View{
    let rows:[Float],labels:[String],failed:(String)->Void
    @Environment(\.np1160Insets) private var insets
    @State private var icons=[CGImage]()
    private let pearl=Color(red:244/255,green:240/255,blue:232/255)
    private let rule=Color(red:82/255,green:104/255,blue:119/255)
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale)
            Canvas{c,_ in
                guard rows.count==726,labels.count==21,rows[0]>0 else{return}
                let f=Double(rows[1]),line=rule.opacity(0.8*f),ink=pearl.opacity(f),selected=Int(rows[2]),owned=Int(rows[4])
                func ellipse(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat)->Path{Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))}
                func lineTo(_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ col:Color,_ width:CGFloat=1){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(col),lineWidth:width)}
                func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ col:Color){c.fill(Path(CGRect(x:x,y:y,width:w,height:h)),with:.color(col))}
                func point(_ r:Float,_ degree:Float)->CGPoint{
                    let a=(Double(degree)-90)*Double.pi/180
                    return CGPoint(x:CGFloat(640+r*Float(cos(a))),y:CGFloat(355+r*Float(sin(a))))
                }
                func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:Int,_ width:CGFloat,_ anchor:UnitPoint = .top,wrap:Bool=false)->CGFloat{
                    let primary=NP1160UIFont.size(size)
                    let p=c.resolve(Text(s).font(primary).foregroundColor(ink))
                    if p.measure(in:CGSize(width:1000,height:100)).width<=width-3{c.draw(p,at:CGPoint(x:x,y:y),anchor:anchor);return 15}
                    let tiny=NP1160UIFont.size(6)
                    let t=c.resolve(Text(s).font(tiny).foregroundColor(ink))
                    if !wrap || t.measure(in:CGSize(width:1000,height:100)).width<=width-3{
                        c.draw(t,at:CGPoint(x:x,y:y),anchor:anchor);return 14
                    }
                    let words=s.split(separator:" ").map(String.init)
                    var split=0,best=CGFloat.greatestFiniteMagnitude
                    if words.count>1{
                        for j in 1..<words.count{
                            let a=words[..<j].joined(separator:" "),b=words[j...].joined(separator:" ")
                            let m=max(c.resolve(Text(a).font(tiny)).measure(in:CGSize(width:1000,height:100)).width,c.resolve(Text(b).font(tiny)).measure(in:CGSize(width:1000,height:100)).width)
                            if m<best{best=m;split=j}
                        }
                    }
                    if split==0{c.draw(t,at:CGPoint(x:x,y:y),anchor:anchor);return 14}
                    c.draw(Text(words[..<split].joined(separator:" ")).font(tiny).foregroundColor(ink),at:CGPoint(x:x,y:y),anchor:anchor)
                    c.draw(Text(words[split...].joined(separator:" ")).font(tiny).foregroundColor(ink),at:CGPoint(x:x,y:y+11),anchor:anchor)
                    return 25
                }
                c.fill(ellipse(640,355,187),with:.color(Color(red:3/255,green:10/255,blue:18/255).opacity(177/255*f)))
                c.stroke(ellipse(640,355,187),with:.color(line),lineWidth:1);c.stroke(ellipse(640,355,180),with:.color(rule.opacity(0.4*f)),lineWidth:1)
                c.fill(ellipse(640,355,86),with:.color(Color(red:4/255,green:12/255,blue:22/255).opacity(170/255*f)))
                c.stroke(ellipse(640,355,86),with:.color(line),lineWidth:1)
                for i in 0..<5{
                    let a=point(91,(Float(i)+0.5)*72),b=point(175,(Float(i)+0.5)*72)
                    lineTo(a.x,a.y,b.x,b.y,line,0.8)
                    if i==selected{
                        var p=Path()
                        for n in 0..<70{let at=16+i*140+n*2,q=CGPoint(x:CGFloat(rows[at]),y:CGFloat(rows[at+1]));if n==0{p.move(to:q)}else{p.addLine(to:q)}}
                        p.closeSubpath();c.fill(p,with:.color(Color(red:225/255,green:222/255,blue:215/255).opacity(104/255*f)));c.stroke(p,with:.color(pearl.opacity(191/255*f)),lineWidth:1)
                    }
                }
                for i in 0..<5{
                    let x=CGFloat(rows[716+2*i]),y=CGFloat(rows[717+2*i]),tx=x+(i==1 || i==2 ? 5:i==3 || i==4 ? -5:0)
                    if icons.count==5{var layer=c;layer.opacity=f*((owned&(1<<i)) != 0 ? 1:0.45);layer.draw(Image(decorative:icons[i],scale:1),in:CGRect(x:x-36,y:y-31,width:72,height:43))}
                    let lh=text(labels[i],tx,y+11,7,106,wrap:true)
                    _=text(labels[5+i],tx,y+11+lh,6,106)
                }
                _=text(labels[10],640,284,6,161)
                let detail=text(labels[11],640,299,7,132,wrap:true)
                _=text(labels[12],640,299+detail,6,132);lineTo(576,335,704,335,line)
                _=text(labels[13],640,340,6,166)
                _=text(labels[14],576,359,6,60,.topLeading)
                for i in 0..<3{rect(CGFloat(639+i*13),363,10,8,i<Int(rows[5]) ? ink:line)}
                _=text(labels[15],704,359,7,29,.topTrailing)
                _=text(labels[16],576,380,6,87,.topLeading);_=text(labels[17],704,379,7,40,.topTrailing)
                _=text(labels[18],640,414,7,166);_=text(labels[19],453,134,5,230,.topLeading)
                lineTo(453,160,827,160,line);lineTo(453,160,525,160,ink,1.6);_=text(labels[20],640,564,7,374)
            }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k).position(layout.point(640,360,.center))
        }.allowsHitTesting(false).onAppear{
            do{icons=try NP1160NativeAssets.withData(.wheelIcons){d in
                guard SHA256.hash(data:d).map({String(format:"%02x",$0)}).joined()=="c7e8acbf0cc82b052a669fa7be22c10c09dec682ea55a5014a2a3138701482bc",
                      let image=UIImage(data:d)?.cgImage,image.width==800,image.height==96 else{throw NP1160NativeSession.Failure.create}
                return try (0..<5).map{n in guard let cell=image.cropping(to:CGRect(x:n*160,y:0,width:160,height:96))else{throw NP1160NativeSession.Failure.create};return cell}
            }}catch{failed(String(describing:error))}
        }
    }
}
#endif
