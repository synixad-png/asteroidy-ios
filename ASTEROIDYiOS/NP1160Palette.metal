#include <metal_stdlib>
using namespace metal;
vertex float4 np1160PaletteVertex(uint id [[vertex_id]]) {
    constexpr float2 p[3]={float2(-1,-1),float2(3,-1),float2(-1,3)};
    return float4(p[id],0,1);
}
fragment float4 np1160PaletteFragment(constant float4& tint [[buffer(0)]]){return tint;}
