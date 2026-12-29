#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
// Exact PC proxy triangle order and 24-sample ray marcher.
struct ExhaustJet {float4x4 mv;float4 rootLength,axisRadius,basisAperture,eyePhase,style;};
struct ExhaustRaster {float4 position [[position]];float3 Q,EyeQ,ModelPos;uint index [[flat]];};
struct ExhaustResult {float4 color [[color(0)]];float depth [[depth(any)]];};
constant ushort proxy[36]={0,2,3,0,3,1,4,5,7,4,7,6,0,1,5,0,5,4,2,6,7,2,7,3,0,4,6,0,6,2,1,3,7,1,7,5};
vertex ExhaustRaster np1160ExhaustVertex(uint id [[vertex_id]],uint instance [[instance_id]],
    const device ExhaustJet *jets [[buffer(0)]],constant float4x4 &projection [[buffer(1)]]){
    const device ExhaustJet &j=jets[instance];
    uint corner=proxy[id];
    float3 q=float3((corner&4)!=0?1.0f:0.0f,(corner&2)!=0?1.0f:-1.0f,(corner&1)!=0?1.0f:-1.0f);
    float3 axis=j.axisRadius.xyz,u=j.basisAperture.xyz,v=cross(u,axis);
    float2 size=float2(j.rootLength.w,j.axisRadius.w);
    float3 model=j.rootLength.xyz+axis*size.x*q.x+u*size.y*q.y+v*size.y*q.z;
    float3 from=j.eyePhase.xyz-model;
    ExhaustRaster o;
    o.Q=q;o.EyeQ=q+float3(dot(from,axis)/size.x,dot(from,u)/size.y,dot(from,v)/size.y);
    o.ModelPos=model;o.index=instance;o.position=projection*j.mv*float4(model,1.0f);return o;
}
fragment ExhaustResult np1160ExhaustFragment(ExhaustRaster in [[stage_in]],
    const device ExhaustJet *jets [[buffer(0)]],constant float4x4 &projection [[buffer(1)]]){
    const device ExhaustJet &jet=jets[in.index];
    float3 Q=in.Q,EyeQ=in.EyeQ,ModelPos=in.ModelPos;
    float3 Axis=jet.axisRadius.xyz,BasisU=jet.basisAperture.xyz,BasisV=cross(BasisU,Axis);
    float2 Size=float2(jet.rootLength.w,jet.axisRadius.w);
    float Phase=jet.eyePhase.w,Aperture=jet.basisAperture.w,Palette=jet.style.x,Intensity=jet.style.y,clock1107=jet.style.z;
 float3 ray=normalize(Q-EyeQ);
 float3 inv=1.f/select(float3(-1.f),float3(1.f),ray>=float3(0.f))/max(abs(ray),float3(.000001f));
 float3 a=(float3(0.f,-1.f,-1.f)-Q)*inv,b=(float3(1.f)-Q)*inv;
 float3 lo=min(a,b),hi=max(a,b);
 float enter=max(lo.x,max(lo.y,lo.z)),leave=min(hi.x,min(hi.y,hi.z));
 bool inside=all(EyeQ>=float3(0.f,-1.f,-1.f))&&all(EyeQ<=float3(1.f));
 // The entry surface integrates the entire ray; the back face contributes
 // nothing. If the camera is inside, integrate instead from the camera to exit.
 if(inside){if(leave>.004f){discard_fragment();}enter=-length(Q-EyeQ);leave=0.f;}
 else{if(enter<-.004f||leave<=.00001f){discard_fragment();}enter=max(enter,0.f);}
 float segment=leave-enter;
 if(segment<=.00001f){discard_fragment();}
 const int N=24;
 float dt=segment/float(N);
 float ds=dt*length(ray*float3(Size.x/Size.y,1.f,1.f));
 float3 sum=float3(0.f);float opticalDepth=0.f;float first=0.f;bool found=false;
 for(int i=0;i<N;i++){
  float t=enter+(float(i)+.5f)*dt;float3 p=Q+ray*t;float u=clamp(p.x,0.f,1.f);
  float tau=clock1107;float seed=Phase*1.713f;
  float outside=smoothstep(.12f,.34f,u);
  float2 center=.125f*u*u*outside*float2(sin(11.f*u-tau*10.f+seed),cos(9.f*u-tau*8.f+seed));
  float pulse=1.f+.028f*outside*sin(tau*12.f+seed);
  // Fit inside the bore first. On the outside, transport three independent
  // 3D turbulence frequencies downstream; no repeated diamond/wedge shape.
  float2 transverse=p.yz-center;
  float3 flow=float3(u*8.0f,transverse/max(Aperture,.001f)*2.0f);
  float n1=sin(dot(flow,float3(2.8f,2.1f,-1.7f))-tau*11.f+seed);
  float n2=sin(dot(flow,float3(5.3f,-4.0f,2.5f))-tau*19.f+seed*1.7f);
  float n3=sin(dot(flow,float3(9.1f,3.8f,6.1f))-tau*31.f+seed*.8f);
  float turbulence=.53f*n1+.31f*n2+.16f*n3;
  float stretch=1.f+.19f*outside*turbulence;
  float radius=min(Aperture*1.10f,Aperture*mix(.83f,1.20f,smoothstep(.12f,.29f,u))*pow(max(0.f,1.f-smoothstep(.25f,1.f,u)),.61f)*pulse*stretch);
  float r=length(transverse)/max(.0001f,radius);
  float edge=1.f-smoothstep(.57f,1.f,r+.14f*outside*n2);
  // Coherent elongated filaments, independently advected in the cylindrical
  // volume. A faint corona wraps the hot jet but stays inside the nozzle lip.
  float filament=pow(clamp(.5f+.5f*sin(dot(flow,float3(3.2f,7.3f,-4.7f))-tau*17.f+seed),0.f,1.f),3.f);
  float corona=(1.f-smoothstep(.90f,1.055f,r))*smoothstep(.49f,.74f,r)*outside;
  float core=exp(-r*r*mix(3.2f,6.1f,outside));
  float axial=smoothstep(0.f,.015f,u)*pow(max(0.f,1.f-u),.60f);
  float hotLength=1.f-smoothstep(.18f,.70f,u);
  float sheath=edge*axial*(.35f+.30f*turbulence+.38f*outside*filament)*(.89f+.11f*n3);
  float jet=core*axial*(.68f+2.04f*hotLength)*(1.f+.25f*outside*turbulence);
  float halo=corona*axial*(.10f+.08f*turbulence);
  float density=sheath+jet+halo;
  if(density>.014f&&!found){first=t;found=true;}
  // Thin, hot blue-white nozzle core blends into combustion colour and
  // irregular copper-red wake, retaining detail rather than a white rod.
  float transition=smoothstep(.06f,.31f,u);
  float3 rim=mix(float3(.20f,.51f,1.f),mix(float3(1.f,.34f,.026f),float3(.86f,.06f,.008f),u),transition);
  float3 hot=mix(float3(.84f,.98f,1.f),mix(float3(1.f,.83f,.48f),float3(1.f,.29f,.035f),smoothstep(.32f,.95f,u)),transition);
  if(Palette>.75f){rim=mix(float3(.045f,.50f,1.f),float3(.16f,.095f,.85f),u);hot=mix(float3(.78f,.97f,1.f),float3(.16f,.43f,1.f),smoothstep(.18f,.90f,u));}
  else if(Palette>.25f){rim=mix(float3(.09f,.95f,.50f),float3(.04f,.40f,.22f),u);hot=mix(float3(.83f,1.f,.90f),float3(.25f,.91f,.42f),smoothstep(.18f,.90f,u));}
  sum+=(rim*(sheath+halo)+hot*jet)*ds;
  opticalDepth+=density*ds;
 }
 if(!found){discard_fragment();}
 float3 rgb=float3(1.f)-exp(-sum*(1.72f*Intensity));
 // Use the first luminous point's true depth, not the transparent proxy.
 float3 firstModel=ModelPos+first*(Axis*ray.x*Size.x+BasisU*ray.y*Size.y+BasisV*ray.z*Size.y);
 float4 clip=projection*jet.mv*float4(firstModel,1.f);
 if(clip.w<=0.f){discard_fragment();}
 float depth=clamp(clip.z/clip.w,0.f,1.f);
 // Premultiplied emission + Beer-Lambert extinction. The hot core hides
 // bright background detail while thin outer plasma remains transparent.
 float opacity=1.f-exp(-opticalDepth*(5.2f*Intensity));
 return ExhaustResult{float4(rgb,opacity),depth};
}
#endif
