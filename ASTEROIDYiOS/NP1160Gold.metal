#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct GoldRaster1160{float4 position [[position]];float2 uv;};
struct GoldUniform1160{float4x4 vp;float4 settings,layer;};
vertex GoldRaster1160 np1160GoldVertex(uint id [[vertex_id]],const device float* data [[buffer(0)]],constant GoldUniform1160 &u [[buffer(1)]]){
 const device float* p=data+id*5;GoldRaster1160 o;o.position=u.vp*float4(p[0],p[1],p[2],1);o.uv=float2(p[3],p[4]);return o;
}
float goldHash1160(float2 p){return fract(sin(dot(p,float2(127.1f,311.7f)))*43758.5453f);}
float goldNoise1160(float2 p){float2 i=floor(p),f=fract(p);f=f*f*(3.f-2.f*f);return mix(mix(goldHash1160(i),goldHash1160(i+float2(1,0)),f.x),mix(goldHash1160(i+float2(0,1)),goldHash1160(i+float2(1,1)),f.x),f.y);}
float goldFbm1160(float2 p){return .55f*goldNoise1160(p)+.28f*goldNoise1160(p*2.03f)+.17f*goldNoise1160(p*4.08f);}
fragment float4 np1160GoldFragment(GoldRaster1160 in [[stage_in]],constant GoldUniform1160 &u [[buffer(1)]]){float2 vUv=in.uv;float t=vUv.x,edge=abs(vUv.y);float flow=goldFbm1160(float2(t*13.f-u.settings.x*3.3f,edge*5.f+u.settings.x*.82f));float fine=goldFbm1160(float2(t*38.f-u.settings.x*9.1f,vUv.y*7.f-u.settings.x*2.5f));float lick=sin(t*125.f-u.settings.x*23.f+vUv.y*9.f)*.5f+.5f;
 float distort=(flow-.5f)*u.settings.y*.48f+(fine-.5f)*u.settings.y*.14f+lick*.04f*u.settings.y;
 float inner=1.f-edge+distort;
 float mask=smoothstep(-.1f,.27f,inner);
 float tip=(1.f-smoothstep(.73f,1.f,t));float start=smoothstep(.000f,.007f,t);
 float alpha=mask*tip*start;
 float3 col=float3(0.f);
 if(int(u.layer.y)==0){col=float3(.60f,.028f,.007f)*mix(.28f,1.0f,inner)*1.12f;alpha*=.25f;}
 else if(int(u.layer.y)==1){col=mix(float3(1.0f,.095f,.012f),float3(1.0f,.40f,.040f),smoothstep(.05f,.88f,inner))*1.55f;alpha*=.55f;}
 else if(int(u.layer.y)==2){float hot=pow(clamp(1.f-edge,0.f,1.f),1.4f);col=mix(float3(1.0f,.40f,.05f),float3(1.0f,.98f,.66f),hot)*1.85f;alpha*=.83f;}
 else{col=float3(1.0f,.14f,.017f);alpha*=.16f;}
 float hotness=clamp(1.f-edge,0.f,1.f);
 float redGain=clamp(u.settings.z,0.f,2.f);float whiteGain=clamp(u.settings.w,0.f,2.f);float blackGain=clamp(u.layer.x,0.f,2.f);
 col.r*=mix(.25f,1.85f,redGain*.5f);
 float lum=max(max(col.r,col.g),col.b);
 float whiteMix=clamp((whiteGain-1.f)*.62f*hotness,0.f,.80f);
 col=mix(col,float3(lum),whiteMix);
 float darkMix=clamp((blackGain-1.f)*.45f*(.25f+.75f*(1.f-hotness)),0.f,.72f);
 float lift=clamp((1.f-blackGain)*.16f,0.f,.16f);
 col=mix(col,float3(0.f),darkMix)+float3(lift*lum,lift*lum*.30f,lift*lum*.12f);
 alpha*=mix(.8f,1.15f,fine);return float4(col,alpha);
}
#endif
