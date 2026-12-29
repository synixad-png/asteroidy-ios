#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct BurnScreen1160{float4 position [[position]];float2 uv;};
constexpr sampler burnSampler1160(address::clamp_to_edge,filter::linear);
vertex BurnScreen1160 np1160StartupBurnScreen(uint id [[vertex_id]]){float2 p=float2(float((id<<1)&2),float(id&2));return {float4(p*2.f-1.f,0.f,1.f),p};}
inline float burnHash1160(float2 p,constant float4& u,texture2d<float> logo){return fract(sin(dot(p,float2(127.1f,311.7f)))*4375.143f);}
inline float burnNoise1160(float2 p,constant float4& u,texture2d<float> logo){float2 i=floor(p),f=fract(p); f=f*f*(3.f-2.f*f); return mix(mix(burnHash1160(i,u,logo),burnHash1160(i+float2(1.f,0.f),u,logo),f.x),mix(burnHash1160(i+float2(0.f,1.f),u,logo),burnHash1160(i+float2(1.f,1.f),u,logo),f.x),f.y);}
inline float burnFbm1160(float2 p,constant float4& u,texture2d<float> logo){return .57f*burnNoise1160(p,u,logo)+.28f*burnNoise1160(p*2.03f,u,logo)+.15f*burnNoise1160(p*4.07f,u,logo);}
inline float4 burnTex1160(float2 p,constant float4& u,texture2d<float> logo){if(p.x<0.f||p.x>1.f||p.y<0.f||p.y>1.f)return float4(0.f);return logo.sample(burnSampler1160,p);}
inline float burnBoundary1160(float2 p,constant float4& u,texture2d<float> logo){return p.x+(burnNoise1160(float2(p.x*19.f,p.y*9.f),u,logo)-.5f)*.060f+(burnNoise1160(p*float2(52.f,24.f),u,logo)-.5f)*.018f;}
inline float burnHot1160(float2 p,float f,constant float4& u,texture2d<float> logo){float d=f-burnBoundary1160(p,u,logo);return burnTex1160(p,u,logo).a*exp(-abs(d)*42.f)*smoothstep(-.045f,-.006f,d);}
fragment float4 np1160StartupFire(BurnScreen1160 stage [[stage_in]],constant float4& u [[buffer(0)]],constant uint4& u2 [[buffer(1)]],texture2d<float> logo [[texture(0)]]){
 float2 uv=float2(stage.uv.x,1.f-stage.uv.y);
 float2 p=float2((uv.x-.5f)/.88f+.5f,(uv.y-.53f)/.5443f+.5f);
 float4 src=burnTex1160(p,u,logo);
 if(int(u2.x)==0 && u.x<=0.f){return float4(0.f);}
 if(int(u2.x)==0 && u.x>=.9999f){return float4(src.rgb,src.a*u.w);}
 float f=mix(-.045f,1.12f,u.x);float d=f-burnBoundary1160(p,u,logo);
 float reveal=smoothstep(-.006f,.003f,d);
 float heat=exp(-max(0.f,d)*20.f)*reveal;
 float edge=exp(-abs(d)*115.f)*reveal;
 float3 metal=mix(src.rgb,float3(.76f,.19f,.018f),heat*.78f);
 metal=mix(metal,float3(1.f,.75f,.28f),edge*.98f);
 float baseAlpha=src.a*(int(u2.x)!=0?1.f:reveal);
 float glow=0.f;float flame=0.f;
 if(abs(p.x-f)<.19f && p.y>-.85f && p.y<1.10f){
  glow=burnHot1160(p+float2(.016f,0.f),f,u,logo)+burnHot1160(p-float2(.016f,0.f),f,u,logo)+burnHot1160(p+float2(0.f,.045f),f,u,logo)+burnHot1160(p-float2(0.f,.045f),f,u,logo);
  float n=burnFbm1160(float2(p.x*42.f,p.y*10.f+u.y*3.1f),u,logo);
  for(int i=1;i<=9;i++){
   float h=float(i)*.055f;float2 q=p+float2((n-.46f)*h*.16f+sin(u.y*5.f+h*15.f)*h*.025f,h);
   float a=burnHot1160(q,f,u,logo);flame=max(flame,a*exp(-h*4.5f)*(1.f-h*.65f));
  }
  flame*=smoothstep(.20f,.80f,n)*2.1f*u.z;
 }
 float intensity=clamp(flame*1.35f,0.f,1.f);
 float3 fire=mix(float3(.86f,.065f,.006f),float3(1.f,.42f,.022f),smoothstep(.07f,.55f,intensity));
 fire=mix(fire,float3(1.f,.94f,.66f),smoothstep(.55f,1.f,intensity));
 float ga=clamp(glow*.14f*u.z,0.f,.45f);float fa=clamp(flame*.95f,0.f,.95f);
 
 float sparks=0.f;
 if(abs(p.x-f)<.22f && p.y<.85f && p.y>-.85f){
 for(int j=0;j<18;j++){float id=float(j);float cycle=fract(u.y*(.45f+burnHash1160(float2(id,3.f),u,logo)*.65f)+burnHash1160(float2(id,7.f),u,logo));float sx=f-.025f+(burnHash1160(float2(id,9.f),u,logo)-.5f)*(.045f+cycle*.18f);float sy=.23f+burnHash1160(float2(id,5.f),u,logo)*.65f-cycle*.95f;float2 q=(p-float2(sx,sy))*float2(3.45f,1.f);float spot=1.f-smoothstep(.005f,.014f,length(q));sparks=max(sparks,spot*(1.f-cycle)*smoothstep(.0f,.08f,cycle));}}
 float sa=clamp(sparks*u.z,0.f,1.f);
 float3 prem=float3(1.f,.18f,.015f)*ga;float a=ga;
 prem=fire*fa+prem*(1.f-fa);a=fa+a*(1.f-fa);
 prem=metal*baseAlpha+prem*(1.f-baseAlpha);a=baseAlpha+a*(1.f-baseAlpha);
 prem=float3(1.f,.65f,.18f)*sa+prem*(1.f-sa);a=sa+a*(1.f-sa);
 return float4(prem/max(a,.0001f),a*u.w);
}
#endif
