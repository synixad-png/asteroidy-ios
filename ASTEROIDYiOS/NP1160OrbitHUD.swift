#if NP1160_NATIVE_CORE
import SwiftUI
import simd

/// PC Orbit50.OrbitNavigation50: use native live beacon positions,
/// visibility, readiness and Route51 bearing, plus the same Metal camera.
struct NP1160OrbitNavigationFrame:Equatable{
    struct Marker:Equatable{let mission:Int;let x,y:Float}
    struct Arrow:Equatable{let mission:Int;let x,y,dx,dy:Float}
    let markers:[Marker],arrow:Arrow?
    static func make(rows:[Float],matrices:NP1160FrameMatrices)->Self{
        guard rows.count==282,rows[0]>0,(1...25).contains(Int(rows[1])) else{return .init(markers:[],arrow:nil)}
        let target=Int(rows[1]),view=matrices.view
        let focalX=matrices.projection.columns.0.x,focalY=matrices.projection.columns.1.y
        func world(_ i:Int)->SIMD3<Float>{SIMD3(rows[i],rows[i+1],rows[i+2])}
        func project(_ p:SIMD3<Float>)->(x:Float,y:Float,depth:Float){
            let v=view*SIMD4(p,1),z = -v.z
            return (640+v.x*focalX*640/max(0.01,z),360-v.y*focalY*360/max(0.01,z),z)
        }
        var markers=[Marker]()
        for m in 1...25{
            let i=32+(m-1)*10
            if rows[i+9]>0{
                let p=project(world(i))
                if p.depth>0.4 && p.x>20 && p.x<1260 && p.y>250 && p.y<625{
                    markers.append(.init(mission:m,x:p.x,y:p.y))
                }
            }
        }
        guard rows[25]==0 else{return .init(markers:markers,arrow:nil)}
        let i=32+(target-1)*10,pos=world(16),bearing=world(22)
        var p=project(world(i))
        if p.depth<=0.4 || rows[i+9]==0{
            let n=simd_length(pos)>0.00001 ? simd_normalize(pos):SIMD3<Float>.zero
            p=project(pos+bearing*36+n*3)
        }
        var dx=p.x-640,dy=p.y-360
        if p.depth<=0.4{
            let b=view*SIMD4(bearing,0)
            dx=b.x*500;dy = -b.y*245
            if abs(dx)+abs(dy)<20{dx=500}
        }
        let scale=max(1,max(abs(dx)/540,abs(dy)/245))
        let x=640+dx/scale,y=max(255,min(605,360+dy/scale))
        var len=sqrt(dx*dx+dy*dy)
        if len<1{dx=0;dy = -1;len=1}
        return .init(markers:markers,arrow:.init(mission:target,x:x,y:y,dx:dx/len,dy:dy/len))
    }
}

