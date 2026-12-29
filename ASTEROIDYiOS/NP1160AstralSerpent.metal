#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct AstralSerpentV {float4 position [[position]];float4 color;};
// Same native seven-float position/RGBA stream as generic additive vertices.
// Original Astral serpent is opaque unlit, with linear-to-sRGB conversion only.
fragment float4 np1160AstralSerpentFragment(AstralSerpentV v [[stage_in]]){
    float3 c=max(v.color.rgb,float3(0));
    float3 srgb=mix(c*12.92f,1.055f*pow(c,float3(1.f/2.4f))-.055f,step(float3(.0031308f),c));
    return float4(clamp(srgb,0.f,1.f),v.color.a);
}
#endif
