
#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct FinaleScreenV1160{float4 position [[position]];float2 uv;};
constexpr sampler finaleClamp1160(address::clamp_to_edge,filter::linear);
vertex FinaleScreenV1160 np1160FinaleScreen(uint id [[vertex_id]]){float2 p=float2(float((id<<1)&2),float(id&2));return {float4(p*2.f-1.f,0.f,1.f),p};}
fragment float4 np1160FinaleOverlay(FinaleScreenV1160 in [[stage_in]],constant uint& selection [[buffer(0)]],texture2d<float> atlas [[texture(0)]]){
    float2 p=float2(in.uv.x,1.f-in.uv.y)*float2(1280.f,720.f);
    float y=0.f;
    if(p.y>=64.f&&p.y<192.f)y=(p.y-64.f)*2.f;
    else if(p.y>=640.f&&p.y<704.f)y=256.f+float(selection)*128.f+(p.y-640.f)*2.f;
    else discard_fragment();
    return atlas.sample(finaleClamp1160,float2(p.x*2.f,y)/float2(2560.f,512.f));
}
fragment float4 np1160FinalePresent(FinaleScreenV1160 in [[stage_in]],constant float& fade [[buffer(0)]],texture2d<float> scene [[texture(0)]]){
    return float4(scene.sample(finaleClamp1160,float2(in.uv.x,1.f-in.uv.y)).rgb*(1.f-fade),1.f);
}
#endif
