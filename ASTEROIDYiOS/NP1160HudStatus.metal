#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct NP1160HudStatusV {float4 position [[position]];float4 tint;};
vertex NP1160HudStatusV np1160HudStatusVertex(uint id [[vertex_id]],device const float *data [[buffer(0)]],constant float2 &fit [[buffer(1)]]) {
    uint i=id*7;NP1160HudStatusV out;
    float2 xy=float2(data[i]/640.f-1.f,1.f-data[i+1]/360.f)*fit;
    out.position=float4(xy,0.5f-data[i+2]/4000.f,1.f);
    out.tint=float4(data[i+3],data[i+4],data[i+5],data[i+6]);return out;
}
fragment float4 np1160HudStatusFragment(NP1160HudStatusV in [[stage_in]]){return in.tint;}
vertex float4 np1160HudPulseVertex(uint id [[vertex_id]]) {
    return float4(id==1 ? 3.f:-1.f,id==2 ? 3.f:-1.f,0.f,1.f);
}
fragment float4 np1160HudPulseFragment(constant float4 &tint [[buffer(0)]]){return tint;}
struct NP1160WorldHUDTextV{float4 position [[position]];float2 uv;float4 tint;};
vertex NP1160WorldHUDTextV np1160WorldHUDTextVertex(uint id [[vertex_id]],device const float *data [[buffer(0)]],constant float2 &fit [[buffer(1)]]){
    uint i=id*8;NP1160WorldHUDTextV o;
    o.position=float4(float2(data[i]/640.f-1.f,1.f-data[i+1]/360.f)*fit,0.5f,1.f);
    o.uv=float2(data[i+2],data[i+3]);o.tint=float4(data[i+4],data[i+5],data[i+6],data[i+7]);return o;
}
fragment float4 np1160WorldHUDTextFragment(NP1160WorldHUDTextV in [[stage_in]],texture2d<float> atlas [[texture(0)]]){
    constexpr sampler samp(coord::normalized,address::clamp_to_edge,filter::linear);
    return float4(in.tint.rgb,in.tint.a*atlas.sample(samp,in.uv).a);
}
#endif
