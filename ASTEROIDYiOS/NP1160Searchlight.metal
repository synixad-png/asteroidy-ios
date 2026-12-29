#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct SearchlightU{float4x4 vp;float4 data[4];};
struct SearchlightOut{float4 position [[position]];float4 color;};
vertex SearchlightOut np1160SearchlightVertex(uint id [[vertex_id]],constant SearchlightU& u [[buffer(0)]]){
    uint lamp=id/78u,k=id%78u;float3 origin=u.data[lamp*2u].xyz,dir=u.data[lamp*2u+1u].xyz;
    float3 side=normalize(cross(dir,normalize(origin))),up=normalize(cross(side,dir));
    if(k>=72u){
        const float2 q[6]={float2(1,0),float2(0,1),float2(-1,0),float2(1,0),float2(-1,0),float2(0,-1)};
        float2 p=q[k-72u];return {u.vp*float4(origin+(side*p.x+up*p.y)*.78f,1),float4(.94f,.98f,1,.98f)};
    }
    float3 w=k<36u?side:up;k%=36u;
    uint row=k/12u,col=(k/6u)%2u;const uint2 rc[6]={uint2(0,0),uint2(0,1),uint2(1,1),uint2(0,0),uint2(1,1),uint2(1,0)};
    uint2 offset=rc[k%6u];row+=offset.x;col+=offset.y;
    float t=float(row)/3.f,align=float(col)-1.f,alpha=(col==1u?1.f:0.f)*(row==0u?.22f:row==1u?.13f:row==2u?.07f:0.f);
    return {u.vp*float4(origin+dir*(96.f*t)+w*(align*(.24f+23.f*t)),1),float4(.70f,.88f,1,alpha)};
}
fragment float4 np1160SearchlightFragment(SearchlightOut in [[stage_in]]){return in.color;}
#endif
