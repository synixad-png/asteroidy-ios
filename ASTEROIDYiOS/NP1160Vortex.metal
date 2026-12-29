#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct VortexU{float4x4 vp;float4 n,east,w,settings,res;};
struct VortexV{float4 position [[position]];float2 local;float3 tint;float power;};
constant float vortexPI=3.14159265359f;constant float vortexRR0=.16503f;
inline float npVortex_rnd(float x){return fract(sin(x*12.9898f+78.233f)*43758.5453f);}
inline float3 npVortex_wander(float t,constant VortexU& u){float x=.48f*sin(t*.29f)+.24f*sin(t*.71f+.8f)+.11f*sin(t*1.17f-.5f)-.24f*sin(.8f)+.11f*sin(.5f);float z=.40f*sin(t*.23f)+.25f*sin(t*.53f+1.6f)+.13f*sin(t*.89f)-.25f*sin(1.6f);return normalize(u.n.xyz+u.east.xyz*x+u.w.xyz*z);}
inline float3x3 npVortex_frameAt(float t,constant VortexU& u){float3 n=npVortex_wander(t,u),side=normalize(cross(u.w.xyz,n)),v=cross(n,side);return float3x3(side,n,v);}
inline float npVortex_ground(float a,constant float* heights){float q=fract(a/(2.f*vortexPI)+1.f)*32.f;int i=int(floor(q));int j=int(fmod(float(i+1),32.f));return mix(heights[i],heights[j],fract(q));}
inline float3 npVortex_particle(float id,float tm,thread float& alpha,thread float& width,thread float& trail,thread float& type,constant VortexU& u,constant float* heights){
 float s=npVortex_rnd(id+1.f),s2=npVortex_rnd(id+12.7f),s3=npVortex_rnd(id+28.1f),s4=npVortex_rnd(id+51.8f),s5=npVortex_rnd(id+103.4f),s6=npVortex_rnd(id+203.f);float group=fmod(id,20.f),life=mix(.33f,1.27f,s3),tick=tm/life+s*13.f,age=fract(tick),cycle=floor(tick),birth=tm-age*life;
 float a=2.f*vortexPI*s2+tm*2.35f,r=vortexRR0,h;float2 xz;float mt=tm;type=0.f;
 if(group<9.f){r+=.5f/3.8f*((s3-.5f)*.24f+(s4-.5f)*.10f*sin(a*11.f+tm*4.f)+.035f*sin(a*17.f-tm*6.f));h=.5f/3.8f*(.045f+s5*.13f+.034f*sin(a*9.f+s6*5.f+tm*4.f));a+=.18f*sin(tm*3.f+s4*6.f);alpha=(.48f+.52f*s5)*(.45f+.55f*pow(abs(sin(a*5.f+tm*3.1f+s6)),.45f));width=mix(.58f,1.9f,s4);trail=mix(.012f,.045f,s3);xz=float2(cos(a),sin(a))*r;}
 else if(group<18.f){float aa=2.f*vortexPI*(s2+.18f*npVortex_rnd(id+cycle*17.73f))+birth*2.35f;float ds=.5f/3.8f*age*mix(.22f,2.25f,s4);float tang=.5f/3.8f*age*mix(.36f,1.75f,s5);float2 radial=float2(cos(aa),sin(aa));xz=radial*(vortexRR0+(s6-.5f)*.065f/3.8f+ds)+float2(-radial.y,radial.x)*tang;h=.5f/3.8f*(.025f+.64f*mix(.08f,.75f,s6)*4.f*age*(1.f-age));alpha=pow(1.f-age,1.1f)*smoothstep(0.f,.035f,age)*mix(.27f,1.f,s5);width=mix(.45f,1.65f,s2);trail=mix(.014f,.065f,s4);type=1.f;mt=birth;}
 else {a=s2*2.f*vortexPI+birth*2.35f+age*.75f;r+=.5f/3.8f*age*mix(.2f,1.7f,s4);xz=float2(cos(a),sin(a))*r;h=.5f/3.8f*(.02f+.04f*sin(age*vortexPI));alpha=pow(1.f-age,1.6f)*.68f;width=mix(.6f,1.45f,s5);trail=.018f;type=2.f;mt=birth;}
 xz*=u.settings.z;h*=u.settings.z;
 float radius=npVortex_ground(atan2(xz.y,xz.x),heights);float3 n=npVortex_frameAt(mt,u)*normalize(float3(xz.x,sqrt(max(.01f,1.f-dot(xz,xz))),xz.y));return n*(radius+u.settings.y*h+.65f);
}
vertex VortexV np1160VortexVertex(uint vertexID [[vertex_id]],constant VortexU& u [[buffer(0)]],constant float* heights [[buffer(1)]]){float id=float(vertexID/6+1);float a,w,t,k;float3 p=npVortex_particle(id,u.settings.x,a,w,t,k,u,heights);float x,y,z,q;float3 prev=npVortex_particle(id,u.settings.x-t,x,y,z,q,u,heights);float4 clip=u.vp*float4(p,1.f),old=u.vp*float4(prev,1.f);if(clip.w<.1f||old.w<.1f){return {float4(3.f,3.f,3.f,1.f),float2(0.f),float3(0.f),0.f};}
 float2 v=(clip.xy/clip.w-old.xy/old.w)*u.res.xy*.5f;float len=length(v);if(len<.2f||len>45.f){v=float2(1.f,.1f);len=1.f;}float2 dir=normalize(v),normal=float2(-dir.y,dir.x);float px=w*u.settings.z*clamp(170.f/clip.w,.65f,1.5f)*clamp(u.res.y/720.f,.7f,1.4f);float streak=clamp(len*1.65f,2.5f*u.settings.z,40.f*u.settings.z);float vi=float(vertexID%6);float2 corner=float2((vi==1.f||vi==4.f||vi==5.f)?1.f:0.f,(vi==2.f||vi==3.f||vi==5.f)?1.f:-1.f);
 float2 offset=(dir*mix(-streak,px*2.f,corner.x)+normal*corner.y*px*2.6f)*2.f/u.res.xy;clip.xy+=offset*clip.w;float3 tint=mix(float3(1.f,.20f,.012f),float3(1.f,.79f,.25f),pow(npVortex_rnd(id+631.f),.65f));if(k<.5f)tint=mix(tint,float3(1.f,.92f,.55f),.55f);return {clip,corner,tint,a*.90f};}
fragment float4 np1160VortexFragment(VortexV in [[stage_in]]){float y=abs(in.local.y);float head=smoothstep(0.f,.82f,in.local.x)*(1.f-smoothstep(.90f,1.f,in.local.x));float core=exp(-y*y*18.f)*head;float halo=exp(-y*y*4.f)*pow(max(0.f,in.local.x),.75f)*.32f;float3 c=in.tint*(core*1.45f+halo)*in.power+float3(1.f,.92f,.70f)*pow(core,2.f)*in.power*.55f;return float4(c,1.f);}
#endif
