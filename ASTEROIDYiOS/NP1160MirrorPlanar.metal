#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
vertex float4 np1160MirrorMaskVertex(uint id [[vertex_id]],const device float *data [[buffer(0)]],
    constant float4x4 &vp [[buffer(1)]],constant float &scale [[buffer(2)]]){
    const device float *v=data+id*3;
    return vp*float4(float3(v[0],v[1],v[2])*scale,1.0f);
}
fragment float4 np1160MirrorMaskFragment(){return float4(0);}
#endif
