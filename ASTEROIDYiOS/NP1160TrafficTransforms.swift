#if NP1160_NATIVE_CORE
import simd
/// Single source traffic transform composition for both the orbit and combat.
enum NP1160TrafficTransforms {
    static func make(rows q:[Float],scale:Float,stationBound:Float)->[simd_float4x4]{
        func translation(_ x:Float,_ y:Float,_ z:Float)->simd_float4x4{
            var m=matrix_identity_float4x4;m.columns.3=SIMD4(x,y,z,1);return m
        }
        func rotation(_ degrees:Float,_ axis:SIMD3<Float>)->simd_float4x4{
            simd_float4x4(simd_quatf(angle:degrees*Float.pi/180,axis:axis))
        }
        func size(_ v:Float)->simd_float4x4{simd_float4x4(diagonal:SIMD4(v,v,v,1))}
        let X=SIMD3<Float>(1,0,0),Y=SIMD3<Float>(0,1,0),Z=SIMD3<Float>(0,0,1),base=size(scale)
        let cargoM=base*translation(q[0],q[1],q[2])*rotation(q[3],Y)*rotation(q[5],Z)*size(q[4])
        let carrierM=base*translation(q[6],q[7],q[8])*rotation(q[9],Y)*rotation(q[11],Z)*rotation(q[12],X)*size(q[10])*translation(0,q[13],0)
        let stationM=base*translation(q[14],q[15],q[16])*rotation(q[18],X)*rotation(q[19],Y)*size(q[17]/stationBound)
        return [cargoM,carrierM,stationM]
    }
}
#endif
