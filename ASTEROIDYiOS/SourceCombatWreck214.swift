import Foundation
import MetalKit
import simd
#if NP1160_NATIVE_CORE
import NP1160Core
#endif

/// Exact position and camera anchoring of Windows v568
/// GpuSphere67.DrawCombatResearchWreck214; uses generated original
/// DrawDetailedResearchWreck211 instead of an unrelated ship model.
/// Not a new gameplay actor, does not alter collision/mission state.
final class SourceCombatWreck214 {
    enum SourceError:Error { case resources, geometry }
    private let triangles:MTLBuffer
    private let lines:MTLBuffer
    private let triangleCount:Int
    private let lineCount:Int
    private let trianglePipeline:MTLRenderPipelineState
    private let linePipeline:MTLRenderPipelineState
    private let depth:MTLDepthStencilState

    private struct Uniforms {
        var mvp:simd_float4x4
        var model:simd_float4x4
        var sunAndTime:SIMD4<Float>
    }

    init(device:MTLDevice,sector:Int,format:MTLPixelFormat = .bgra8Unorm,orbit:Bool=false) throws {
        let geometry=orbit ? ResearchWreckGeometry214.makeOrbitHome602():ResearchWreckGeometry214.make(sector:sector)
        // Original GpuIntro41 WreckTriangles222 has 131072 vertices,
        // WreckLines222 32768 vertices at most per batch.
        guard geometry.triangleCount>0,geometry.lineCount>0,
              geometry.triangleCount<131072,
              geometry.lineCount<32768,
              geometry.triangleCount%3==0,
              geometry.lineCount%2==0 else {throw SourceError.geometry}
        triangleCount=geometry.triangleCount
        lineCount=geometry.lineCount
        guard let t=geometry.triangles.withUnsafeBytes({ raw in
                    raw.baseAddress.flatMap {
                        device.makeBuffer(bytes:$0,length:raw.count,options:[])
                    }
                }),
              let l=geometry.lines.withUnsafeBytes({ raw in
                    raw.baseAddress.flatMap {
                        device.makeBuffer(bytes:$0,length:raw.count,options:[])
                    }
                }) else {throw SourceError.resources}
        triangles=t
        lines=l
        let lib=try device.makeDefaultLibrary(bundle:.main)
        func make(_ vertex:String,_ fragment:String)
            throws -> MTLRenderPipelineState {
            guard let v=lib.makeFunction(name:vertex),
                  let f=lib.makeFunction(name:fragment)
            else {throw SourceError.resources}
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=v
            d.fragmentFunction=f
            d.colorAttachments[0].pixelFormat = format
            d.depthAttachmentPixelFormat = .depth32Float
            // Original DrawCombatResearchWreck214 disables blending.
            d.colorAttachments[0].isBlendingEnabled=false
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        trianglePipeline=try make("combatWreckTriangleVertex214",
                                  "combatWreckTriangleFragment214")
        linePipeline=try make("combatWreckLineVertex214",
                              "combatWreckLineFragment214")
        let ds=MTLDepthStencilDescriptor()
        ds.depthCompareFunction = .lessEqual
        ds.isDepthWriteEnabled=true
        guard let state=device.makeDepthStencilState(descriptor:ds)
        else {throw SourceError.resources}
        depth=state
    }

    private static func translate(_ p:SIMD3<Float>)->simd_float4x4 {
        var m=matrix_identity_float4x4
        m.columns.3=SIMD4(p.x,p.y,p.z,1)
        return m
    }
    private static func rotateZ(_ degrees:Float)->simd_float4x4 {
        let a=degrees*Float.pi/180,c=cos(a),s=sin(a)
        return simd_float4x4(columns:(
            SIMD4(c,s,0,0),SIMD4(-s,c,0,0),
            SIMD4(0,0,1,0),SIMD4(0,0,0,1)))
    }
    private static func rotateY(_ degrees:Float)->simd_float4x4 {
        let a=degrees*Float.pi/180,c=cos(a),s=sin(a)
        return simd_float4x4(columns:(
            SIMD4(c,0,-s,0),SIMD4(0,1,0,0),
            SIMD4(s,0,c,0),SIMD4(0,0,0,1)))
    }
    private static func rotateX(_ degrees:Float)->simd_float4x4 {
        let a=degrees*Float.pi/180,c=cos(a),s=sin(a)
        return simd_float4x4(columns:(
            SIMD4(1,0,0,0),SIMD4(0,c,s,0),
            SIMD4(0,-s,c,0),SIMD4(0,0,0,1)))
    }

    func draw(encoder:MTLRenderCommandEncoder,
              camera:SphereCamera67,vp:simd_float4x4,
              time:Float,sourceSun:SIMD4<Float>) {
        let basis=SphereCameraView556(camera:camera)
        typealias V=SphereVector3
        // GpuSphere67.cs:387: exact celestial orientation of ringed
        // gas giant, independent of camera focus.
        let ringSky221=V(x:-0.7,y:0.22,z:-0.68).normalized
        let ringDepth = -V.dot(basis.back,ringSky221*900)
        // Source SkyProject55 returns false for depth <= 0.4.
        if ringDepth<=0.4 {return}
        let inv=1/SphereCameraView556.originalPlanetOuterRadius
        // GpuSphere67.cs:392: Eye+SkyDirection*900+Right*80+Up*52
        let origin=basis.eye + ringSky221*(900*inv) +
                   basis.right*(80*inv) + basis.up*(52*inv)
        let delta=(origin-basis.eye) / inv
        let eyeDepth = -V.dot(basis.back,delta)
        if eyeDepth<=0.4 {return}
        let sx:Float=640+V.dot(basis.right,delta)*720/max(0.01,eyeDepth)
        let sy:Float=360-V.dot(basis.up,delta)*720/max(0.01,eyeDepth)
        // DrawCombatResearchWreck214: original screen-space gate.
        if sx < -150 || sx > 1430 || sy < -110 || sy > 830 {return}
        let toCamera=V.cross(basis.right,basis.up).normalized
        let frame=simd_float4x4(columns:(
            SIMD4(basis.right.x,basis.right.y,basis.right.z,0),
            SIMD4(basis.up.x,basis.up.y,basis.up.z,0),
            SIMD4(toCamera.x,toCamera.y,toCamera.z,0),
            SIMD4(0,0,0,1)))
        // Same matrix product as OpenGL column-vector stack:
        // T(pos) * basis * Rz(-11) * Ry(24) * Rx(26) * Scale(2.20)
        let size=2.20*inv
        let scale=simd_float4x4(diagonal:SIMD4<Float>(size,size,size,1))
        let transform=Self.translate(SIMD3(origin.x,origin.y,origin.z))
            * frame * Self.rotateZ(-11) * Self.rotateY(24)
            * Self.rotateX(26) * scale
        encode(encoder,transform:transform,vp:vp,time:time,sourceSun:sourceSun)
    }
#if NP1160_NATIVE_CORE
    /// Actual NP1160 world units (legacy port used normalized radius).
    /// Same deterministic 112-debris mesh, source camera-relative placement.
    func drawOrbit(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices,position:SIMD3<Float>,scale:Float){
        let t=Self.translate(position)*Self.rotateY(31)*Self.rotateZ(-9)*simd_float4x4(diagonal:SIMD4(scale,scale,scale,1))
        encode(e,transform:t,vp:matrices.projection*matrices.view,time:frame.clock,sourceSun:SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0))
    }
    func drawNative(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices){
        let view=matrices.view
        let right=simd_normalize(SIMD3(view.columns.0.x,view.columns.1.x,view.columns.2.x))
        let up=simd_normalize(SIMD3(view.columns.0.y,view.columns.1.y,view.columns.2.y))
        let back=simd_normalize(SIMD3(view.columns.0.z,view.columns.1.z,view.columns.2.z))
        let direction=simd_normalize(SIMD3<Float>(-0.7,0.22,-0.68))
        guard -simd_dot(back,direction*900)>0.4 else{return}
        let camera=simd_inverse(view).columns.3,eye=SIMD3(camera.x,camera.y,camera.z)
        let distant:SIMD3<Float>=eye+direction*Float(900)
        let horizontal:SIMD3<Float>=right*Float(80)
        let vertical:SIMD3<Float>=up*Float(52)
        let origin:SIMD3<Float>=distant+horizontal+vertical
        let pos=view*SIMD4(origin.x,origin.y,origin.z,1),depth = -pos.z
        guard depth>0.4 else{return}
        let sx=640+pos.x*720/max(0.01,depth),sy=360-pos.y*720/max(0.01,depth)
        guard sx>=(-150),sx<=1430,sy>=(-110),sy<=830 else{return}
        let toward=simd_normalize(simd_cross(right,up))
        let basis=simd_float4x4(columns:(SIMD4(right.x,right.y,right.z,0),SIMD4(up.x,up.y,up.z,0),SIMD4(toward.x,toward.y,toward.z,0),SIMD4(0,0,0,1)))
        let transform=Self.translate(origin)*basis*Self.rotateZ(-11)*Self.rotateY(24)*Self.rotateX(26)*simd_float4x4(diagonal:SIMD4(2.2,2.2,2.2,1))
        encode(e,transform:transform,vp:matrices.projection*view,time:frame.clock,sourceSun:SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0))
    }
#endif
    private func encode(_ encoder:MTLRenderCommandEncoder,transform:simd_float4x4,vp:simd_float4x4,time:Float,sourceSun:SIMD4<Float>){
        var u=Uniforms(mvp:vp*transform,model:transform,
                       sunAndTime:SIMD4(sourceSun.x,sourceSun.y,
                                       sourceSun.z,time))
        encoder.setCullMode(.none)
        encoder.setDepthStencilState(depth)
        encoder.npSetRenderPipelineState(trianglePipeline)
        encoder.setVertexBuffer(triangles,offset:0,index:0)
        encoder.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        encoder.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        encoder.drawPrimitives(type:.triangle,vertexStart:0,
                               vertexCount:triangleCount)
        encoder.npSetRenderPipelineState(linePipeline)
        encoder.setVertexBuffer(lines,offset:0,index:0)
        encoder.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        encoder.drawPrimitives(type:.line,vertexStart:0,
                               vertexCount:lineCount)
    }
}
