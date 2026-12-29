#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct StartupDigitV1160{float4 position [[position]];float2 uv;};
vertex StartupDigitV1160 np1160StartupDigitVertex(uint id [[vertex_id]],constant float4* data [[buffer(0)]]){float4 a=data[id];return {float4(a.x/640.f-1.f,1.f-a.y/360.f,0.f,1.f),a.zw};}
fragment float4 np1160StartupDigitFragment(StartupDigitV1160 in [[stage_in]],texture2d<float> atlas [[texture(0)]]){constexpr sampler s(address::clamp_to_edge,filter::linear);float a=atlas.sample(s,in.uv).r;return float4(a);}
#endif

#if NP1160_NATIVE_CORE
struct StartupPromptV1160{float4 position [[position]];float2 uv;};
fragment float4 np1160StartupPromptFragment(StartupPromptV1160 in [[stage_in]],constant float& alpha [[buffer(0)]],texture2d<float> image [[texture(0)]]){constexpr sampler s(address::clamp_to_edge,filter::linear);return image.sample(s,float2(in.uv.x,1.f-in.uv.y))*alpha;}
#endif
