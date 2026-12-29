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
#endif
