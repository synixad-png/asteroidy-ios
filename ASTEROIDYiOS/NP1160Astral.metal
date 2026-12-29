#if NP1160_NATIVE_CORE
#include <metal_stdlib>
#include "NP1160TrophyBossLight.metalh"
using namespace metal;
struct AstralV{float4 position [[position]];float4 color;float flash;float3 eye;};
vertex AstralV np1160AstralVertex(uint id [[vertex_id]],const device float* verts [[buffer(0)]],
    constant float4x4 &vp [[buffer(1)]],const device float* data [[buffer(2)]],constant uint &row [[buffer(3)]],constant float4x4 &view [[buffer(4)]]){
    const device float* v=verts+id*19;const device float* p=data+16+row*44;
    float3 pos=float3(v[0],v[1],v[2]);
    for(int k=0;k<4;k++)pos+=float3(v[7+k*3],v[8+k*3],v[9+k*3])*p[20+k];
    float4x4 m=float4x4(float4(p[0],p[1],p[2],p[3]),float4(p[4],p[5],p[6],p[7]),
        float4(p[8],p[9],p[10],p[11]),float4(p[12],p[13],p[14],p[15]));
    AstralV o;float4 world=m*float4(pos,1);o.position=vp*world;o.eye=(view*world).xyz;o.color=float4(v[3],v[4],v[5],v[6])*
        float4(p[24],p[25],p[26],p[27])*float4(p[28],p[29],p[30],1);o.flash=data[2];return o;
}
fragment float4 np1160AstralFragment(AstralV v [[stage_in]],constant TrophyBossLights1160 &lights [[buffer(6)]]){
    // Source H55 unlit LINEAR vertex color and animated bind tint. sRGB
    // conversion after interpolation. Trophy lights disabled in combat.
    float3 linear=v.color.rgb;
    float3 srgb=mix(linear*12.92f,1.055f*pow(max(linear,float3(0)),float3(1.f/2.4f))-.055f,step(float3(.0031308f),linear));
    if(lights.enabled.x>0.f){float3 n=normalize(cross(dfdx(v.eye),-dfdy(v.eye)));srgb=srgb*.78f+trophyBossLight1160(v.eye,n,srgb,lights);}
    return float4(mix(clamp(srgb,0.f,1.f),float3(1),clamp(v.flash,0.f,.55f)),v.color.a);
}
#endif
