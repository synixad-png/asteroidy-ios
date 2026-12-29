#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct NP1160ProjectileOut {float4 position [[position]];float4 color;};
vertex NP1160ProjectileOut np1160ProjectileVertex(uint id [[vertex_id]],
    const device float *data [[buffer(0)]],constant float4x4 &vp [[buffer(1)]]){
    const device float *v=data+id*7;NP1160ProjectileOut o;
    o.position=vp*float4(v[0],v[1],v[2],1.0f);
    o.color=float4(v[3],v[4],v[5],v[6]);return o;
}
fragment float4 np1160ProjectileFragment(NP1160ProjectileOut in [[stage_in]]){return in.color;}
#endif
