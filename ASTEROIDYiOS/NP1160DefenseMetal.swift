#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Exact NP1160 source panels, active impact and existing fuel gauge.
/// No selection circle, collision markers or new gameplay effects.
/// GPU expands source line widths into screen-space quads; depth is still 3D.
final class NP1160DefenseMetal{
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{
        var vp:simd_float4x4;var centerRadius:SIMD4<Float>;var rotation:simd_float4x4
        var localViewPanel,rightDistance,upRing,towardTime,tintStrength,flashFuelBurnPilot,resPass:SIMD4<Float>
    }
    private struct Arc{var range,color:SIMD4<Float>}
    private let mesh:MTLBuffer
    private let fill,edge,impact,arc,sparks:MTLRenderPipelineState
    private let depth:MTLDepthStencilState
    init(device:MTLDevice,format:MTLPixelFormat)throws{
        mesh=try NP1160NativeAssets.withBytes(.defensePanels){r in
            guard r.count==540*9*4,let b=device.makeBuffer(bytes:r.baseAddress!,length:r.count,options:[])else{throw Failure.malformed}
            return b
        }
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ fragment:String="np1160DefenseFragment")throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor();d.vertexFunction=l.makeFunction(name:vertex);d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat=format;d.depthAttachmentPixelFormat = .depth32Float
            let a=d.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .sourceAlpha;a.destinationRGBBlendFactor = .one
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        fill=try pipeline("np1160DefenseFillVertex");edge=try pipeline("np1160DefenseEdgeVertex")
        impact=try pipeline("np1160DefenseImpactVertex");arc=try pipeline("np1160DefenseArcVertex")
        sparks=try pipeline("np1160DefenseSparkVertex","np1160DefenseSparkFragment")
        let s=MTLDepthStencilDescriptor();s.depthCompareFunction = .lessEqual;s.isDepthWriteEnabled=false
        guard let state=device.makeDepthStencilState(descriptor:s)else{throw Failure.metal};depth=state
    }
    func encode(_ e:MTLRenderCommandEncoder,core:NP1160NativeSession,matrices:NP1160FrameMatrices,width:Int,height:Int)throws{
        try core.withDefenseFrame{r in
            for i in stride(from:0,to:r.count,by:44){
                func v(_ j:Int)->SIMD4<Float>{SIMD4(r[i+j],r[i+j+1],r[i+j+2],r[i+j+3])}
                var u=Uniforms(vp:matrices.projection*matrices.view,centerRadius:v(0),rotation:simd_float4x4(columns:(v(4),v(8),v(12),v(16))),
                               localViewPanel:v(20),rightDistance:v(24),upRing:v(28),towardTime:v(32),tintStrength:v(36),flashFuelBurnPilot:v(40),resPass:SIMD4(Float(width),Float(height),0,0))
                e.setDepthStencilState(depth);e.setCullMode(.none)
                func bind(){e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)}
                if u.localViewPanel.w>0.5{
                    e.setVertexBuffer(mesh,offset:0,index:0)
                    for pass in 0...1{
                        u.resPass.z=Float(pass)
                        e.npSetRenderPipelineState(fill);bind();e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:540*3)
                        e.npSetRenderPipelineState(edge);bind();e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:540*6)
                    }
                }
                func ring(_ start:Float,_ end:Float,_ radius:Float,_ pixelWidth:Float,_ tint:SIMD4<Float>){
                    guard end>start,tint.w>0 else{return}
                    var a=Arc(range:SIMD4(start,end,radius,pixelWidth),color:tint)
                    e.npSetRenderPipelineState(arc);bind();e.setVertexBytes(&a,length:MemoryLayout<Arc>.stride,index:2)
                    e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:max(1,Int(ceil((end-start)*96)))*6)
                }
                let flash=u.flashFuelBurnPilot.x,fuel=u.flashFuelBurnPilot.y,burn=u.flashFuelBurnPilot.z>0.5,radius=u.centerRadius.w
                if flash>0{
                    e.npSetRenderPipelineState(impact);bind();e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:4*96*6)
                    ring(0,1,radius*(1+0.14*(1-flash)),1.5+3*flash*flash,SIMD4(0.92,1,1,flash*0.85))
                }
                if fuel>0{
                    let r=u.upRing.w
                    ring(0,fuel,r,7,SIMD4(240/255,205/255,82/255,0.32*0.12))
                    ring(0,fuel,r,3.5,SIMD4(240/255,205/255,82/255,0.32*0.35))
                    ring(0,fuel,r,1.5,SIMD4(240/255,205/255,82/255,0.32*(burn ? 1:0.8)))
                    if burn{
                        ring(max(0,fuel-0.14/(2*Float.pi)),fuel,r,2.2,SIMD4(1,0.68,0.27,0.64*0.7))
                        e.npSetRenderPipelineState(sparks);bind();e.drawPrimitives(type:.point,vertexStart:0,vertexCount:14)
                    }
                }
            }
        }
    }
}
#endif
