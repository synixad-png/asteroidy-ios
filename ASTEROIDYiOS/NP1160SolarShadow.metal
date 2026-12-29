#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
#include "NP1160MorphVertex.metalh"
struct NP1160ShadowFrame {float4x4 vp,node;};
struct NP1160StaticShadowFrame {float4x4 vp,node;float4 morph0,morph1;};
vertex float4 np1160StaticShadowVertex(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *v [[buffer(0)]],constant NP1160StaticShadowFrame &f [[buffer(1)]],
    const device float4x4 *model [[buffer(2)]],const device float *delta [[buffer(4)]]) {
    const device float *a=v+id*8;float3 p=float3(a[0],a[1],a[2]),normal=float3(a[3],a[4],a[5]);
    np1160Morph(id,f.morph0,f.morph1,delta,p,normal);
    return f.vp*model[instance]*f.node*float4(p,1.0f);
}
vertex float4 np1160HullShadowVertex(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *v [[buffer(0)]],constant NP1160ShadowFrame &f [[buffer(1)]],
    const device float4x4 *model [[buffer(2)]]) {
    const device float *p=v+id*12;return f.vp*model[instance]*f.node*float4(p[0],p[1],p[2],1.0f);
}
#endif
