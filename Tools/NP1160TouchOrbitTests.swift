import Foundation
import simd
// Only the two matrices used by the extracted actual renderer projection.
struct NP1160FrameMatrices{let view,projection:simd_float4x4}
@main struct Test{
 static func main(){
    var count=0
    func check(_ ok:Bool){precondition(ok);count+=1}
    let layout=HudControlLayout600.defaults()
    for (w,h,l,r,t,b) in [(852.0,393.0,59.0,59.0,0.0,21.0),(1194,834,0,0,24,20),(1280,720,0,0,0,0)]{
      let viewport=CombatHUDViewport568(width:w,height:h,safeLeft:l,safeRight:r,safeTop:t,safeBottom:b)
      for id in ["control.pause","control.bomb","control.shield","control.boost"]{
        let f=HudControlLayout600.frame(layout.resolved(id),viewport:viewport,compact:h<550)
        check(f.centerX==(l+(w-l-r)/2));check(f.width>=44 && f.height>=44)
        check(HudControlLayout600.hit(x:f.centerX,y:f.centerY,layout:layout,viewport:viewport,compact:h<550)==id)
      }
    }
    for aspect:Float in [4.0/3.0,16.0/9.0,19.5/9.0]{
      let vertical:Float=2*min(1,aspect/(16.0/9.0))
      let projection=simd_float4x4(diagonal:SIMD4(vertical/aspect,vertical,1,1))
      let m=NP1160FrameMatrices(view:matrix_identity_float4x4,projection:projection)
      for target in 1...25{
        var rows=[Float](repeating:0,count:282);rows[0]=1;rows[1]=Float(target);rows[16]=100;rows[22]=1
        let i=32+(target-1)*10;rows[i]=3;rows[i+1] = -1;rows[i+2] = -20;rows[i+9]=1
        let f=NP1160OrbitNavigationFrame.make(rows:rows,matrices:m)
        check(f.arrow?.mission==target);check(f.markers.count==1)
        check(f.arrow!.x>640 && f.arrow!.y>360)
        check(abs(f.markers[0].x-(640+3*vertical/aspect*640/20))<0.001)
        rows[25]=1;check(NP1160OrbitNavigationFrame.make(rows:rows,matrices:m).arrow==nil)
        rows[25]=0;rows[i+9]=0
        let behind=NP1160OrbitNavigationFrame.make(rows:rows,matrices:m)
        check(behind.arrow != nil && behind.markers.isEmpty);check(behind.arrow!.x<=1180 && behind.arrow!.y>=255 && behind.arrow!.y<=605)
      }
    }
    print("STAGE63_TOUCH_ORBIT_SWIFT_PASS checks=\(count)")
 }
}
