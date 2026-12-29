#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct LanceUniform1160{float4x4 view,projection;float4 sun;};
struct LanceRaster1160{float4 position [[position]];float3 normal,eye,color;float heat;};
vertex LanceRaster1160 np1160LanceVertex(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float* vertices [[buffer(0)]],constant LanceUniform1160 &u [[buffer(1)]],const device float* data [[buffer(2)]]){
 const device float* q=data+instance*16;const device float* v=vertices+id*10;
 float4x4 m=float4x4(float4(q[0],q[1],q[2],q[3]),float4(q[4],q[5],q[6],q[7]),float4(q[8],q[9],q[10],q[11]),float4(q[12],q[13],q[14],q[15]));
 float4 e=u.view*m*float4(v[0],v[1],v[2],1.f);
 LanceRaster1160 o;o.eye=e.xyz;o.position=u.projection*e;o.normal=normalize((u.view*m*float4(v[3],v[4],v[5],0.f)).xyz);o.color=float3(v[6],v[7],v[8]);o.heat=v[9]*2.f;return o;
}
fragment float4 np1160LanceFragment(LanceRaster1160 in [[stage_in]],constant LanceUniform1160 &u [[buffer(1)]]){
 float3 n=normalize(in.normal),l=normalize(u.sun.xyz),v=normalize(-in.eye);float d=max(dot(n,l),0.f),s=pow(max(dot(n,normalize(l+v)),0.f),36.f);
 return float4(in.color*(.28f+1.15f*d)+s*.55f+float3(1.f,.22f,.025f)*in.heat,1.f);
}
#endif
