#if NP1160_NATIVE_CORE
import SwiftUI
import Foundation

/// Source menu schematic, not the actual 3D combat effects.
struct NP1160EffectPreview:View{
    let gold:Bool
    let values:[Int:Int]
    let choices:[Int:Int]
    let epoch:Date
    let explosionEpoch:Date
    let language:Int
    private func t(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{
        [en,pl,de,ru][max(0,min(3,language))]
    }
    private func c(_ a:Int,_ r:Int,_ g:Int,_ b:Int)->Color{
        Color(red:Double(r)/255,green:Double(g)/255,blue:Double(b)/255,opacity:Double(a)/255)
    }
    private func value(_ id:Int,_ d:Int)->Float{Float(values[id] ?? d)}
    private func label(_ ctx:GraphicsContext,_ text:String,_ y:CGFloat){
        let styled=Text(text).font(.system(size:10,weight:.medium)).foregroundColor(Color.white.opacity(0.82))
        ctx.draw(styled,at:CGPoint(x:13,y:y),anchor:.topLeading)
    }
    private func drawGold(_ ctx:GraphicsContext,_ time:Float){
        let auto=choices[111] ?? 1
        let fire=choices[112] ?? 1
        label(ctx,t("GOLD MELTER / SCHEMATIC PREVIEW","GOLD MELTER / PODGLĄD POGLĄDOWY","GOLD MELTER / SCHEMATISCHE VORSCHAU","GOLD MELTER / ПРЕДПРОСМОТР"),8)
        let autoLabel=auto==1 ? "ON":"OFF"
        let fireLabel=fire==1 ? "ON":"OFF"
        label(ctx,"AUTO DEMO: "+autoLabel+"   |   FIRE: "+fireLabel,29)
        guard fire==1 else {
            label(ctx,t("PREVIEW FIRE DISABLED","STRZAŁ WYŁĄCZONY W PODGLĄDZIE","VORSCHAUFEUER AUS","ВЫСТРЕЛ ВЫКЛЮЧЕН"),105)
            return
        }
        var last=CGPoint(x:31,y:116)
        let amplitude:Float=auto==1 ? min(47,value(105,500)*0.057):0
        let noise:Float=value(106,140)/100
        let redF:Float=225*value(108,100)/100
        let greenF:Float=125 + value(109,100)*0.7 - value(110,100)*0.3
        let red=max(0,min(255,Int(redF)))
        let green=max(0,min(255,Int(greenF)))
        let advance:Float=auto==1 ? time*1.3:0
        for k in 1..<34{
            let u:Float=Float(k)/33
            let x:Float=31+660*u
            let wave:Float=sin(u*6.8-advance)*amplitude*u*u
            let turbulence:Float=sin(u*37+time*6)*noise*0.65
            let y:Float=116+wave+turbulence
            let baseWidth:Float=value(104,43)*0.15
            let width=CGFloat(max(1.5,baseWidth*(1-u*0.72)))
            let point=CGPoint(x:CGFloat(x),y:CGFloat(y))
            var line=Path()
            line.move(to:last);line.addLine(to:point)
            ctx.stroke(line,with:.color(c(145,red,green/3,10)),lineWidth:width*2.2)
            ctx.stroke(line,with:.color(c(220,red,green,80)),lineWidth:width)
            last=point
        }
        label(ctx,t("IN-GAME: NATIVE 3D SHADER","W MISJI: NATYWNY SHADER 3D","IM SPIEL: NATIVER 3D-SHADER","В ИГРЕ: НАТИВНЫЙ 3D-ШЕЙДЕР"),175)
    }
    private func drawExplosion(_ ctx:GraphicsContext,_ time:Float,_ elapsed:Float){
        label(ctx,t("V8.2 / PARAMETER PREVIEW · IN-GAME NATIVE 3D EXPLOSION","V8.2 / PODGLĄD PARAMETRÓW · W GRZE NATYWNY WYBUCH 3D","V8.2 / PARAMETERVORSCHAU · NATIVER 3D-EFFEKT","V8.2 / ПРЕДПРОСМОТР · НАТИВНЫЙ 3D-ВЗРЫВ"),6)
        let count=max(0,Int(value(116,7)))
        let duration:Float=value(122,200)/100
        let age=elapsed.truncatingRemainder(dividingBy:max(4.1,duration+1.6))
        guard age>=0,age<=duration else{return}
        let radius:Float=10+age*18*value(115,59)/100
        let rotation:Float=(choices[123] ?? 0)==1 ? time*0.26:0
        let smoke:Float=max(0,min(1,value(118,0)/200))
        let heat:Float=max(0,min(1,value(117,200)/200))
        let alpha=max(0,min(185,Int(110*(1-age/4.8))))
        let tint:Color
        if age<1.1{tint=c(alpha,min(255,Int(135+100*heat)),min(210,Int(40+110*heat)),15)}
        else{tint=c(alpha,Int(42+60*smoke),Int(38+55*smoke),Int(35+50*smoke))}
        for i in 0..<count{
            let phase:Float=Float(i)*2.399963+rotation
            let dist:Float=age*14*(0.45+Float(i%7)*0.10)
            let x:Float=344+cos(phase)*dist
            let y:Float=118+sin(phase)*dist*0.52
            let rad:Float=radius*(0.44+Float(i%5)*0.10)
            let rect=CGRect(x:CGFloat(x-rad),y:CGFloat(y-rad),width:CGFloat(rad*2),height:CGFloat(rad*2))
            ctx.fill(Path(ellipseIn:rect),with:.color(tint))
        }
    }
    var body:some View{
        TimelineView(.animation(minimumInterval:1.0/30.0)){timeline in
            Canvas{ctx,_ in
                let time=Float(timeline.date.timeIntervalSince(epoch))
                let elapsed=Float(timeline.date.timeIntervalSince(explosionEpoch))
                if gold{drawGold(ctx,time)}else{drawExplosion(ctx,time,elapsed)}
            }
        }
        .background(Color(red:4.0/255,green:15.0/255,blue:24.0/255).opacity(0.88))
        .overlay(Rectangle().stroke(Color.white.opacity(0.2),lineWidth:1))
    }
}
#endif
