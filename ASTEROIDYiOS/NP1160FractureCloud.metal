#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct CloudRaster1160 {float4 position [[position]];float2 uv;float4 info;float3 right,up,forward;float pixels [[flat]];};
struct CloudUniform1160 {float4x4 view,projection;float4 settings;};
vertex CloudRaster1160 np1160WreckCloudVertex(uint id [[vertex_id]],uint instance [[instance_id]],const device float* data [[buffer(0)]],constant CloudUniform1160 &u [[buffer(1)]]){
 const float2 quad[6]={float2(-1,-1),float2(1,-1),float2(1,1),float2(-1,-1),float2(1,1),float2(-1,1)};
 const device float* p=data+instance*8;float2 uv=quad[id];
 float3 right=float3(u.view[0][0],u.view[1][0],u.view[2][0]);
 float3 up=float3(u.view[0][1],u.view[1][1],u.view[2][1]);
 float3 forward=-float3(u.view[0][2],u.view[1][2],u.view[2][2]);
 float3 q=float3(p[0],p[1],p[2])+(right*uv.x+up*uv.y)*p[3];
 CloudRaster1160 o;o.position=u.projection*u.view*float4(q,1);o.uv=uv;o.info=float4(0,p[4],p[5],p[6]);o.right=right;o.up=up;o.forward=forward;o.pixels=u.settings.x;return o;
}
float wreckHash1160(float3 p){p=fract(p*.3183099f+float3(.11f,.37f,.73f));p*=17.f;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}float wreckNoise1160(float3 p){float3 i=floor(p),f=fract(p);f=f*f*(3.f-2.f*f);return mix(mix(mix(wreckHash1160(i),wreckHash1160(i+float3(1,0,0)),f.x),mix(wreckHash1160(i+float3(0,1,0)),wreckHash1160(i+float3(1,1,0)),f.x),f.y),mix(mix(wreckHash1160(i+float3(0,0,1)),wreckHash1160(i+float3(1,0,1)),f.x),mix(wreckHash1160(i+float3(0,1,1)),wreckHash1160(i+float3(1,1,1)),f.x),f.y),f.z);}
float3 wreckHeat1160(float h){float3 c=mix(float3(.10f,.018f,.009f),float3(.93f,.075f,.008f),smoothstep(.0f,.42f,h));c=mix(c,float3(1.f,.48f,.025f),smoothstep(.36f,.75f,h));return mix(c,float3(1.f,.94f,.64f),smoothstep(.74f,1.f,h));}
fragment float4 np1160WreckCloudFragment(CloudRaster1160 in [[stage_in]]){float2 uv=in.uv;float4 info=in.info;float3 right=in.right,up=in.up,forward=in.forward;float pixels=in.pixels;float2 cell=max(fwidth(uv)*3.0f*1.0f,float2(.0001f)); float2 pixelUV=(floor(uv/cell)+.5f)*cell;float pixelWeight=pixels*(1.f-smoothstep(.38f,.80f,info.y))*(1.f-step(.5f,info.w));float r2=dot(uv,uv);if(r2>1.f)discard_fragment();float z=sqrt(1.f-r2),age=info.y,seed=info.z,kind=info.w; if(kind>1.5f){float a=pow(max(0.f,1.f-sqrt(r2)),2.f)*(1.f-age);return float4(1.f,.65f,.18f,a);}float4 acc=float4(0.f);float3 base=right*uv.x+up*uv.y;for(int i=0;i<12;i++){float k=(float(i)+.5f)/12.f;float3 p=base+forward*mix(-z,z,k);float3 detailP=p+(right*(pixelUV.x-uv.x)+up*(pixelUV.y-uv.y))*pixelWeight;float3 q=detailP*3.3f+float3(seed*17.f,seed*11.f,seed*23.f)+float3(age*.9f,age*.5f,-age*.7f);float n=wreckNoise1160(q)*.65f+wreckNoise1160(q*2.15f+3.f)*.25f+wreckNoise1160(q*4.4f)*.1f;float shape=1.f-length(p)*.85f+(n-.55f)*.76f;float dens=smoothstep(.03f,.48f,shape)*smoothstep(.29f,.62f,n+shape*.27f);float cooling=1.f-age;float heat=clamp((n*.9f+shape*.55f)*1.3f*pow(cooling,.65f),0.f,1.f);float pixelHeat=floor(heat*16.f+.5f)/16.f;float3 c=wreckHeat1160(mix(heat,pixelHeat,pixelWeight*.65f)); float pixelGrain=wreckHash1160(float3(floor(uv/cell),floor(seed*99.f)));c*=1.f+(pixelGrain-.5f)*pixelWeight*.32f;float shade=.52f+.48f*clamp(.5f+p.y*.55f-p.x*.2f,0.f,1.f);float3 smoke=float3(.19f,.16f,.15f)*shade;float fade=smoothstep(.48f,.97f,age);if(kind>.5f)fade=1.f;c=mix(c,smoke,fade);float a=1.f-exp(-dens*z*.68f*(1.f-smoothstep(.75f,1.f,age)));acc.rgb+=(1.f-acc.a)*c*a;acc.a+=(1.f-acc.a)*a;}if(acc.a<.004f)discard_fragment();return float4(acc.rgb/acc.a,acc.a);}

#endif