/// True OrbitHud330 source grid/navigation with the same mission eligibility.
/// Only the input surface and safe-area fit are mobile adaptations.
struct NP1160OrbitHUD:View {
    let rows:[Float],language:Int
    let navigation:NP1160OrbitNavigationFrame?
    @Environment(\.np1160Insets) private var insets
    let select:(Int32)->Void,enter:()->Void
    private let pearl=Color(red:244/255,green:240/255,blue:232/255)
    private let accent=Color(red:82/255,green:217/255,blue:255/255)
    private func local(_ en:String,_ pl:String,_ de:String,_ ru:String)->String{[en,pl,de,ru][max(0,min(3,language))]}
    private func name(_ m:Int)->String{
        if m==25{return "AMIGA"}
        return ["NEW HOME","BOREAS","MIRROR","ECLIPSE","MORPH","AETHER"][min(5,max(0,(m-1)/4))]
    }
    private func label(_ layout:NP1160HUDViewport,_ text:String,_ x:CGFloat,_ y:CGFloat,_ width:CGFloat,_ prominent:Bool=false)->some View{
        Text(text).font(NP1160UIFont.size(prominent ? 1:0)).foregroundStyle(pearl)
            .frame(width:width,alignment:.leading)
            .scaleEffect(CGFloat(layout.scale)).frame(width:width*CGFloat(layout.scale),height:20*CGFloat(layout.scale))
            .position(layout.point(Double(x+width/2),Double(y+10),x<600 ? .topLeft:.topRight))
    }
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets),k=CGFloat(layout.scale)
            ZStack{
            if rows.count==282 && rows[0]>0{
                let target=Int(rows[1]),entry=Int(rows[2]),offset=32+(max(1,target)-1)*10
                let unlocked=rows[offset+7]>0,completed=rows[offset+7]==2
                let course=Int(rows[4])
                ZStack(alignment:.topLeading){
                    Group{
                        label(layout,String(format:"ATLAS %02d",target)+" · "+["KESTREL","VANGUARD","BASTION"][min(2,max(0,Int(rows[10])))],55,38,515,true)
                        label(layout,local("TARGET: ","CEL: ","ZIEL: ","ЦЕЛЬ: ")+name(target),56,80,470)
                        label(layout,local("RANGE: ","ODL: ","DISTANZ: ","ДАЛЬНОСТЬ: ")+String(Int(rows[3]))+" m",56,106,330)
                        label(layout,local("COURSE: ","KURS: ","KURS: ","КУРС: ")+(unlocked ? String(abs(course))+"° "+(course<0 ? local("LEFT","W LEWO","LINKS","ВЛЕВО"):local("RIGHT","W PRAWO","RECHTS","ВПРАВО")):local("LOCKED","NIEDOSTĘPNA","GESPERRT","ЗАКРЫТО")),56,132,460)
                        if completed{label(layout,local("COMPLETED · REPLAY","UKOŃCZONA · MOŻNA POWTÓRZYĆ","ABGESCHLOSSEN · WIEDERHOLEN","ЗАВЕРШЕНО · ПОВТОРИТЬ"),56,159,435)}
                        let telemetry=[
                            local("ZONE ","STREFA ","ZONE ","ЗОНА ")+String(format:"%02d",Int(rows[5])),
                            local("ALTITUDE ","PUŁAP ","HÖHE ","ВЫСОТА ")+String(Int(rows[6])),
                            local("SPEED ","PRĘDKOŚĆ ","TEMPO ","СКОРОСТЬ ")+String(Int(rows[7]))]
                        ForEach(0..<3,id:\.self){i in
                            Text(telemetry[i]).font(NP1160UIFont.size(0)).foregroundStyle(pearl)
                                .frame(width:168,alignment:.leading).scaleEffect(k).frame(width:168*k,height:20*k)
                                .position(x:CGFloat(layout.atlasLeft)-(84+16)*k,y:CGFloat(layout.top)+(41+CGFloat(i)*23)*k)
                        }
                        Text(local("PROGRESS ","POSTĘP ","FORTSCHRITT ","ПРОГРЕСС ")+String(format:"%02d / %02d",Int(rows[8]),Int(rows[9])))
                            .font(NP1160UIFont.size(0)).foregroundStyle(pearl).frame(width:254,alignment:.leading)
                            .scaleEffect(k).frame(width:254*k,height:20*k)
                            .position(x:CGFloat(layout.atlasLeft)+127*k,y:CGFloat(layout.top)+35*k)
                    }.allowsHitTesting(false)
                    ForEach(1...25,id:\.self){m in
                        let status=rows[32+(m-1)*10+7]
                        Button{select(Int32(m))}label:{
                            Text(String(format:"%02d",m)).font(.custom("DejaVuSans",size:max(10,14*k))).foregroundStyle(pearl)
                                .frame(width:CGFloat(layout.atlasStepX)-2,height:CGFloat(layout.atlasStepY)-2)
                                .background(status==2 ? Color(red:65/255,green:168/255,blue:139/255).opacity(174/255):status==1 ? Color(red:28/255,green:75/255,blue:98/255).opacity(170/255):Color(red:17/255,green:30/255,blue:43/255).opacity(165/255))
                                .overlay(alignment:.bottom){if m==target{Rectangle().fill(accent).frame(height:2)}}
                        }.buttonStyle(.plain).disabled(status==0).frame(width:CGFloat(layout.atlasStepX),height:CGFloat(layout.atlasStepY)).contentShape(Rectangle()).position(layout.atlasCenter(m))
                    }
                    if entry>0{
                        Text(local("MISSION ","MISJA ","MISSION ","МИССИЯ ")+String(format:"%02d",entry)+" · "+name(entry)).font(NP1160UIFont.size(0)).foregroundStyle(pearl).scaleEffect(k).position(layout.point(640,536,.bottomCenter)).allowsHitTesting(false)
                        Button(action:enter){Text(local("ENTER / A · START MISSION","ENTER / A · ROZPOCZNIJ MISJĘ","ENTER / A · MISSION STARTEN","ENTER / A · НАЧАТЬ МИССИЮ")).font(NP1160UIFont.size(0)).foregroundStyle(accent).frame(width:310,height:45)}
                            .buttonStyle(.plain).scaleEffect(k).frame(width:310*k,height:45*k).position(layout.point(640,582,.bottomCenter))
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
            }
            if let navigation{
                let sx=g.size.width/1280,sy=g.size.height/720
                let u=min(sx,sy)
                ForEach(navigation.markers,id:\.mission){m in
                    Text(String(format:"%02d",m.mission)).font(NP1160UIFont.size(0))
                        .foregroundStyle(pearl).scaleEffect(k).position(x:CGFloat(m.x)*sx,y:CGFloat(m.y)*sy).allowsHitTesting(false)
                }
                if let a=navigation.arrow{
                    let x=CGFloat(a.x)*sx,y=CGFloat(a.y)*sy
                    let dx=CGFloat(a.dx)*u,dy=CGFloat(a.dy)*u
                    Path{path in
                        path.move(to:CGPoint(x:x-dx*9-dy*9,y:y-dy*9+dx*9))
                        path.addLine(to:CGPoint(x:x+dx*14,y:y+dy*14))
                        path.addLine(to:CGPoint(x:x-dx*9+dy*9,y:y-dy*9-dx*9))
                        path.closeSubpath()
                    }.stroke(Color(red:110/255,green:240/255,blue:1),lineWidth:max(1.5,2.4*u)).allowsHitTesting(false)
                    Text(local("TARGET ","CEL ","ZIEL ","ЦЕЛЬ ")+String(format:"%02d",a.mission))
                        .font(NP1160UIFont.size(0)).foregroundStyle(accent).scaleEffect(k)
                        .position(x:x,y:y+26*u).allowsHitTesting(false)
                }
            }
            }.allowsHitTesting(true)
        }
    }
}
#endif
