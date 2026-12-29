#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Source HomeFlight291 beacon poles and 64-segment 3D rings, source
/// completed/unlocked tints, proper depth test. Not a screen-space overlay.
final class NP1160OrbitMarkersMetal {
    private let projectile:NP1160ProjectileMetal
    private var vertices=[Float]()
    private var last=[Float]()
    init(device:MTLDevice)throws{projectile=try NP1160ProjectileMetal(device:device)}
    func encode(_ e:MTLRenderCommandEncoder,rows:[Float],matrices:NP1160FrameMatrices,arena:CarbonisFXStreamingBuffers568)throws{
        guard rows.count==282,rows[0]>0 else{return}
        var colors=[Float]();for n in 0..<25{let i=32+10*n;colors.append(contentsOf:rows[i+6..<i+9])}
        if colors != last || vertices.isEmpty{
            last=colors;vertices.removeAll(keepingCapacity:true)
            for n in 0..<25{
                let i=32+n*10,p=SIMD3(rows[i],rows[i+1],rows[i+2]),bottom=SIMD3(rows[i+3],rows[i+4],rows[i+5])
                let normal=simd_normalize(p);var right=simd_cross(normal,SIMD3<Float>(0,1,0))
                if simd_length(right)<0.1{right=simd_cross(normal,SIMD3<Float>(1,0,0))}
                right=simd_normalize(right);let side=simd_normalize(simd_cross(normal,right)),r=rows[i+6],alpha=rows[i+8]
                let rgb:SIMD3<Float>=rows[i+7]==2 ? SIMD3(95,236,161):rows[i+7]==1 ? SIMD3(82,217,255):SIMD3(110,124,139)
                let c=rgb*(alpha/255)
                func vertex(_ x:SIMD3<Float>){vertices.append(contentsOf:[x.x,x.y,x.z,c.x,c.y,c.z,alpha])}
                vertex(bottom);vertex(p)
                for j in 0..<64{
                    let a=Float(j)*Float.pi/32,b=Float(j+1)*Float.pi/32
                    vertex(p+(right*cos(a)+side*sin(a))*r);vertex(p+(right*cos(b)+side*sin(b))*r)
                }
            }
        }
        guard let buffer=arena.upload(vertices,as:.orbitBeaconLines)else{throw NP1160ProjectileMetal.Failure.metal}
        var vp=matrices.projection*matrices.view
        e.npSetRenderPipelineState(projectile.pipeline);e.setDepthStencilState(projectile.depth);e.setCullMode(.none)
        e.setVertexBuffer(buffer,offset:0,index:0);e.setVertexBytes(&vp,length:64,index:1)
        e.drawPrimitives(type:.line,vertexStart:0,vertexCount:vertices.count/7)
    }
}
#endif
