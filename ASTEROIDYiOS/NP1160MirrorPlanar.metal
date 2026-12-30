#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
vertex float4 np1160MirrorMaskVertex(uint id [[vertex_id]],const device float *data [[buffer(0)]],
    constant float4x4 &vp [[buffer(1)]],constant float &scale [[buffer(2)]]){
    const device float *v=data+id*3;
    return vp*float4(float3(v[0],v[1],v[2])*scale,1.0f);
}
// Rasterize every pixel with far depth; color and stencil writes are disabled.
vertex float4 np1160MirrorResetVertex(uint id [[vertex_id]]){
    const float2 xy[3]={float2(-1,-1),float2(3,-1),float2(-1,3)};
    return float4(xy[id],1,1);
}
fragment float4 np1160MirrorMaskFragment(){return float4(0);}
#endif

