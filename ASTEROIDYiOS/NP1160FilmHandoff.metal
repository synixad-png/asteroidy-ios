#include <metal_stdlib>
using namespace metal;
struct NP1160FilmHandoffV{float4 position [[position]];float2 uv;};
vertex NP1160FilmHandoffV np1160FilmHandoffVertex(uint i [[vertex_id]]){
 float2 p=float2(i==1?2:0,i==2?2:0);
 return {float4(p*2-1,0,1),float2(p.x,1-p.y)};
}
// Source CompositeHandoff: old sky alpha 1-mix, standard src alpha blend.
fragment float4 np1160FilmHandoffFragment(NP1160FilmHandoffV in [[stage_in]],constant float& opacity [[buffer(0)]],texture2d<float> previous [[texture(0)]]){
 constexpr sampler s(address::clamp_to_edge,filter::linear);
 return float4(previous.sample(s,in.uv).rgb,opacity);
}
