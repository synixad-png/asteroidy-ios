#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct WreckUniform1160{float4x4 view,projection;float4 light,fill;};
struct WreckRaster1160{float4 position [[position]];float3 normal,eye,local;float2 uv;float3 rgb;float moduleIndex,cap,age,mask;uint other [[flat]];};
WreckRaster1160 wreckVertex1160(float3 p,float3 n,float2 uv,float3 rgb,float moduleIndex,float group,float cap,const device float* row,constant WreckUniform1160 &u,bool other){
 int k=20+int(group+.5f)*12;const device float* r=row+k;
 float4 a=float4(r[0],r[1],r[2],r[3]),b=float4(r[4],r[5],r[6],r[7]),c=float4(r[8],r[9],r[10],r[11]);
 float4 v=float4(p,1);float3 point=float3(dot(a,v),dot(b,v),dot(c,v)),norm=float3(dot(a.xyz,n),dot(b.xyz,n),dot(c.xyz,n));
 float4x4 model=float4x4(float4(row[4],row[5],row[6],row[7]),float4(row[8],row[9],row[10],row[11]),float4(row[12],row[13],row[14],row[15]),float4(row[16],row[17],row[18],row[19]));
 float4 e=u.view*model*float4(point,1);WreckRaster1160 o;
 o.position=u.projection*e;o.eye=e.xyz;o.normal=(u.view*model*float4(norm,0)).xyz;o.local=p;
 o.uv=uv;o.rgb=rgb;o.moduleIndex=moduleIndex;o.cap=cap;o.age=row[1];o.mask=row[2];o.other=other?1u:0u;return o;
}
vertex WreckRaster1160 np1160FractureFighter(uint id [[vertex_id]],const device float* mesh [[buffer(0)]],constant WreckUniform1160 &u [[buffer(1)]],const device float* row [[buffer(2)]],const device float* groups [[buffer(3)]]){
 const device float* v=mesh+id*12;return wreckVertex1160(float3(v[0],v[1],v[2]),float3(v[3],v[4],v[5]),float2(v[10],v[11]),float3(1),-1.f,groups[id*2],0.f,row,u,false);
}
vertex WreckRaster1160 np1160FractureCap(uint id [[vertex_id]],const device float* mesh [[buffer(0)]],constant WreckUniform1160 &u [[buffer(1)]],const device float* row [[buffer(2)]]){
 const device float* v=mesh+id*8;return wreckVertex1160(float3(v[0],v[1],v[2]),float3(v[3],v[4],v[5]),float2(0),float3(1),-1.f,v[6],1.f,row,u,false);
}
vertex WreckRaster1160 np1160FractureOther(uint id [[vertex_id]],const device float* mesh [[buffer(0)]],constant WreckUniform1160 &u [[buffer(1)]],const device float* row [[buffer(2)]]){
 const device float* v=mesh+id*12;return wreckVertex1160(float3(v[0],v[1],v[2]),float3(v[3],v[4],v[5]),float2(0),float3(v[6],v[7],v[8]),v[9],v[10],v[11],row,u,true);
}
fragment float4 np1160FractureFrag(WreckRaster1160 in [[stage_in]],constant WreckUniform1160 &u [[buffer(1)]],texture2d<float> skin [[texture(0)]],bool front [[front_facing]]){
 if(in.other!=0u){if(in.moduleIndex>=0.f && ((uint(in.mask)>>uint(in.moduleIndex+.5f))&1u)!=0u)discard_fragment();if(in.cap>.5f&&in.age<.035f)discard_fragment();}
 float3 n=normalize(in.normal);if(!front)n=-n;float3 l=normalize(u.light.xyz);float d=max(0.f,dot(n,l));float f=max(0.f,dot(n,-l));
 constexpr sampler s(coord::normalized,address::clamp_to_edge,filter::linear);
 float3 base=in.other!=0u?in.rgb:skin.sample(s,in.uv).rgb;
 float3 light=float3(.32f)+float3(1.f,.93f,.83f)*d*.72f+u.fill.xyz*f*.55f;
 float h=pow(max(0.f,dot(n,normalize(l-normalize(in.eye)))),24.f);float3 col=base*light+h*.18f;
 float hot=exp(-in.age*4.5f);
 if(in.cap>.5f){float vein=abs(sin(dot(in.local,float3(73.f,47.f,31.f))));float k=.3f+.7f*vein;col=float3(.075f,.035f,.025f)*(.5f+d*.5f)+float3(1.f,.26f,.035f)*hot*k*.75f+float3(1.f,.65f,.20f)*pow(vein,10.f)*hot*.6f;}
 return float4(clamp(col,0.f,1.f),1.f);
}
#endif
