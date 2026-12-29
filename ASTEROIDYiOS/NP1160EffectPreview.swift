#if NP1160_NATIVE_CORE
import SwiftUI

/// The exact *schematic* menu previews from PC Menu139.DrawGoldMelterPreview518
/// and DrawExplosionPreview524. They are not substitutes for the native 3D FX
/// used in combat; both read the real original settings values.
struct NP1160EffectPreview:View{
    let gold:Bool,values:[Int:Int],choices:[Int:Int],epoch:Date,explosionEpoch:Date,language:Int
    private func t(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{[en,pl,de,ru][max(0,min(3,language))]}
    private func c(_ a:Int,_ r:Int,_ g:Int,_ b:Int)->Color{Color(red:Double(r)/255,green:Double(g)/255,blue:Double(b)/255,opacity:Double(a)/255)}
    private func value(_ id:Int,_ d:Int)->Float{Float(values[id] ?? d)}
    var body:some View{
        TimelineView(.animation(minimumInterval:1/30)){timeline in
            Canvas{ctx,_ in
                let time=Float(timeline.date.timeIntervalSince(epoch))
                func label(_ text:String,_ y:CGFloat){ctx.draw(Text(text).font(.system(size:10,weight:.medium)).foregroundColor(Color.white.opacity(0.82)),at:CGPoint(x:13,y:y),anchor:.topLeading)}
                if gold{
                    let auto=choices[111] ?? 1,fire=choices[112] ?? 1
                    label(t("GOLD MELTER / SCHEMATIC PREVIEW","GOLD MELTER / PODGLĄD POGLĄDOWY","GOLD MELTER / SCHEMATISCHE VORSCHAU","GOLD MELTER / ПРЕДПРОСМОТР"),8)
                    label("AUTO DEMO: \(auto==1 ? "ON":"OFF")   |   FIRE: \(fire==1 ? "ON":"OFF")",29)
                    guard fire==1 else{label(t("PREVIEW FIRE DISABLED","STRZAŁ WYŁĄCZONY W PODGLĄDZIE","VORSCHAUFEUER AUS","ВЫСТРЕЛ ВЫКЛЮЧЕН"),105);return}
                    var last=CGPoint(x:31,y:116)
                    let amplitude=auto==1 ? min(47,value(105,500)*0.057):0,noise=value(106,140)/100
                    let red=max(0,min(255,Int(225*value(108,100)/100))),green=max(0,min(255,Int(125+value(109,100)/100*70-value(110,100)/100*30)))
                    for k in 1..<34{let u=Float(k)/33,x=31+660*u,y=116+sin(u*6.8-(auto==1 ? time*1.3:0))*amplitude*u*u+sin(u*37+time*6)*noise*0.65
                        let width=CGFloat(max(1.5,value(104,43)*0.15*(1-u*0.72)));let point=CGPoint(x:CGFloat(x),y:CGFloat(y));var line=Path();line.move(to:last);line.addLine(to:point)
                        ctx.stroke(line,with:.color(c(145,red,green/3,10)),lineWidth:width*2.2);ctx.stroke(line,with:.color(c(220,red,green,80)),lineWidth:width);last=point
                    }
                    label(t("IN-GAME: NATIVE 3D SHADER","W MISJI: NATYWNY SHADER 3D","IM SPIEL: NATIVER 3D-SHADER","В ИГРЕ: НАТИВНЫЙ 3D-ШЕЙДЕР"),175)
                }else{
                    label(t("V8.2 / PARAMETER PREVIEW · IN-GAME NATIVE 3D EXPLOSION","V8.2 / PODGLĄD PARAMETRÓW · W GRZE NATYWNY WYBUCH 3D","V8.2 / PARAMETERVORSCHAU · NATIVER 3D-EFFEKT","V8.2 / ПРЕДПРОСМОТР · НАТИВНЫЙ 3D-ВЗРЫВ"),6)
                    let count=Int(value(116,7)),duration=value(122,200)/100,age=Float(timeline.date.timeIntervalSince(explosionEpoch)).truncatingRemainder(dividingBy:max(4.1,duration+1.6))
                    guard age<=duration else{return}
                    let radius=10+age*18*value(115,59)/100,rotation=(choices[123] ?? 0)==1 ? time*0.26:0
                    let smoke=max(0,min(1,value(118,0)/200)),heat=max(0,min(1,value(117,200)/200))
                    let alpha=max(0,min(185,Int(110*(1-age/4.8))))
                    for i in 0..<count{let phase=Float(i)*2.399963+rotation,dist=age*14*(0.45+Float(i%7)*0.10),x=344+cos(phase)*dist,y=118+sin(phase)*dist*0.52,rad=radius*(0.44+Float(i%5)*0.10)
                        let tint=age<1.1 ? c(alpha,min(255,Int(135+100*heat)),min(210,Int(40+110*heat)),15):c(alpha,Int(42+60*smoke),Int(38+55*smoke),Int(35+50*smoke))
                        ctx.fill(Path(ellipseIn:CGRect(x:CGFloat(x-rad),y:CGFloat(y-rad),width:CGFloat(rad*2),height:CGFloat(rad*2))),with:.color(tint))
                    }
                }
            }
        }.background(Color(red:4/255,green:15/255,blue:24/255).opacity(0.88)).overlay(Rectangle().stroke(Color.white.opacity(0.2),lineWidth:1))
    }
}
#endif
