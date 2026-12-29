#if NP1160_NATIVE_CORE
import SwiftUI
/// Existing mission approach information bar and 15-second progress, fitted
/// to the iPad/iPhone safe 16:9 interface rather than stretching text.
struct NP1160ArrivalHUD:View{
    let mission:Int,time:Float,language:Int,skip:()->Void
    private var name:String{
        if mission==25{return "AMIGA / BOING BALL"}
        return ["NEW HOME","BOREAS","MIRROR","ECLIPSE","MORPH","AETHER"][min(5,max(0,(mission-1)/4))]
    }
    private func local(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{[en,pl,de,ru][max(0,min(3,language))]}
    var body:some View{
        GeometryReader{g in
            let k=min(g.size.width/1280,g.size.height/720),u=max(0,min(1,(time-14.52)/0.48)),fade=u*u*(3-2*u)
            ZStack{
                VStack(spacing:0){
                    Spacer()
                    ZStack(alignment:.topLeading){
                        Color(red:5/255,green:11/255,blue:18/255).opacity(179/255)
                        Rectangle().fill(Color(red:211/255,green:167/255,blue:99/255).opacity(228/255)).frame(width:1280*CGFloat(min(1,max(0,time/15))),height:2)
                        HStack{
                            Text(String(format:"%02d",mission)+"  /  "+name+"   ·   "+local("Approach","PODEJŚCIE","Anflug","Подлёт")).font(NP1160UIFont.size(0))
                            Spacer()
                            Button(action:skip){Text(local("ENTER / A  ·  Skip","ENTER / A  ·  POMIŃ","ENTER / A  ·  Überspringen","ENTER / A  ·  Пропустить")).font(NP1160UIFont.size(0))}
                        }.foregroundStyle(Color(red:244/255,green:240/255,blue:232/255)).padding(.horizontal,30).padding(.top,18)
                    }.frame(height:53)
                }.frame(width:1280,height:720).scaleEffect(k).frame(width:1280*k,height:720*k)
                Color.black.opacity(Double(fade)).allowsHitTesting(false)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }
    }
}
#endif
