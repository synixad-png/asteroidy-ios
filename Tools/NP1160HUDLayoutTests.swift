import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif
@main struct HUDLayoutTests{
 static func main(){
    var count=0
    func check(_ b:Bool,_ label:String){precondition(b,label);count+=1}
    let cases:[(String,Double,Double,Double,Double,Double,Double)]=[
        ("iPad 4:3 physical",1536,1152,0,0,24,20),
        ("iPad 13",1376,1032,0,0,0,20),
        ("iPad mini",1133,744,0,0,24,20),
        ("iPhone 15 Pro Max",932,430,59,59,0,21),
        ("iPhone Pro Max",956,440,62,62,0,21),
        ("iPhone reverse landscape",956,440,0,62,0,21),
        ("16:9",1280,720,0,0,0,0)]
    for (name,w,h,l,r,t,b) in cases{
        let v=NP1160HUDViewport(width:w,height:h,left:l,right:r,top:t,bottom:b)
        for anchor:NP1160HUDViewport.Anchor in [.topLeft,.topCenter,.topRight,.center,.bottomLeft,.bottomCenter,.bottomRight]{
            let rect=v.pixelRect(anchor,pixelWidth:2*w,pixelHeight:2*h)
            check(rect.minX>=2*l && rect.maxX<=2*(w-r)+0.01 && rect.minY>=2*t && rect.maxY<=2*(h-b)+0.01,"safe rect "+name)
            check(abs(rect.width/rect.height-1280.0/720)<0.00001,"uniform projection")
            for (x,y) in [(0.0,0.0),(91,612),(777,29),(1220,680),(640,360),(1280,720)]{
                let p=v.point(x,y,anchor)
                check(abs(p.x*2-(rect.minX+x/1280*rect.width))<0.00001,"Metal x / Canvas x")
                check(abs(p.y*2-(rect.minY+y/720*rect.height))<0.00001,"Metal y / Canvas y")
            }
        }
        check(v.combatAnchor(0) == .topRight && v.combatAnchor(5) == .bottomLeft && v.combatAnchor(12) == .bottomRight,"corner map")
        let top=v.point(1210,14,.topRight),radar=v.point(91,612,.bottomLeft),pickup=v.point(1220,680,.bottomRight)
        check(top.y<t+40+v.scale*14 && top.x>w*0.70,"top counter")
        check(radar.x<w*0.2 && radar.y>h*0.75,"radar corner")
        check(pickup.x>w*0.75 && pickup.y>h*0.85,"bottom icon")
        check(v.point(4,612,.bottomLeft).x>=l,"radar W visible")
        check(v.point(1254,694,.bottomRight).x<=w-r && v.point(1254,694,.bottomRight).y<=h-b,"pickup labels safe")
        if h/w>0.70{
            let oldTop=(h-v.designHeight)/2+14*v.scale,oldBottom=(h-v.designHeight)/2+680*v.scale
            check(top.y<oldTop-v.scale*20 && pickup.y>oldBottom+v.scale*20,"iPad edge correction")
        }
        for i in 1...25{
            let p=v.atlasCenter(i)
            check(p.x-v.atlasStepX/2>=l && p.x+v.atlasStepX/2<=w-r,"atlas width")
            check(p.y-v.atlasStepY/2>=t && p.y+v.atlasStepY/2<=h-b,"atlas height")
            if i%8 != 0 && i<25{check(abs(v.atlasCenter(i+1).x-p.x-v.atlasStepX)<0.00001,"atlas nonoverlap")}
        }
        let dev=v.devButtonRect
        check(dev.minX>=l && dev.maxX<=w-r && dev.minY>=t && dev.maxY<=h-b,"DEV visible "+name)
        check(dev.width>=44 && dev.height>=44,"DEV reachable "+name)
        if v.compactPhone{
            let combat:[NP1160HUDViewport.TouchSlot]=[.pause,.bomb,.shield,.boost,.lance,.armory]
            let orbit:[NP1160HUDViewport.TouchSlot]=[.pause,.up,.down,.recenter]
            let trophy:[NP1160HUDViewport.TouchSlot]=[.pause,.view,.skip]
            for group in [combat,orbit,trophy]{
                let boxes=group.map{v.phoneTouchRect($0)}
                for (i,box) in boxes.enumerated(){
                    check(box.minX>=l && box.maxX<=w-r && box.minY>=t && box.maxY<=h-b,"touch safety "+name)
                    check(box.width>=44 && box.height>=44,"touch target "+name)
                    for j in 0..<i{check(!box.intersects(boxes[j]),"nonoverlap "+name)}
                }
            }
            let pause=v.phoneTouchRect(.pause)
            check(abs(pause.midX-(v.left+w-v.right)/2)<0.001,"pause center")
            for slot in [NP1160HUDViewport.TouchSlot.bomb,.shield,.boost]{
                let f=v.phoneTouchRect(slot)
                check(f.minX>w*0.75 && f.maxY<h*0.78,"right controls avoid center and HUD "+name)
            }
            check(v.phoneTouchRect(.armory).maxY>h*0.85,"bottom armory")
            check(v.phoneTouchRect(.lance).maxY>h*0.85,"bottom LANCE")
            // Reproduce build 72's out-of-bounds raw-point coordinate.
            check(w<1190 && dev.midX<w-r,"old DEV defect fixed")
        }
        print("HUD_LAYOUT_DEVICE_PASS \(name) scale=\(v.scale) status=\(top) radar=\(radar) pickup=\(pickup)")
    }
    print("STAGE64_HUD_LAYOUT_PASS checks=\(count)")
 }
}

