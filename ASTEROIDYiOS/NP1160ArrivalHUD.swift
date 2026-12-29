#if NP1160_NATIVE_CORE
import SwiftUI
/// Existing mission approach information bar and 15-second progress, fitted
/// to the iPad/iPhone safe 16:9 interface rather than stretching text.
struct NP1160ArrivalHUD:View{
    let mission:Int,time:Float,language:Int,skip:()->Void
    @Environment(\.np1160Insets) private var insets
    private var name:String{
        if mission==25{return "AMIGA / BOING BALL"}
        return ["NEW HOME","BOREAS","MIRROR","ECLIPSE","MORPH","AETHER"][min(5,max(0,(mission-1)/4))]
    }
    private func local(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{[en,pl,de,ru][max(0,min(3,language))]}
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale),u=max(0,min(1,(time-14.52)/0.48)),fade=u*u*(3-2*u)
            ZStack{
                VStack(spacing:0){
                    Spacer()
                    ZStack(alignment:.topLeading){
                        Color(red:5/255,green:11/255,blue:18/255).opacity(179/255)
                        Rectangle().fill(Color(red:211/255,green:167/255,blue:99/255).opacity(228/255)).frame(width:g.size.width*CGFloat(min(1,max(0,time/15))),height:2*k)
                        HStack{
                            Text(String(format:"%02d",mission)+"  /  "+name+"   ·   "+local("Approach","PODEJŚCIE","Anflug","Подлёт")).font(.custom("DejaVuSans",size:14*k))
                            Spacer()
                            Button(action:skip){Text(local("ENTER / A  ·  Skip","ENTER / A  ·  POMIŃ","ENTER / A  ·  Überspringen","ENTER / A  ·  Пропустить")).font(.custom("DejaVuSans",size:14*k))}
                        }.foregroundStyle(Color(red:244/255,green:240/255,blue:232/255)).padding(.leading,CGFloat(layout.left)+20*k).padding(.trailing,CGFloat(layout.right)+20*k).padding(.top,12*k)
                    }.frame(height:53*k+CGFloat(layout.bottom))
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
                Color.black.opacity(Double(fade)).allowsHitTesting(false)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }
    }
}
#endif
