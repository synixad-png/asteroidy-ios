#if NP1160_NATIVE_CORE
import SwiftUI

struct NP1160DisplayOverlay:View{
    let retro:Bool,reading:String,orbit:Bool,combat:Bool
    @Environment(\.np1160Insets) private var insets
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale)
            ZStack{
                if retro{
                    Canvas{c,size in
                        var path=Path()
                        for y in stride(from:CGFloat(0),to:size.height,by:max(1,4*k)){path.move(to:CGPoint(x:0,y:y));path.addLine(to:CGPoint(x:size.width,y:y))}
                        c.stroke(path,with:.color(.black.opacity(24.0/255)),lineWidth:k)
                    }
                }
                if !reading.isEmpty{
                    Text(reading).font(NP1160UIFont.size(0)).foregroundColor(Color(red:1,green:250/255,blue:242/255).opacity(0.86))
                        .frame(width:255,alignment:.trailing).scaleEffect(k).frame(width:255*k,height:20*k).position(layout.point(1129,orbit ? 681:combat ? 550:100,orbit || combat ? .bottomRight:.topRight))
                }
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.allowsHitTesting(false)
    }
}
#endif
