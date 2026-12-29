#include <metal_stdlib>
using namespace metal;
#if NP1160_NATIVE_CORE
struct TrophyScreenV1160{float4 position [[position]];float2 uv;};
vertex TrophyScreenV1160 np1160TrophyScreen(uint id [[vertex_id]]){
 float2 p=float2(id==1?3.f:-1.f,id==2?3.f:-1.f);return {float4(p,0.f,1.f),p*.5f+.5f};
}
struct TrophyFallbackV1160{float4 position [[position]];float4 tint;float size [[point_size]];};
vertex TrophyFallbackV1160 np1160TrophyFallbackVertex(uint id [[vertex_id]],device const float* p [[buffer(0)]],constant float4x4& vp [[buffer(1)]]){
    const device float* v=p+id*7;return {vp*float4(v[0],v[1],v[2],1.f),float4(v[3],v[4],v[5],v[6]),1.f};
}
fragment float4 np1160TrophyFallbackFragment(TrophyFallbackV1160 in [[stage_in]]){return in.tint;}
struct TrophyContactU1160{float4 sizeLens,amountStyle;};
constexpr sampler trophyDepthSampler1160(address::clamp_to_edge,filter::nearest);
inline float trophyLinearDepth1160(float2 uv,depth2d<float> depthTex){
 float d=depthTex.sample(trophyDepthSampler1160,float2(uv.x,1.f-uv.y));
 return .09f*750.f/(750.f-d*(750.f-.09f));
}
inline float3 trophyContactPosition1160(float2 q,constant TrophyContactU1160& u,depth2d<float> depthTex){
 float z=trophyLinearDepth1160(q,depthTex);return float3((q*2.f-1.f)*z/u.sizeLens.zw,z);
}
fragment float4 np1160TrophyContact(TrophyScreenV1160 in [[stage_in]],constant TrophyContactU1160& u [[buffer(0)]],texture2d<float> scene [[texture(0)]],depth2d<float> depthTex [[texture(1)]]){
 float2 uv=in.uv;float3 col=scene.sample(trophyDepthSampler1160,float2(uv.x,1.f-uv.y)).rgb;
 float2 px=1.f/u.sizeLens.xy;float3 p=trophyContactPosition1160(uv,u,depthTex);
 if(p.z>745.f||u.amountStyle.x<=0.f)return float4(col,1.f);
 float3 a=trophyContactPosition1160(uv+float2(px.x,0.f),u,depthTex)-p,b=p-trophyContactPosition1160(uv-float2(px.x,0.f),u,depthTex),
 c=trophyContactPosition1160(uv+float2(0.f,px.y),u,depthTex)-p,d=p-trophyContactPosition1160(uv-float2(0.f,px.y),u,depthTex);
 float3 dx=abs(a.z)<abs(b.z)?a:b,dy=abs(c.z)<abs(d.z)?c:d,n=normalize(cross(dy,dx)+float3(0.f,0.f,-.0000001f));
 if(dot(n,-p)<0.f)n=-n;
 float style=u.amountStyle.y,radius=style>3.5f&&style<4.5f?1.5f:.85f;
 float screenR=clamp(radius*u.sizeLens.w*u.sizeLens.y/(2.f*max(p.z,.2f)),2.f,20.f),occ=0.f;
 for(int j=0;j<8;j++){
  float an=float(j)*.78539816f;float2 dir=float2(cos(an),sin(an));float ring=j%2==0?.52f:1.f;
  float2 q=uv+dir*px*screenR*ring;float3 delta=trophyContactPosition1160(clamp(q,px,1.f-px),u,depthTex)-p;
  float len=length(delta),facing=dot(n,delta)/max(len,.001f);
  occ+=smoothstep(.24f,.80f,facing)*(1.f-smoothstep(radius*.25f,radius*1.4f,len));
 }
 float weight=style>3.5f&&style<4.5f?.36f:style>4.5f&&style<5.5f?.55f:1.f;
 return float4(col*(1.f-clamp(occ*.15f,0.f,.40f)*u.amountStyle.x*weight),1.f);
}
struct TrophyOrbU1160{float4 eye,right,up,forward,lensRadius,lightPos,lightRGB;};
struct TrophyOrbV1160{float4 position [[position]];float2 disc;};
vertex TrophyOrbV1160 np1160TrophyOrbVertex(uint id [[vertex_id]],constant TrophyOrbU1160& u [[buffer(0)]]){
 const float2 corners[4]={float2(-1,-1),float2(1,-1),float2(-1,1),float2(1,1)};
 float2 corner=corners[id];float3 q=u.lightPos.xyz+u.lensRadius.z*(corner.x*u.right.xyz+corner.y*u.up.xyz)-u.eye.xyz;float z=dot(q,u.forward.xyz);
 return {float4(dot(q,u.right.xyz)*u.lensRadius.x,dot(q,u.up.xyz)*u.lensRadius.y,750.f/(750.f-.09f)*z-750.f*.09f/(750.f-.09f),z),corner};
}
fragment float4 np1160TrophyOrbFragment(TrophyOrbV1160 in [[stage_in]],constant TrophyOrbU1160& u [[buffer(0)]]){
 float r=length(in.disc);if(r>=1.f)discard_fragment();float glow=exp(-r*r*9.f)*(1.f-smoothstep(.65f,1.f,r));
 float core=1.f-smoothstep(.095f,.22f,r);float3 c=u.lightRGB.xyz*glow*.62f+mix(u.lightRGB.xyz,float3(1.f),.78f)*core;
 return float4(c*min(1.5f,u.lightRGB.w),1.f);
}
#endif
