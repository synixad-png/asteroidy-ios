#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct DepthSpriteRaster1160 {float4 position [[position]];float4 tint;float2 uv;};
vertex DepthSpriteRaster1160 np1160DepthSpriteVertex(uint id [[vertex_id]],const device float* data [[buffer(0)]],constant float4x4 &vp [[buffer(1)]]){
 const device float* a=data+id*9;DepthSpriteRaster1160 o;
 o.position=vp*float4(a[0],a[1],a[2],1);o.tint=float4(a[3],a[4],a[5],a[6]);o.uv=float2(a[7],a[8]);return o;
}
fragment float4 np1160DepthSpriteFragment(DepthSpriteRaster1160 in [[stage_in]],texture2d<float> radial [[texture(0)]]){
 constexpr sampler s(coord::normalized,address::clamp_to_edge,filter::linear);
 return in.tint*radial.sample(s,in.uv).r;
}
#endif
