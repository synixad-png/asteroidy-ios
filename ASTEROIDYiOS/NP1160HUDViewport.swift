import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Uniform source-font/mesh scale with explicit edge anchors in the actual
/// safe screen. One geometry for SwiftUI Canvas, Metal and touch targets.
struct NP1160HUDViewport{
    enum Anchor{case topLeft,topCenter,topRight,center,bottomLeft,bottomCenter,bottomRight}
    let width,height,left,right,top,bottom,scale:Double
    init(width:Double,height:Double,left:Double=0,right:Double=0,top:Double=0,bottom:Double=0){
        let w=max(1,width.isFinite ? width:1),h=max(1,height.isFinite ? height:1)
        let margin=min(12,max(4,min(w/1280,h/720)*16))
        self.width=w;self.height=h
        self.left=min(w*0.25,max(0,left.isFinite ? left:0)+margin)
        self.right=min(w*0.25,max(0,right.isFinite ? right:0)+margin)
        self.top=min(h*0.25,max(0,top.isFinite ? top:0)+margin)
        self.bottom=min(h*0.25,max(0,bottom.isFinite ? bottom:0)+margin)
        scale=min((w-self.left-self.right)/1280,(h-self.top-self.bottom)/720)
    }
    // Physical phone layout, not a centered 16:9 touch overlay.
    // The full scene stays edge-to-edge; interactive targets respect all
    // safe insets and reserve the middle for steering / aiming.
    var compactPhone:Bool{width/height>=1.8 && height<=550}
    enum TouchSlot:Equatable{case pause,bomb,shield,boost,lance,armory,up,down,recenter,view,skip}
    var devButtonRect:CGRect{
        let w=76.0,h=44.0
        return CGRect(x:width-right-w,y:top,width:w,height:h)
    }
    func phoneTouchRect(_ slot:TouchSlot)->CGRect{
        let w=width-left-right,h=height-top-bottom
        let cx=left+w/2
        let bh=44.0,gap=6.0
        var x=cx,y=top+bh/2,bw=76.0
        switch slot{
        case .pause: break
        case .bomb,.shield,.boost:
            bw=88
            x=width-right-bw/2
            let step=max(bh+gap,h*0.13)
            let first=max(top+bh+gap+bh/2,top+h*0.30)
            let i=slot == .bomb ? 0:slot == .shield ? 1:2
            y=first+Double(i)*step
        case .lance,.armory:
            bw=92
            x=cx+(slot == .lance ? -1:1)*(bw+gap)/2
            y=height-bottom-bh/2
        case .up,.down,.recenter:
            bw=94
            let i=slot == .up ? -1:slot == .down ? 0:1
            x=cx+Double(i)*(bw+gap)
            y=height-bottom-bh/2
        case .view,.skip:
            bw=96
            x=cx+(slot == .view ? -1:1)*(bw+gap)/2
            y=height-bottom-bh/2
        }
        let rw=min(bw,w),rh=min(bh,h)
        return CGRect(x:min(max(left,x-rw/2),width-right-rw),
                      y:min(max(top,y-rh/2),height-bottom-rh),width:rw,height:rh)
    }
    var designWidth:Double{1280*scale}
    var designHeight:Double{720*scale}
    func origin(_ anchor:Anchor)->CGPoint{
        let centerX=(left+width-right-designWidth)/2,centerY=(top+height-bottom-designHeight)/2
        let x:Double,y:Double
        switch anchor{
        case .topLeft,.bottomLeft:x=left
        case .topRight,.bottomRight:x=width-right-designWidth
        default:x=centerX
        }
        switch anchor{
        case .topLeft,.topCenter,.topRight:y=top
        case .bottomLeft,.bottomCenter,.bottomRight:y=height-bottom-designHeight
        case .center:y=centerY
        }
        return CGPoint(x:x,y:y)
    }
    func point(_ x:Double,_ y:Double,_ anchor:Anchor)->CGPoint{
        let o=origin(anchor)
        return CGPoint(x:Double(o.x)+x*scale,y:Double(o.y)+y*scale)
    }
    func pixelRect(_ anchor:Anchor,pixelWidth:Double,pixelHeight:Double)->CGRect{
        let o=origin(anchor),sx=pixelWidth/width,sy=pixelHeight/height
        return CGRect(origin:CGPoint(x:CGFloat(Double(o.x)*sx),y:CGFloat(Double(o.y)*sy)),size:CGSize(width:CGFloat(designWidth*sx),height:CGFloat(designHeight*sy)))
    }
    // Keep an eight-column atlas readable and tappable on long, short
    // phones. On tablets this resolves to the original scaled source grid.
    var atlasStepX:Double{max(32*scale,min(32,(width-left-right)*0.043))}
    var atlasStepY:Double{max(26*scale,min(32,(height-top-bottom)*0.075))}
    var atlasLeft:Double{width-right-26*scale-8*atlasStepX}
    func atlasCenter(_ mission:Int)->CGPoint{
        let i=max(0,min(24,mission-1))
        return CGPoint(x:atlasLeft+(Double(i%8)+0.5)*atlasStepX,y:top+55*scale+(Double(i/8)+0.5)*atlasStepY)
    }
    func combatAnchor(_ widget:Int)->Anchor{
        switch widget{
        case 0...4,32:return .topRight
        case 5...11,40:return .bottomLeft
        case 12...23:return .bottomRight
        case 24,28...31:return .topLeft
        case 33...39:return .topCenter
        default:return .center
        }
    }
}

#if NP1160_NATIVE_CORE
import SwiftUI
import MetalKit
private struct NP1160InsetsKey:EnvironmentKey{static let defaultValue=W3ScreenInsets568()}
extension EnvironmentValues{
    var np1160Insets:W3ScreenInsets568{
        get{self[NP1160InsetsKey.self]}
        set{self[NP1160InsetsKey.self]=newValue}
    }
}
extension NP1160HUDViewport{
    init(size:CGSize,insets:W3ScreenInsets568){
        self.init(width:Double(size.width),height:Double(size.height),left:insets.left,right:insets.right,top:insets.top,bottom:insets.bottom)
    }
    func context(_ c:GraphicsContext,_ anchor:Anchor)->GraphicsContext{
        var q=c;let o=origin(anchor);q.translateBy(x:o.x,y:o.y);q.scaleBy(x:CGFloat(scale),y:CGFloat(scale));return q
    }
    func metalViewport(_ anchor:Anchor,drawable:MTLTexture)->MTLViewport{
        let r=pixelRect(anchor,pixelWidth:Double(drawable.width),pixelHeight:Double(drawable.height))
        return MTLViewport(originX:Double(r.minX),originY:Double(r.minY),width:Double(r.width),height:Double(r.height),znear:0,zfar:1)
    }
    init(view:MTKView){
        let s=view.window?.safeAreaInsets ?? view.safeAreaInsets
        self.init(width:Double(view.bounds.width),height:Double(view.bounds.height),left:Double(s.left),right:Double(s.right),top:Double(s.top),bottom:Double(s.bottom))
    }
}
#endif

