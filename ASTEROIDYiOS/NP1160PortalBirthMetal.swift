#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Source v897 birth precisely timed at the real planet-local portal frame.
/// Loads immutable C# authored meshes, not a second portal or a billboard.
final class NP1160PortalBirthMetal{
    enum Failure:Error{case metal,malformed}
    private struct U{
        var vp:simd_float4x4
        var originScale,rightAge,upHeight,normalMode,eyeLens,forwardPoint:SIMD4<Float>
    }
    private let ribbon,debris,spawn:MTLBuffer
    private let ribbonN,debrisN,spawnN:Int
    private let ribbonPipe,debrisPipe,spawnPipe:MTLRenderPipelineState
    private let readDepth,writeDepth:MTLDepthStencilState
    private(set) var rows=[Float]()
    init(device:MTLDevice,format:MTLPixelFormat)throws{
        func load(_ source:NP1160NativeAssets.Source,_ stride:Int,_ count:Int)throws->MTLBuffer{
            try NP1160NativeAssets.withBytes(source){r in
                guard r.count==stride*count*4,let p=r.baseAddress,
                      let b=device.makeBuffer(bytes:p,length:r.count,options:[])else{throw Failure.malformed}
                return b
            }
        }
        ribbonN=78*12*6;debrisN=128*4*3;spawnN=611
        ribbon=try load(.portalRibbon,10,ribbonN);debris=try load(.portalDebris,10,debrisN);spawn=try load(.portalSpawn,4,spawnN)
        let l=try device.makeDefaultLibrary(bundle:.main)
        func pipeline(_ vertex:String,_ fragment:String,_ additive:Bool)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=l.makeFunction(name:vertex);d.fragmentFunction=l.makeFunction(name:fragment)
            d.colorAttachments[0].pixelFormat=format;d.depthAttachmentPixelFormat = .depth32Float
            let a=d.colorAttachments[0]!;a.isBlendingEnabled=additive
            if additive{a.sourceRGBBlendFactor = .sourceAlpha;a.destinationRGBBlendFactor = .one}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        ribbonPipe=try pipeline("np1160PortalBirthVertex","np1160PortalBirthFragment",true)
        debrisPipe=try pipeline("np1160PortalBirthVertex","np1160PortalBirthFragment",false)
        spawnPipe=try pipeline("np1160PortalSpawnVertex","np1160PortalSpawnFragment",true)
        func depth(_ write:Bool)throws->MTLDepthStencilState{
            let d=MTLDepthStencilDescriptor();d.depthCompareFunction = .lessEqual;d.isDepthWriteEnabled=write
            guard let s=device.makeDepthStencilState(descriptor:d)else{throw Failure.metal};return s
        }
        readDepth=try depth(false);writeDepth=try depth(true)
    }
    func prepare(core:NP1160NativeSession)throws{
        rows.removeAll(keepingCapacity:true)
        try core.withPortalFrame{rows.append(contentsOf:$0)}
    }
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,height:Int){
        guard rows.count==24,rows[11]>=0,rows[11]<4.10 else{return}
        let origin=SIMD3(rows[0],rows[1],rows[2]),right=SIMD3(rows[4],rows[5],rows[6]),
            up=SIMD3(rows[8],rows[9],rows[10]),normal=SIMD3(rows[12],rows[13],rows[14])
        let worldEye=simd_inverse(matrices.view).columns.3,eye=SIMD3(worldEye.x,worldEye.y,worldEye.z)
        let f=simd_normalize(-SIMD3(matrices.view.columns.0.z,matrices.view.columns.1.z,matrices.view.columns.2.z))
        let scale=rows[3]/0.0345,delta=(eye-origin)/scale
        var u=U(vp:matrices.projection*matrices.view,originScale:SIMD4(origin.x,origin.y,origin.z,scale),
                rightAge:SIMD4(right.x,right.y,right.z,rows[11]),upHeight:SIMD4(up.x,up.y,up.z,Float(height)),
                normalMode:SIMD4(normal.x,normal.y,normal.z,0),
                eyeLens:SIMD4(simd_dot(delta,right),simd_dot(delta,up),simd_dot(delta,normal),2),
                forwardPoint:SIMD4(simd_dot(f,right),simd_dot(f,up),simd_dot(f,normal),64))
        e.setCullMode(.none)
        func bind(){e.setVertexBytes(&u,length:MemoryLayout<U>.stride,index:1)}
        // Original ordering: solid debris first, luminous inbound ribbons,
        // then the original 611 spawn points. No added particles.
        if rows[11]>=1.42{
            u.normalMode.w=1;e.npSetRenderPipelineState(debrisPipe);e.setDepthStencilState(writeDepth)
            e.setVertexBuffer(debris,offset:0,index:0);bind();e.setFragmentBytes(&u,length:MemoryLayout<U>.stride,index:1)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:debrisN)
        }
        if rows[11]<1.48{
            u.normalMode.w=0;e.npSetRenderPipelineState(ribbonPipe);e.setDepthStencilState(readDepth)
            e.setVertexBuffer(ribbon,offset:0,index:0);bind();e.setFragmentBytes(&u,length:MemoryLayout<U>.stride,index:1)
            e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:ribbonN)
        }
        e.npSetRenderPipelineState(spawnPipe);e.setDepthStencilState(readDepth);e.setVertexBuffer(spawn,offset:0,index:0);bind()
        e.drawPrimitives(type:.point,vertexStart:0,vertexCount:spawnN)
    }
}
#endif
