#if NP1160_NATIVE_CORE
import MetalKit
import UIKit
import simd

/// One immutable glyph atlas for all world-space relay/vortex labels.
/// Use the same registered DejaVu Sans as the mission HUD; no per-hit texture
/// upload and no second view or independently sampled animation clock.
final class NP1160WorldHUDMetal{
    enum Failure:Error{case font,metal}
    private struct Glyph{let u0,v0,u1,v1,advance:Float}
    private final class Atlas{
        let texture:MTLTexture,glyphs:[Character:Glyph]
        init(device:MTLDevice)throws{
            guard NP1160UIFont.loaded,let font=UIFont(name:"DejaVuSans",size:14)else{throw Failure.font}
            let chars=Array(Set(("0123456789 /·ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzĄĆĘŁŃÓŚŹŻąćęłńóśźżÄÖÜäöüßАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя" as String))).sorted()
            let columns=12,cell:CGFloat=22,height:CGFloat=24
            let rows=(chars.count+columns-1)/columns,size=CGSize(width:CGFloat(columns)*cell,height:CGFloat(rows)*height)
            let format=UIGraphicsImageRendererFormat();format.scale=2;format.opaque=false;format.preferredRange = .standard
            let attributes:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:UIColor.white]
            var glyphs=[Character:Glyph]()
            let image=UIGraphicsImageRenderer(size:size,format:format).image{_ in
                for(i,ch)in chars.enumerated(){
                    let x=CGFloat(i%columns)*cell,y=CGFloat(i/columns)*height,s=String(ch) as NSString
                    s.draw(at:CGPoint(x:x+1,y:y+1),withAttributes:attributes)
                    glyphs[ch]=Glyph(u0:Float(x/size.width),v0:Float(y/size.height),u1:Float((x+cell)/size.width),v1:Float((y+height)/size.height),advance:Float(s.size(withAttributes:attributes).width))
                }
            }
            guard let cg=image.cgImage else{throw Failure.font}
            let opts:[MTKTextureLoader.Option:Any]=[.SRGB:false,.origin:MTKTextureLoader.Origin.topLeft]
            do{texture=try MTKTextureLoader(device:device).newTexture(cgImage:cg,options:opts)}catch{
                guard let png=image.pngData()else{throw NP1160TextureLoader.Failure(description:"HUD atlas: PNG conversion failed; \(error)")}
                texture=try NP1160TextureLoader.load(device,png,opts,label:"world HUD glyph atlas")
            }
            self.glyphs=glyphs
        }
    }
    private static let lock=NSLock()
    private static var atlases=[ObjectIdentifier:Atlas]()
    private static func atlas(_ device:MTLDevice)throws->Atlas{
        lock.lock();defer{lock.unlock()};let key=ObjectIdentifier(device)
        if let a=atlases[key]{return a};let a=try Atlas(device:device);atlases[key]=a;return a
    }
    private struct Key:Hashable{let kind,hp,maxHP,landed,language:Int}
    private var labels=[Key:String]()
    private var bars=[Float](),glyphs=[Float]()
    private let atlas:Atlas,barPipeline,textPipeline:MTLRenderPipelineState
    init(device:MTLDevice)throws{
        atlas=try Self.atlas(device)
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ v:String,_ f:String)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:v);d.fragmentFunction=l.makeFunction(name:f)
            d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float
            let a=d.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .sourceAlpha;a.destinationRGBBlendFactor = .oneMinusSourceAlpha;a.sourceAlphaBlendFactor = .one;a.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            return try device.makeRenderPipelineState(descriptor:d)
        }
        barPipeline=try pipeline("np1160HudStatusVertex","np1160HudStatusFragment")
        textPipeline=try pipeline("np1160WorldHUDTextVertex","np1160WorldHUDTextFragment")
        bars.reserveCapacity(4*12*7);glyphs.reserveCapacity(4*32*12*8)
    }
    private func box(_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ tint:SIMD4<Float>){
        guard w>0,h>0 else{return}
        for p in [SIMD2(x,y),SIMD2(x+w,y),SIMD2(x+w,y+h),SIMD2(x,y),SIMD2(x+w,y+h),SIMD2(x,y+h)]{
            bars.append(contentsOf:[p.x,p.y,0,tint.x,tint.y,tint.z,tint.w])
        }
    }
    private func text(_ value:String,_ center:Float,_ y:Float,_ width:Float){
        let run=value.compactMap{atlas.glyphs[$0]}
        let measured=run.reduce(Float(0)){$0+$1.advance}
        let scale=min(1,max(0.01,(width-2)/max(1,measured)))
        for shadow in [true,false]{
            let color:SIMD4<Float>=shadow ? SIMD4(2/255,8/255,14/255,175/255):SIMD4(244/255,240/255,232/255,1)
            var cursor=center-measured*scale*0.5+(shadow ? 0.8*scale:0)
            let yy=y+(shadow ? scale:0)
            for g in run{
                let x0=cursor-scale,y0=yy-scale,x1=x0+22*scale,y1=y0+24*scale
                for p in [SIMD4(x0,y0,g.u0,g.v0),SIMD4(x1,y0,g.u1,g.v0),SIMD4(x1,y1,g.u1,g.v1),SIMD4(x0,y0,g.u0,g.v0),SIMD4(x1,y1,g.u1,g.v1),SIMD4(x0,y1,g.u0,g.v1)]{
                    glyphs.append(contentsOf:[p.x,p.y,p.z,p.w,color.x,color.y,color.z,color.w])
                }
                cursor+=g.advance*scale
            }
        }
    }
    func encode(_ e:MTLRenderCommandEncoder,rows:UnsafeBufferPointer<Float>,core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568,fit:SIMD2<Float>,depth:MTLDepthStencilState)throws{
        if rows.isEmpty{return}
        bars.removeAll(keepingCapacity:true);glyphs.removeAll(keepingCapacity:true)
        let language=Int(try core.language())
        for i in stride(from:0,to:rows.count,by:7){
            let relay=rows[i]==1,x=rows[i+1],y=rows[i+2],hp=rows[i+3],maxHP=rows[i+4],fraction=max(0,min(1,hp/max(1,maxHP)))
            if relay{
                box(x-26,y,52,4,SIMD4(12/255,17/255,28/255,180/255))
                box(x-26,y,52*fraction,4,SIMD4(235/255,172/255,51/255,235/255))
            }else{
                box(x-39,y-22,78,4,SIMD4(12/255,17/255,28/255,190/255))
                box(x-39,y-22,78*fraction,4,SIMD4(1,124/255,39/255,245/255))
            }
            let key=Key(kind:Int(rows[i]),hp:Int(hp),maxHP:Int(maxHP),landed:Int(rows[i+5]),language:language)
            if labels[key]==nil{if labels.count>=64{labels.removeAll(keepingCapacity:true)};labels[key]=try core.worldMarkText(Int32(i/7))}
            if let value=labels[key]{
                // MissionHudText1117's centered text is measured in its given
                // rectangle: relay x-48/+96, vortex x/+150.
                text(value,relay ? x:x+75,relay ? y-13:y-36,relay ? 96:150)
            }
        }
        var scale=fit;e.setDepthStencilState(depth);e.setCullMode(.none)
        if let b=arena.upload(bars,as:.worldHudBars){
            e.setRenderPipelineState(barPipeline);e.setVertexBuffer(b,offset:0,index:0);e.setVertexBytes(&scale,length:8,index:1);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:bars.count/7)
        }
        if let g=arena.upload(glyphs,as:.worldHudGlyphs){
            e.setRenderPipelineState(textPipeline);e.setVertexBuffer(g,offset:0,index:0);e.setVertexBytes(&scale,length:8,index:1);e.setFragmentTexture(atlas.texture,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:glyphs.count/8)
        }
    }
}
#endif
