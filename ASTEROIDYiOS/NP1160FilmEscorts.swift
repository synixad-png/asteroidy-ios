#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Opening film only: same source baked player hulls plus blue plume, native
/// source packet supplies culling, scale, view pose, thrust and actual time.
final class NP1160FilmEscorts{
    private let craft:[SourceHomeVanguard431]
    init(device:MTLDevice,queue:MTLCommandQueue)throws{
        craft=try (0..<3).map{try SourceHomeVanguard431(device:device,shipType:$0,nativeSource:true,nativeQueue:queue,nativeFormat:.rgba16Float,cinematicOnly:true)}
    }
    static func projection(_ focal:Float)->simd_float4x4{
        // Source SetApproachProjection1059, GL->Metal clip z and target flip.
        simd_float4x4(columns:(SIMD4(2*focal/2.13333333,0,0,0),SIMD4(0,-2*focal,0,0),SIMD4(0,0,-1,-1),SIMD4(0,0,-0.125,0)))
    }
    func encode(_ e:MTLRenderCommandEncoder,_ frame:NP1160NativeSolarFilm.Frame)throws{
        let r=frame.rows,camera=Array(r[132..<141]),projection=Self.projection(frame.focal)
        let key=SIMD4<Float>(camera[0]*0.49+camera[3]*0.78+camera[6]*0.62,
                              camera[1]*0.49+camera[4]*0.78+camera[7]*0.62,
                              -(camera[2]*0.49+camera[5]*0.78+camera[8]*0.62),0)
        for i in 0..<3 where (frame.escortMask & (1<<i)) != 0{
            let p=252+i*24,scale=r[p+1]
            func col(_ j:Int)->SIMD4<Float>{let k=p+4+j*3;return SIMD4(r[k]*scale,r[k+1]*scale,-r[k+2]*scale,0)}
            let m=simd_float4x4(columns:(col(0),col(1),col(2),SIMD4(r[p+13],r[p+14],-r[p+15],1)))
            try craft[i].encodeSolarEscort(e,projection:projection,model:m,light:key,time:r[4],power:r[p+2])
        }
    }
}
#endif
