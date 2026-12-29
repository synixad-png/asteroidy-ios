#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import MetalKit
import simd
import NP1160Core

/// Original AETHER source geometry: 1280 triangular lattice faces, 66 orbit
/// crystals and four interrupted arc rings. Combat crystals share the same
/// exact 80-triangle shape slices, not duplicate geometry.
final class NP1160AetherMetal {
    enum Failure:Error {case malformed,metal}
    private struct Uniforms{
        var view,projection,shadowProjection,model:simd_float4x4
        var sun,rootProgress,settings:SIMD4<Float>
    }
    private let terrain,crystals,arcs:MTLBuffer
    private let solid,fringe,combatSolid,combatFringe,shadowPipeline:MTLRenderPipelineState
    private let depth,noDepth:MTLDepthStencilState
    init(device:MTLDevice,format:MTLPixelFormat = .bgra8Unorm)throws{
        func asset(_ source:NP1160NativeAssets.Source,count:Int,hash:String)throws->MTLBuffer{
            try NP1160NativeAssets.withData(source){data in
                guard data.count==count,SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined()==hash,
                    let b=data.withUnsafeBytes({device.makeBuffer(bytes:$0.baseAddress!,length:$0.count,options:[])}) else{throw Failure.malformed}
                return b
            }
        }
        terrain=try asset(.aetherTerrain,count:138240,hash:"5c848970347b08f04cf16c28be7a9188f2872c25a8776fc6177b370fddd0c565")
        crystals=try asset(.aetherCrystals,count:570240,hash:"f89337cdbbd008b99e8272ccaf0a96158f974fec715a0c21b1840932306077f8")
        arcs=try asset(.aetherArcs,count:29952,hash:"1e8d636a0a32a00c6a5464b133db28b72ef797a76b0c04fbae69e82ee7b17001")
        let library=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ fragment:String?,_ additive:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=library.makeFunction(name:vertex)
            if let fragment{d.fragmentFunction=library.makeFunction(name:fragment);d.colorAttachments[0].pixelFormat = format}
            guard d.vertexFunction != nil,fragment==nil || d.fragmentFunction != nil else{throw Failure.metal}
            d.depthAttachmentPixelFormat = .depth32Float
            if additive{
                d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
                d.colorAttachments[0].destinationRGBBlendFactor = .one
                d.colorAttachments[0].sourceAlphaBlendFactor = .one;d.colorAttachments[0].destinationAlphaBlendFactor = .one
            }
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        solid=try pipeline("np1160AetherVertex","np1160AetherFragment",false)
        fringe=try pipeline("np1160AetherVertex","np1160AetherFragment",true)
        combatSolid=try pipeline("np1160CombatCrystalVertex","np1160CombatCrystalFragment",false)
        combatFringe=try pipeline("np1160CombatCrystalVertex","np1160CombatCrystalFragment",true)
        shadowPipeline=try pipeline("np1160CombatCrystalShadow",nil,false)
        func ds(_ write:Bool)throws->MTLDepthStencilState{
            let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled=write
            guard let s=device.makeDepthStencilState(descriptor:d) else{throw Failure.metal};return s
        }
        depth=try ds(true);noDepth=try ds(false)
    }
    private func uniforms(frame:NPRenderFrame,matrices:NP1160FrameMatrices,shadow:NP1160HomeTerrainMetal.Shadow,
                          kind:Float,pass:Float,model:simd_float4x4)->Uniforms{
        let sun=matrices.view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0)
        // Final boss SDF is separate, not claimed by this lattice renderer.
        return Uniforms(view:matrices.view,projection:matrices.projection,shadowProjection:shadow.viewProjection,model:model,
                        sun:sun,rootProgress:SIMD4(1,0,0,0),settings:SIMD4(frame.clock,kind,pass,0.74))
    }
    func encode(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,shadow:NP1160HomeTerrainMetal.Shadow,skipSurface:Bool=false,filmModel:simd_float4x4?=nil,omitOrbit:Bool=false,relayLight:NP1160RelayLight=NP1160RelayLight(),burrowCut:NP1160BurrowCut=NP1160BurrowCut(),portalCut:NP1160PortalCut=NP1160PortalCut()){
        relayLight.bind(e);burrowCut.bind(e);portalCut.bind(e)
        let s=(frame.shell_radius-15)/1.066
        let model=filmModel ?? simd_float4x4(diagonal:SIMD4(s,s,s,1))
        var dummy=SIMD4<Float>.zero;e.setVertexBytes(&dummy,length:16,index:3)
        e.setCullMode(.none);e.setFragmentTexture(shadow.map,index:5)
        for pass:Int in [0,1]{
            e.npSetRenderPipelineState(pass==0 ? solid:fringe);e.setDepthStencilState(pass==0 ? depth:noDepth)
            for (kind,b) in [(0,terrain),(1,crystals)]{
                if skipSurface && kind==0 || omitOrbit && kind==1{continue}
                var u=uniforms(frame:frame,matrices:matrices,shadow:shadow,kind:Float(kind),pass:Float(pass),model:model)
                e.setVertexBuffer(b,offset:0,index:0)
                e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
                e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:b.length/36)
            }
        }
        var u=uniforms(frame:frame,matrices:matrices,shadow:shadow,kind:2,pass:1,model:model)
        e.setVertexBuffer(arcs,offset:0,index:0)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.drawPrimitives(type:.line,vertexStart:0,vertexCount:arcs.length/36)
    }
    func sky(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,rotation:simd_float4x4,shadow:NP1160HomeTerrainMetal.Shadow){
        NP1160RelayLight().bind(e);NP1160BurrowCut().bind(e);NP1160PortalCut().bind(e)
        var dummy=SIMD4<Float>.zero;e.setVertexBytes(&dummy,length:16,index:3)
        let s:Float=144.19674/1.066
        let model=rotation*simd_float4x4(diagonal:SIMD4(s,s,s,1))
        e.setCullMode(.none);e.setFragmentTexture(shadow.map,index:5)
        for pass in 0...1{
            e.npSetRenderPipelineState(pass==0 ? solid:fringe);e.setDepthStencilState(pass==0 ? depth:noDepth)
            var u=uniforms(frame:frame,matrices:matrices,shadow:shadow,kind:0,pass:Float(pass),model:model)
            u.rootProgress.w = -1 // Sky source draws without the foreground film shader.
            e.setVertexBuffer(terrain,offset:0,index:0)
            e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:terrain.length/36)
        }
    }
    // AMIGA uses original AETHER decorative orbit fallback, not destructible
    // crystal actors or the AETHER planetary lattice.
    func amigaOrbit(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,shadow:NP1160HomeTerrainMetal.Shadow){
        NP1160RelayLight().bind(e);NP1160BurrowCut().bind(e);NP1160PortalCut().bind(e)
        var dummy=SIMD4<Float>.zero;e.setVertexBytes(&dummy,length:16,index:3)
        let s=(frame.shell_radius-15)/1.00200009
        let model=simd_float4x4(diagonal:SIMD4(s,s,s,1))
        e.setCullMode(.none);e.setFragmentTexture(shadow.map,index:5)
        for pass in 0...1{
            e.npSetRenderPipelineState(pass==0 ? solid:fringe);e.setDepthStencilState(pass==0 ? depth:noDepth)
            var u=uniforms(frame:frame,matrices:matrices,shadow:shadow,kind:1,pass:Float(pass),model:model)
            e.setVertexBuffer(crystals,offset:0,index:0)
            e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:crystals.length/36)
        }
    }
    func filmOrbit(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,shadow:NP1160HomeTerrainMetal.Shadow,positions:[SIMD4<Float>]){
        guard !positions.isEmpty else{return}
        NP1160RelayLight().bind(e);NP1160BurrowCut().bind(e);NP1160PortalCut().bind(e)
        var model=matrix_identity_float4x4;model.columns.3=SIMD4(0,0,-94.5,1)
        e.setCullMode(.none);e.setFragmentTexture(shadow.map,index:5)
        for pass in 0...1{
            e.npSetRenderPipelineState(pass==0 ? solid:fringe);e.setDepthStencilState(pass==0 ? depth:noDepth)
            var u=uniforms(frame:frame,matrices:matrices,shadow:shadow,kind:1,pass:Float(pass),model:model);u.rootProgress.y=1
            e.setVertexBuffer(crystals,offset:0,index:0)
            e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
            for start in stride(from:0,to:positions.count,by:66){
                let count=min(66,positions.count-start),slice=Array(positions[start..<start+count])
                slice.withUnsafeBufferPointer{raw in e.setVertexBytes(raw.baseAddress!,length:count*16,index:3)}
                e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:count*240)
            }
        }
    }
    func combat(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,shadow:NP1160HomeTerrainMetal.Shadow,
                instances:MTLBuffer,offset:Int,count:Int,variant:Int,tunnel:Bool=false){
        guard count>0,(0..<80).contains(variant) else{return}
        let id=variant%66
        e.setCullMode(tunnel ? .none:.back);e.setFrontFacing(.counterClockwise)
        e.setVertexBuffer(crystals,offset:id*240*36,index:0);e.setVertexBuffer(instances,offset:offset,index:2)
        for pass in 0...1{
            var u=uniforms(frame:frame,matrices:matrices,shadow:shadow,kind:Float(id),pass:Float(pass),model:matrix_identity_float4x4)
            e.npSetRenderPipelineState(pass==0 ? combatSolid:combatFringe);e.setDepthStencilState(pass==0 ? depth:noDepth)
            e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1);e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:240,instanceCount:count)
        }
        e.setCullMode(.none)
    }
    func combatShadow(_ e:MTLRenderCommandEncoder,vp:simd_float4x4,instances:MTLBuffer,offset:Int,count:Int,variant:Int){
        guard count>0,(0..<80).contains(variant) else{return}
        var m=vp
        e.npSetRenderPipelineState(shadowPipeline)
        e.setVertexBuffer(crystals,offset:variant%66*240*36,index:0);e.setVertexBytes(&m,length:64,index:1);e.setVertexBuffer(instances,offset:offset,index:2)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:240,instanceCount:count)
    }
}
#endif
