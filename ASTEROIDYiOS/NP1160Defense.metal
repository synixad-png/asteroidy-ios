#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct DefenseU{float4x4 vp;float4 centerRadius;float4x4 rotation;float4 localViewPanel,rightDistance,upRing,towardTime,tintStrength,flashFuelBurnPilot,resPass;};
struct DefenseOut{float4 position [[position]];float4 color;};
struct DefensePointOut{float4 position [[position]];float4 color;float size [[point_size]];};
constant float3 defenseWhite=float3(.92f,1,1);
constant float3 defenseGold=float3(240.f/255.f,205.f/255.f,82.f/255.f);
inline DefenseOut defenseHidden(){return {float4(2,2,2,1),float4(0)};}
inline float3 defenseWorld(float3 p,constant DefenseU& u){return u.centerRadius.xyz+(u.rotation*float4(p,0)).xyz*u.centerRadius.w;}
inline float4 defenseClip(float3 p,constant DefenseU& u){return u.vp*float4(p,1);}
inline float defenseStrength(float d,constant DefenseU& u){return (d>=0.f?1.f:.13f)*clamp(.48f*u.tintStrength.w+u.flashFuelBurnPilot.x*.8f,0.f,1.f);}
inline bool defensePanelInPass(float d,constant DefenseU& u){return (d>=0.f)==(u.resPass.z>.5f);}
vertex DefenseOut np1160DefenseFillVertex(uint id [[vertex_id]],device const float *data [[buffer(0)]],constant DefenseU& u [[buffer(1)]]){
    const device float* e=data+(id/3u)*9u;float3 c=float3(e[0],e[1],e[2]);
    float d=dot(c,u.localViewPanel.xyz);if(!defensePanelInPass(d,u))return defenseHidden();
    uint at=(id%3u)*3u;float3 p=float3(e[at],e[at+1],e[at+2]);
    float strength=defenseStrength(d,u),rim=1.f-abs(d),flash=u.flashFuelBurnPilot.x;
    float alpha=strength*(.07f+.10f*rim+flash*.35f)+(d>=0.f?1.f:.13f)*.26f*u.tintStrength.w*.35f*rim*rim;
    return {defenseClip(defenseWorld(p,u),u),float4(flash>.5f?defenseWhite:u.tintStrength.xyz,clamp(alpha,0.f,1.f))};
}
// Metal line widths are fixed. Expand the authored pixel widths to
// depth-preserving triangles without changing either 3D endpoint.
inline DefenseOut defenseLine(uint local,float4 a,float4 b,float width,float4 tint,float2 resolution){
    if(a.w<=.001f || b.w<=.001f)return defenseHidden();
    float2 delta=(b.xy/b.w-a.xy/a.w)*resolution;
    float2 perpendicular=normalize(float2(-delta.y,delta.x)+float2(.00001f,0))*width/resolution;
    const uint2 map[6]={uint2(0,0),uint2(0,1),uint2(1,1),uint2(0,0),uint2(1,1),uint2(1,0)};
    uint2 q=map[local];float4 p=q.x==0u?a:b;
    p.xy+=perpendicular*(q.y==0u?-1.f:1.f)*p.w;
    return {p,tint};
}
vertex DefenseOut np1160DefenseEdgeVertex(uint id [[vertex_id]],device const float *data [[buffer(0)]],constant DefenseU& u [[buffer(1)]]){
    const device float* e=data+(id/6u)*9u;float3 c=float3(e[0],e[1],e[2]);
    float d=dot(c,u.localViewPanel.xyz);if(!defensePanelInPass(d,u))return defenseHidden();
    float edge=.45f+.35f*(1.f-abs(d)),white=d>=0.f?.14f+u.flashFuelBurnPilot.x*.5f:0.f;
    float3 tint=(u.tintStrength.xyz*edge+defenseWhite*white)/(edge+white);
    float alpha=clamp(defenseStrength(d,u)*(edge+white),0.f,1.f);
    float4 a=defenseClip(defenseWorld(float3(e[3],e[4],e[5]),u),u),b=defenseClip(defenseWorld(float3(e[6],e[7],e[8]),u),u);
    return defenseLine(id%6u,a,b,d>=0.f?1.25f:.65f,float4(tint,alpha),u.resPass.xy);
}
inline float3 defenseArcPoint(float t,float radius,constant DefenseU& u){
    float angle=-3.14159265358979323846f*.5f+2.f*3.14159265358979323846f*t;
    return u.centerRadius.xyz+(u.rightDistance.xyz*cos(angle)-u.upRing.xyz*sin(angle))*radius;
}
vertex DefenseOut np1160DefenseImpactVertex(uint id [[vertex_id]],constant DefenseU& u [[buffer(1)]]){
    const float radii[5]={.25f,.778f,.998f,1.108f,1.35f};
    const float alphas[5]={0,1,1,1,0};
    uint arc=id/6u,band=arc/96u,seg=arc%96u;
    const uint2 q[6]={uint2(0,0),uint2(1,0),uint2(1,1),uint2(0,0),uint2(1,1),uint2(0,1)};
    uint2 corner=q[id%6u];uint b=band+corner.x;
    float radius=u.centerRadius.w,distance=u.rightDistance.w,scale=distance>radius*1.1f?1.f-radius/distance:1.f;
    float3 p=defenseArcPoint(float(seg+corner.y)/96.f,radius*scale*radii[b],u)+u.towardTime.xyz*radius;
    return {defenseClip(p,u),float4(b==2u?defenseWhite:u.tintStrength.xyz,u.flashFuelBurnPilot.x*.64f*alphas[b])};
}
struct DefenseArcU{float4 range;float4 color;};
vertex DefenseOut np1160DefenseArcVertex(uint id [[vertex_id]],constant DefenseU& u [[buffer(1)]],constant DefenseArcU& arc [[buffer(2)]]){
    uint seg=id/6u;float n=max(1.f,ceil((arc.range.y-arc.range.x)*96.f));
    float a=arc.range.x+(arc.range.y-arc.range.x)*float(seg)/n,b=arc.range.x+(arc.range.y-arc.range.x)*float(seg+1u)/n;
    return defenseLine(id%6u,defenseClip(defenseArcPoint(a,arc.range.z,u),u),defenseClip(defenseArcPoint(b,arc.range.z,u),u),arc.range.w,arc.color,u.resPass.xy);
}
vertex DefensePointOut np1160DefenseSparkVertex(uint id [[vertex_id]],constant DefenseU& u [[buffer(1)]]){
    float time=u.towardTime.w,fuel=u.flashFuelBurnPilot.y,r=u.upRing.w,heat=.64f;
    if(id==0u)return {defenseClip(defenseArcPoint(fuel,r,u),u),float4(1,.29f,.04f,heat*.35f*(.85f+.15f*sin(time*37.f))),8};
    if(id==1u)return {defenseClip(defenseArcPoint(fuel,r,u),u),float4(1,.96f,.80f,heat),3};
    uint j=id-2u;float age=fmod(time*2.7f+float(j)/12.f,1.f);
    float3 pos=defenseArcPoint(fuel+age*.24f/(2.f*3.14159265358979323846f),r*(1.f+age*float(4u+(j*7u)%11u)/57.f),u);
    return {defenseClip(pos,u),float4(j%3u==0u?float3(1,.95f,.63f):float3(1,.46f,.14f),heat*(1.f-age)*.8f),3};
}
fragment float4 np1160DefenseFragment(DefenseOut in [[stage_in]]){return in.color;}
fragment float4 np1160DefenseSparkFragment(DefensePointOut in [[stage_in]]){return in.color;}
#endif
