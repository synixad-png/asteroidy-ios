#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Authored Guardian mesh from the shared PC source and the actual Crab hull.
/// No new simulation, all transforms come directly from source CoreSession.
final class NP1160SpecialMetal{
    enum Failure:Error{case metal,malformed}
    private struct Uniforms{var view,projection,model,shadow:simd_float4x4;var sunRadius,clockKind:SIMD4<Float>}
    private let guardian,crab:MTLBuffer
    private let guardianCount,crabCount:Int
    private let body,rotors:MTLRenderPipelineState
    private let reflectedBody,reflectedRotors:MTLRenderPipelineState?
    private let depth:MTLDepthStencilState
    private var rows=[Float]()
    init(device:MTLDevice,format:MTLPixelFormat,reflection:Bool)throws{
        func load(_ source:NP1160NativeAssets.Source,_ stride:Int)throws->(MTLBuffer,Int){
            try NP1160NativeAssets.withBytes(source){bytes in
                guard bytes.count>0,bytes.count%(stride*4*3)==0,
                      let address=bytes.baseAddress,
                      let b=device.makeBuffer(bytes:address,length:bytes.count,options:[]) else{throw Failure.malformed}
                return(b,bytes.count/(stride*4))
            }
        }
        let g=try load(.guardianMesh,10),c=try load(.crabHull,7)
        guardian=g.0;guardianCount=g.1;crab=c.0;crabCount=c.1
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ reflected:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=l.makeFunction(name:vertex);d.fragmentFunction=l.makeFunction(name:"np1160SpecialFragment")
            d.colorAttachments[0].pixelFormat=reflected ? .bgra8Unorm:format
            d.depthAttachmentPixelFormat=reflected ? .depth32Float_stencil8:.depth32Float
            if reflected{d.stencilAttachmentPixelFormat = .depth32Float_stencil8}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        body=try pipeline("np1160SpecialBodyVertex",false)
        rotors=try pipeline("np1160GuardianRotorVertex",false)
        reflectedBody=reflection ? try pipeline("np1160SpecialBodyVertex",true):nil
        reflectedRotors=reflection ? try pipeline("np1160GuardianRotorVertex",true):nil
        let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:d)else{throw Failure.metal};depth=state
    }
    func prepare(core:NP1160NativeSession)throws{
        rows.removeAll(keepingCapacity:true)
        try core.withSpecialFrame{rows.append(contentsOf:$0)}
    }
    static func matrix(_ r:UnsafeBufferPointer<Float>,_ i:Int)->simd_float4x4{
        func v(_ j:Int)->SIMD4<Float>{SIMD4(r[i+j],r[i+j+1],r[i+j+2],r[i+j+3])}
        return simd_float4x4(columns:(v(0),v(4),v(8),v(12)))
    }
    func encode(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                shadowMap:MTLTexture,shadowMatrix:simd_float4x4,pane:NP1160MirrorPlanarMetal.ViewPlan?=nil,
                reflectedDepth:MTLDepthStencilState?=nil,crabOnly:Bool=false){
        rows.withUnsafeBufferPointer{r in
            for i in stride(from:0,to:r.count,by:20){
                let isCrab=r[i+16]==2
                guard isCrab==crabOnly else{continue}
                let model=Self.matrix(r,i),p=model.columns.3
                if let pane{
                    // Source plasma pass (Crab hazards) excluded from mirror capture.
                    guard !isCrab,pane.visible(SIMD3(p.x,p.y,p.z),radius:11*frame.world_scale)else{continue}
                }
                var u=Uniforms(view:matrices.view,projection:matrices.projection,model:model,shadow:shadowMatrix,
                    sunRadius:SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,frame.shell_radius-15),
                    clockKind:SIMD4(r[i+19],r[i+16],0,0))
                e.setDepthStencilState(reflectedDepth ?? depth);e.setCullMode(.none)
                e.npSetRenderPipelineState(pane != nil ? (reflectedBody ?? body):body)
                e.setVertexBuffer(isCrab ? crab:guardian,offset:0,index:0)
                e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
                e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
                e.setFragmentTexture(shadowMap,index:0)
                e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:isCrab ? crabCount:guardianCount)
                if !isCrab{
                    e.npSetRenderPipelineState(pane != nil ? (reflectedRotors ?? rotors):rotors)
                    e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:72)
                }
            }
        }
    }
}
#endif
