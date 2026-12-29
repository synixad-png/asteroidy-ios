#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct VolcanoU{float4x4 vp,view;float4 settings;};
struct VolcanoOut{float4 position [[position]];float4 color;};
inline float volcanoEase(float t){t=clamp(t,0.f,1.f);return t*t*(3.f-2.f*t);}
vertex VolcanoOut np1160VolcanoVertex(uint id [[vertex_id]],device const float *vents [[buffer(0)]],constant VolcanoU& u [[buffer(1)]]){
    const uint i=id/18u,j=(id/2u)%9u;bool tip=(id&1u)!=0;
    const device float* data=vents+i*7u;float3 n=float3(data[3],data[4],data[5]);
    float3 origin=float3(data[0],data[1],data[2])*u.settings.y+n*.65f;
    float4 eye=u.view*float4(origin,1);float depth=-eye.z;
    VolcanoOut out;out.position=float4(2,2,2,1);out.color=float4(0);
    if(depth<=.4f)return out;
    float2 screen=float2(640.f+eye.x*720.f/max(.01f,depth),360.f-eye.y*720.f/max(.01f,depth));
    float margin=80.f+720.f*12.f/max(1.f,depth);
    if(screen.x< -margin||screen.x>1280.f+margin||screen.y< -margin||screen.y>720.f+margin)return out;
    float phase=fmod(u.settings.x+float(i)*1.173f+float(j)*.094f,8.f),life=1.1f+.075f*float(j%5u);
    if(phase>=life)return out;
    float age=phase/life,prev=max(0.f,age-.095f),fade=volcanoEase(age/.12f)*(1.f-volcanoEase((age-.54f)/.46f));
    int alpha=int(255.f*fade*(.65f+.35f*data[6]));if(alpha<=0)return out;
    float3 east=normalize(cross(abs(n.y)>.95f?float3(1,0,0):float3(0,1,0),n)),side=normalize(cross(n,east));
    float ang=float(i)*2.39996323f+float(j)*2.39996323f,peak=3.f+1.15f*float(j%5u),spread=.9f+.66f*float(j%4u),t=tip?age:prev;
    float3 radial=east*cos(ang)+side*sin(ang),p=origin+n*(4.f*peak*t*(1.f-t))+radial*(spread*t);
    out.position=u.vp*float4(p,1);out.color=float4(255.f,tip?185.f-10.f*float(j%4u):48.f,tip?45.f:5.f,tip?float(alpha):float(alpha/5))/255.f;
    return out;
}
fragment float4 np1160VolcanoFragment(VolcanoOut in [[stage_in]]){return in.color;}
#endif
