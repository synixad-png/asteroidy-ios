#if NP1160_NATIVE_CORE
import SwiftUI

struct NP1160DisplayOverlay:View{
    let retro:Bool,reading:String,orbit:Bool,combat:Bool
    var body:some View{
        GeometryReader{g in
            let k=min(g.size.width/1280,g.size.height/720)
            ZStack{
                if retro{
                    Canvas{c,_ in
                        var path=Path()
                        for y in stride(from:0,to:720,by:4){path.move(to:CGPoint(x:0,y:y));path.addLine(to:CGPoint(x:1280,y:y))}
                        c.stroke(path,with:.color(.black.opacity(24.0/255)),lineWidth:1)
                    }
                }
                if !reading.isEmpty{
                    Text(reading).font(NP1160UIFont.size(0)).foregroundColor(Color(red:1,green:250/255,blue:242/255).opacity(0.86))
                        .frame(width:255,alignment:.trailing).position(x:1129,y:orbit ? 681:combat ? 550:100)
                }
            }.frame(width:1280,height:720).scaleEffect(k).position(x:g.size.width/2,y:g.size.height/2)
        }.allowsHitTesting(false)
    }
}
#endif
