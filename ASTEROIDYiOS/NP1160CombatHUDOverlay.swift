#if NP1160_NATIVE_CORE
import SwiftUI
enum NP1160HudPainter{
    static func col(_ r:Double,_ g:Double,_ b:Double,_ a:Double=255)->Color{Color(red:r/255,green:g/255,blue:b/255).opacity(a/255)}
    static func energyWave(_ x:Float,_ time:Double,_ seed:Float)->Float{
        let a=Double(x)*17.3-time*2.9+Double(seed),b=Double(x)*41.7+time*4.3+Double(seed)*1.73,d=Double(x)*82.9-time*5.8+Double(seed)*0.57
        return Float(0.53*sin(a)+0.30*sin(b)+0.17*sin(d))
    }
    static func tint(_ style:Int,_ layer:Int)->Color{
        let rgba:[[[Double]]]=[[[255,32,23,18],[255,41,24,46],[231,20,11,128],[255,60,31,210],[255,205,150,235]],[[255,93,6,20],[255,124,17,53],[238,103,5,140],[255,178,38,223],[255,237,166,242]],[[37,255,50,18],[55,252,56,49],[16,205,47,129],[104,255,72,212],[228,255,187,236]]]
        let v=rgba[style][layer];return col(v[0],v[1],v[2],v[3])
    }
    static func poly(_ c:GraphicsContext,_ p:[CGPoint],_ color:Color){guard let first=p.first else{return};var path=Path();path.move(to:first);for pt in p.dropFirst(){path.addLine(to:pt)};path.closeSubpath();c.fill(path,with:.color(color))}
    static func line(_ c:GraphicsContext,_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ color:Color,_ width:CGFloat=1){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(color),lineWidth:width)}
    static func arc(_ c:GraphicsContext,cx:CGFloat,cy:CGFloat,r:CGFloat,start:Double,sweep:Double,color:Color,width:CGFloat){
        var p=Path();let steps=max(8,Int(ceil(abs(sweep)/4)))
        for i in 0...steps{let a=(start+sweep*Double(i)/Double(steps))*Double.pi/180;let pt=CGPoint(x:cx+r*CGFloat(cos(a)),y:cy+r*CGFloat(sin(a)));if i==0{p.move(to:pt)}else{p.addLine(to:pt)}}
        c.stroke(p,with:.color(color),lineWidth:width)
    }
    static func corona(_ c:GraphicsContext,cx:CGFloat,cy:CGFloat,r:CGFloat,time:Double){
        arc(c,cx:cx,cy:cy,r:r+5,start:-45,sweep:172,color:col(43,183,214,24),width:3.6)
        arc(c,cx:cx,cy:cy,r:r+5,start:149,sweep:152,color:col(50,172,202,21),width:3.1)
        func pt(_ radius:CGFloat,_ angle:Double)->CGPoint{CGPoint(x:cx+radius*CGFloat(cos(angle)),y:cy+radius*CGFloat(sin(angle)))}
        for i in 0..<11{
            let j=Double(i),angle=(j+0.35)*Double.pi*2/11+0.075*sin(time*0.43+j*1.41)
            let pulse=0.5+0.5*sin(time*(1.15+0.13*Double(i%3))+j*2.1),flame=CGFloat(3+6.5*pulse),r0=r+0.5
            let tip=pt(r+flame,angle+0.034*sin(time*0.83+j*0.7)),middle=pt(r0+flame*0.55,angle),amber=i==2||i==7
            poly(c,[pt(r0,angle-0.054),tip,pt(r0,angle+0.055)],amber ? col(254,136,46,37):col(38,191,214,37))
            line(c,middle.x,middle.y,tip.x,tip.y,amber ? col(255,182,77,70):col(117,236,245,70),0.65)
        }
    }
    static func gauge(_ c:GraphicsContext,_ style:Int,_ x:Float,_ y:Float,_ current:Float,_ maximum:Float,width:Float,time:Double){
                    let length=(width-2)*max(0,min(1,current/max(1,maximum))),left=x+1
                    poly(c,[CGPoint(x:CGFloat(x+2),y:CGFloat(y)),CGPoint(x:CGFloat(x+width),y:CGFloat(y)),CGPoint(x:CGFloat(x+width-2),y:CGFloat(y+9)),CGPoint(x:CGFloat(x),y:CGFloat(y+9))],col(8,22,31,160))
                    line(c,CGFloat(x+1),CGFloat(y-0.4),CGFloat(x+width-0.6),CGFloat(y-0.4),col(90,123,134,69),0.7)
                    line(c,CGFloat(x),CGFloat(y+9.3),CGFloat(x+width-2),CGFloat(y+9.3),col(74,101,111,55),0.7)
                    guard length>=0.05 else{return}
                    let steps=max(4,min(34,Int(ceil(length/5))))
                    for layer in 0..<5{
                        let radius:[Float]=[9.1,6.9,4.1,2.35,0.78],jitter:[Float]=[2.6,2.35,1.65,0.88,0.36]
                        var top=[CGPoint](),bottom=[CGPoint]()
                        for i in 0...steps{
                            let local=length*Float(i)/Float(steps),coord=local/(width-2),px=left+local
                            let flow=Float(0.42*sin(Double(coord)*8.1-time*2.1+Double(style)*0.73))
                            let topNoise=energyWave(coord,time,Float(style)*0.91+1.2),bottomNoise=energyWave(coord,time,Float(style)*0.67+3.8)
                            let cap=min(1,max(0.16,min((local+3)/6,(length-local+2)/7))),half=radius[layer]*cap
                            top.append(CGPoint(x:CGFloat(px),y:CGFloat(y+4.5+flow-half+topNoise*jitter[layer]*cap)))
                            bottom.append(CGPoint(x:CGFloat(px),y:CGFloat(y+4.5+flow+half+bottomNoise*jitter[layer]*cap)))
                        }
                        poly(c,top+Array(bottom.reversed()),tint(style,layer))
                    }
                    for j in 0..<7{
                        let drift=Float((Double(j)*0.61803398875+time*(0.072+0.011*Double(j%3))+Double(style)*0.17).truncatingRemainder(dividingBy:1))
                        let local=drift*length;if length-local<3.5{continue}
                        let xx=left+local,reach=2.5+5.3*abs(energyWave(local/(width-2),time,Float(style)+Float(j)*0.89))
                        let upper=j%2==0,edge=y+(upper ? -0.3:9.3),tip=edge+(upper ? -reach:reach)
                        poly(c,[CGPoint(x:CGFloat(xx-1.6),y:CGFloat(edge)),CGPoint(x:CGFloat(xx+0.8),y:CGFloat(tip)),CGPoint(x:CGFloat(xx+4.4),y:CGFloat(edge+0.4*(upper ? 1:-1)))],tint(style,2))
                    }
                    c.fill(Path(ellipseIn:CGRect(x:CGFloat(left+length-1.65),y:CGFloat(y+2.9),width:2.8,height:3.2)),with:.color(tint(style,4).opacity(90/235)))
                }
}
/// Source flat HUD layer. Original rotating status meshes and countdown
/// heartbeat are drawn by the separate native Metal pass beneath this layer.
struct NP1160CombatHUDOverlay:View{
    let rows:[Float],labels:[String],radar:[Float]
    @Environment(\.np1160Insets) private var insets
    private let pearl=Color(red:244/255,green:240/255,blue:232/255)
    private func col(_ r:Double,_ g:Double,_ b:Double,_ a:Double=255)->Color{NP1160HudPainter.col(r,g,b,a)}
    var body:some View{
        GeometryReader{g in
            let layout=NP1160HUDViewport(size:g.size,insets:insets)
            Canvas{context,_ in
                guard rows.count==392,rows[0]>0,labels.count==33 else{return}
                func widget(_ i:Int,_ draw:(GraphicsContext)->Void){
                    let n=64+i*8;guard rows[n]>0 else{return}
                    var c=layout.context(context,layout.combatAnchor(i))
                    c.concatenate(CGAffineTransform(a:CGFloat(rows[n+1]),b:CGFloat(rows[n+2]),c:CGFloat(rows[n+3]),d:CGFloat(rows[n+4]),tx:CGFloat(rows[n+5]),ty:CGFloat(rows[n+6])))
                    draw(c)
                }
                func text(_ c:GraphicsContext,_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:Int,_ width:CGFloat,_ anchor:UnitPoint = .topLeading){
                    let font=NP1160UIFont.size(size)
                    var f=font,m=c.resolve(Text(s).font(font)).measure(in:CGSize(width:4000,height:100)).width
                    if m>width-2 && size==0{f=NP1160UIFont.size(7);m=c.resolve(Text(s).font(f)).measure(in:CGSize(width:4000,height:100)).width
                        if m>width-2{f=NP1160UIFont.size(6);m=c.resolve(Text(s).font(f)).measure(in:CGSize(width:4000,height:100)).width}}
                    let scale=min(1,max(0.01,(width-2)/max(1,m)));var d=c;d.translateBy(x:x,y:y);d.scaleBy(x:scale,y:scale)
                    d.draw(Text(s).font(f).foregroundColor(col(2,8,14,175)),at:CGPoint(x:0.8,y:1),anchor:anchor)
                    d.draw(Text(s).font(f).foregroundColor(pearl),at:.zero,anchor:anchor)
                }
                func rect(_ c:GraphicsContext,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:Color){c.fill(Path(CGRect(x:x,y:y,width:max(0,w),height:max(0,h))),with:.color(color))}
                func line(_ c:GraphicsContext,_ x:CGFloat,_ y:CGFloat,_ x2:CGFloat,_ y2:CGFloat,_ color:Color,_ width:CGFloat=1){var p=Path();p.move(to:CGPoint(x:x,y:y));p.addLine(to:CGPoint(x:x2,y:y2));c.stroke(p,with:.color(color),lineWidth:width)}
                func poly(_ c:GraphicsContext,_ p:[CGPoint],_ color:Color){guard let first=p.first else{return};var path=Path();path.move(to:first);for pt in p.dropFirst(){path.addLine(to:pt)};path.closeSubpath();c.fill(path,with:.color(color))}
                widget(5){c in
                    let cx:CGFloat=91,cy:CGFloat=612,r:CGFloat=69
                    func arc(_ radius:CGFloat,_ start:Double,_ sweep:Double,_ color:Color,_ width:CGFloat,_ offset:CGFloat=0){
                        var p=Path();let steps=max(8,Int(ceil(abs(sweep)/4)))
                        for i in 0...steps{
                            let a=(start+sweep*Double(i)/Double(steps))*Double.pi/180
                            let pt=CGPoint(x:cx+radius*CGFloat(cos(a)),y:cy+offset+radius*CGFloat(sin(a)))
                            if i==0{p.move(to:pt)}else{p.addLine(to:pt)}
                        }
                        c.stroke(p,with:.color(color),lineWidth:width)
                    }
                    arc(r+4,0,360,col(3,12,19,130),3.2,1.8)
                    arc(r+3,128,234,col(134,162,171,148),1.7)
                    arc(r+3,-52,128,col(27,167,186,180),1.9)
                    arc(r-2,0,360,col(19,121,141,117),0.9)
                    arc(r-24,0,360,col(17,111,128,78),0.85)
                    arc(r-42,0,360,col(18,106,122,48),0.7)
                    for i in 0..<32{
                        let angle=Double(i)*Double.pi/16,l:CGFloat=i%8==0 ? 7:(i%4==0 ? 4:2)
                        let x=CGFloat(cos(angle)),y=CGFloat(sin(angle))
                        line(c,cx+(r-2)*x,cy+(r-2)*y,cx+(r-2-l)*x,cy+(r-2-l)*y,i%8==0 ? col(72,192,205,191):col(62,127,140,77),i%8==0 ? 1.2:0.7)
                    }
                    line(c,cx-r+8,cy,cx+r-8,cy,col(28,104,116,30),0.7)
                    line(c,cx,cy-r+8,cx,cy+r-8,col(28,104,116,30),0.7)
                    for i in stride(from:0,to:radar.count,by:7){
                        guard i+6<radar.count else{break}
                        let x=CGFloat(radar[i]),y=CGFloat(radar[i+1]),d=CGFloat(radar[i+2])
                        c.fill(Path(ellipseIn:CGRect(x:x-d-1,y:y-d-1,width:2*d+2,height:2*d+2)),with:.color(col(3,11,17,150)))
                        c.fill(Path(ellipseIn:CGRect(x:x-d,y:y-d,width:2*d,height:2*d)),with:.color(Color(red:Double(radar[i+3]),green:Double(radar[i+4]),blue:Double(radar[i+5])).opacity(Double(radar[i+6]))))
                    }
                    poly(c,[CGPoint(x:cx,y:cy-14),CGPoint(x:cx-11,y:cy+10),CGPoint(x:cx,y:cy+5),CGPoint(x:cx+11,y:cy+10)],col(1,15,21,170))
                    poly(c,[CGPoint(x:cx,y:cy-13),CGPoint(x:cx-8,y:cy+8),CGPoint(x:cx,y:cy+3),CGPoint(x:cx+8,y:cy+8)],col(65,205,212))
                    text(c,"N",cx-4,cy-r-22,0,20);text(c,"S",cx-4,cy+r+4,0,20)
                    text(c,"W",cx-r-18,cy-9,0,19);text(c,"E",cx+r+8,cy-9,0,19)
                }
                let xs:[CGFloat]=[777,936,1050,1195],ws:[CGFloat]=[151,106,147,82]
                for i in 0..<4{widget(i){c in text(c,labels[i],xs[i]+32,14,7,ws[i]-34);text(c,labels[4+i],xs[i]+32,27,5,ws[i]-34)}}
                for i in 0..<3{
                    let y=Float(565+48*i)
                    widget(6+i*2){c in text(c,labels[8+i],191,CGFloat(y),0,90)}
                    widget(7+i*2){c in NP1160HudPainter.gauge(c,i,191,y+19,rows[2+i*2],rows[3+i*2],width:148,time:Double(rows[1]))}
                }
                for i in 0..<4{
                    let x=CGFloat(920+100*i)
                    widget(13+i*3){c in if i==0{text(c,labels[11],x,653,0,90,.top);text(c,labels[12],x,665,0,90,.top)}else{text(c,labels[12+i],x,658,0,90,.top)}}
                    widget(14+i*3){c in text(c,labels[16+i],x,680,0,88,.top)}
                }
                if rows[26]>0{widget(24){c in text(c,labels[20],385,188,0,570)}}
                if rows[13]>0{widget(25){c in text(c,labels[21],640,296,4,450,.top)}}
                else if rows[27]>0{widget(25){c in text(c,labels[22],640,304,1,450,.top)}}
                else if rows[28]>0{widget(27){c in text(c,labels[23],640,310,5,460,.top)}}
                if rows[25]>0{
                    widget(28){c in text(c,labels[24],20,96,0,340)}
                    widget(29){c in text(c,labels[25],20,119,0,560)}
                }
                if rows[23]>0{widget(30){c in text(c,labels[26],20,147,0,300)};widget(31){c in rect(c,20,168,180*CGFloat(rows[24]),2,col(82,230,221))}}
                if rows[18]>0{
                    widget(34){c in text(c,labels[27],432,92,0,330)}
                    widget(35){c in text(c,labels[28],955,92,0,160,.topTrailing)}
                    widget(36){c in rect(c,432,116,515,5,col(38,48,65,65));rect(c,432,116,515*CGFloat(rows[19]),5,rows[20]>0 ? col(255,96,134):col(75,216,255))}
                    widget(37){c in text(c,labels[29],689.5,125,0,515,.top)}
                    if rows[21]>0{widget(38){c in text(c,labels[30],689.5,150,0,515,.top)};widget(39){c in rect(c,432,171,515*CGFloat(rows[22]),3,col(255,97,78))}}
                }
                if rows[29]>0{text(layout.context(context,.topCenter),labels[31],640,116,5,1280,.top)}
                if rows[33]>0{widget(32){c in text(c,labels[32],1254,93,0,286,.topTrailing)}}
                if rows[36]>2{NP1160HudPainter.corona(layout.context(context,.bottomLeft),cx:CGFloat(rows[34]),cy:CGFloat(rows[35]),r:CGFloat(rows[36]),time:Double(rows[1]))}
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.allowsHitTesting(false)
    }
}
#endif
