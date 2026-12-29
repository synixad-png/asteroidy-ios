#if NP1160_NATIVE_CORE
import SwiftUI
/// True OrbitHud330 source grid/navigation with the same mission eligibility.
/// Only the input surface and safe-area fit are mobile adaptations.
struct NP1160OrbitHUD:View {
    let rows:[Float],language:Int
    let select:(Int32)->Void,enter:()->Void
    private let pearl=Color(red:244/255,green:240/255,blue:232/255)
    private let accent=Color(red:82/255,green:217/255,blue:255/255)
    private func local(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{[en,pl,de,ru][max(0,min(3,language))]}
    private func name(_ m:Int)->String{
        if m==25{return "AMIGA"}
        return ["NEW HOME","BOREAS","MIRROR","ECLIPSE","MORPH","AETHER"][min(5,max(0,(m-1)/4))]
    }
    private func label(_ text:String,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,_ prominent:Bool=false)->some View{
        Text(text).font(NP1160UIFont.size(prominent ? 1:0)).foregroundStyle(pearl)
            .frame(width:width,alignment:.leading).position(x:x+width/2,y:y+10)
    }
    var body:some View{
        GeometryReader{g in
            if rows.count==282 && rows[0]>0{
                let target=Int(rows[1]),entry=Int(rows[2]),offset=32+(max(1,target)-1)*10
                let unlocked=rows[offset+7]>0,completed=rows[offset+7]==2
                let k=min(g.size.width/1280,g.size.height/720),course=Int(rows[4])
                ZStack(alignment:.topLeading){
                    Group{
                        label(String(format:"ATLAS %02d",target)+" · "+["KESTREL","VANGUARD","BASTION"][min(2,max(0,Int(rows[10])))],55,38,515,true)
                        label(local("TARGET: ","CEL: ","ZIEL: ","ЦЕЛЬ: ")+name(target),56,80,470)
                        label(local("RANGE: ","ODL: ","DISTANZ: ","ДАЛЬНОСТЬ: ")+String(Int(rows[3]))+" m",56,106,330)
                        label(local("COURSE: ","KURS: ","KURS: ","КУРС: ")+(unlocked ? String(abs(course))+"° "+(course<0 ? local("LEFT","W LEWO","LINKS","ВЛЕВО"):local("RIGHT","W PRAWO","RECHTS","ВПРАВО")):local("LOCKED","NIEDOSTĘPNA","GESPERRT","ЗАКРЫТО")),56,132,460)
                        if completed{label(local("COMPLETED · REPLAY","UKOŃCZONA · MOŻNA POWTÓRZYĆ","ABGESCHLOSSEN · WIEDERHOLEN","ЗАВЕРШЕНО · ПОВТОРИТЬ"),56,159,435)}
                        label(local("ZONE ","STREFA ","ZONE ","ЗОНА ")+String(format:"%02d",Int(rows[5])),817,31,168)
                        label(local("ALTITUDE ","PUŁAP ","HÖHE ","ВЫСОТА ")+String(Int(rows[6])),817,54,168)
                        label(local("SPEED ","PRĘDKOŚĆ ","TEMPO ","СКОРОСТЬ ")+String(Int(rows[7])),817,77,168)
                        label(local("PROGRESS ","POSTĘP ","FORTSCHRITT ","ПРОГРЕСС ")+String(format:"%02d / %02d",Int(rows[8]),Int(rows[9])),1001,25,254)
                    }.allowsHitTesting(false)
                    ForEach(1...25,id:\.self){m in
                        let status=rows[32+(m-1)*10+7],x=CGFloat(1001+((m-1)%8)*32),y=CGFloat(55+((m-1)/8)*26)
                        Button{select(Int32(m))}label:{
                            Text(String(format:"%02d",m)).font(NP1160UIFont.size(0)).foregroundStyle(pearl)
                                .frame(width:29,height:22)
                                .background(status==2 ? Color(red:65/255,green:168/255,blue:139/255).opacity(174/255):status==1 ? Color(red:28/255,green:75/255,blue:98/255).opacity(170/255):Color(red:17/255,green:30/255,blue:43/255).opacity(165/255))
                                .overlay(alignment:.bottom){if m==target{Rectangle().fill(accent).frame(height:2)}}
                        }.buttonStyle(.plain).disabled(status==0).position(x:x+14.5,y:y+11)
                    }
                    if entry>0{
                        Text(local("MISSION ","MISJA ","MISSION ","МИССИЯ ")+String(format:"%02d",entry)+" · "+name(entry)).font(NP1160UIFont.size(0)).foregroundStyle(pearl).position(x:640,y:536).allowsHitTesting(false)
                        Button(action:enter){Text(local("ENTER / A · START MISSION","ENTER / A · ROZPOCZNIJ MISJĘ","ENTER / A · MISSION STARTEN","ENTER / A · НАЧАТЬ МИССИЮ")).font(NP1160UIFont.size(0)).foregroundStyle(accent).frame(width:310,height:45)}
                            .buttonStyle(.plain).position(x:640,y:582)
                    }
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k)
                    .frame(maxWidth:.infinity,maxHeight:.infinity)
            }
        }
    }
}
#endif
