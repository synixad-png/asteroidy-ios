#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct GasQuad{float4 position [[position]];float2 uv;};
struct GasU{float4x4 inverseView;float4 eyeRadius,sunTime,shipPresence,settings,lens;};
constexpr sampler gasDepthSampler(address::clamp_to_edge,filter::nearest);
constexpr sampler gasFieldSampler(address::repeat,filter::linear);
constexpr sampler gasResolveSampler(address::clamp_to_edge,filter::linear);
constant float npGasUnit1038=144.19674f;

inline float3 palette1038(float n,float k,int theme){
 float3 a,b;
 if(theme==0){a=float3(.055f,.38f,.72f);b=float3(.38f,.09f,.65f);}
 else if(theme==1){a=float3(.20f,.43f,.70f);b=float3(.53f,.69f,.79f);}
 else if(theme==2){a=float3(.18f,.31f,.52f);b=float3(.58f,.46f,.74f);}
 else if(theme==3){a=float3(.52f,.085f,.023f);b=float3(.93f,.31f,.055f);}
 else if(theme==4){a=float3(.37f,.055f,.62f);b=float3(.83f,.12f,.43f);}
 else if(theme==5){a=float3(.025f,.39f,.45f);b=float3(.06f,.76f,.58f);}
 else {a=float3(.18f,.11f,.62f);b=float3(.66f,.09f,.68f);}
 return mix(a,b,smoothstep(.22f,.78f,n))*(.78f+.22f*k);
}
fragment float4 np1160GasVolume(GasQuad in [[stage_in]],constant GasU& u [[buffer(1)]],depth2d<float> depths [[texture(0)]],texture3d<float> field [[texture(1)]]){
 float2 uv=in.uv;
 float3 eye=u.eyeRadius.xyz,sun=u.sunTime.xyz,ship=u.shipPresence.xyz;
 float radius=u.eyeRadius.w,time=u.sunTime.w,npGasPresence1042=u.shipPresence.w,npGasTravel1042=u.settings.x;
 int theme=int(u.settings.y),npGasSparse1067=int(u.settings.z);
 float3x3 view=float3x3(u.inverseView[0].xyz,u.inverseView[1].xyz,u.inverseView[2].xyz);
 float3 local=normalize(float3(float2(uv.x*2.f-1.f,1.f-uv.y*2.f)*u.lens.xy,-1.f));
 float3 ray=normalize(view*local),org=eye/npGasUnit1038;
 float body=radius/npGasUnit1038,outer=body+2.55f;
 float b=dot(org,ray),disc=outer*outer-dot(org,org)+b*b;
 if(disc<=0.f){return float4(0.f);}
 float span=sqrt(disc),lo=max(0.f,-b-span),hi=-b+span;
 float dep=depths.sample(gasDepthSampler,uv);
 float z=u.lens.z*1600.f/(1600.f-dep*(1600.f-u.lens.z));
 hi=min(hi,z/max(.01f,-local.z)/npGasUnit1038);
 if(hi<=lo){return float4(0.f);}
 float T=1.f;float3 L=float3(0.f);
 // Fixed-distance cells. Three spatial altitude envelopes overlap softly;
 // their noise frequencies and offsets are independent, not screen layers.
 const float ds=.065f;float grid=-b+floor((lo+b)/ds)*ds;
 for(int i=0;i<128;i++){
  float t=grid+float(i)*ds;if(t>=hi||T<.07f)break;
  float stepLen=min(t+ds,hi)-max(t,lo);if(stepLen<=0.f)continue;
  float3 p=org+ray*(t+.5f*ds);float r=length(p),h=r-body;
  float nearBand=smoothstep(.045f,.15f,h)*(1.f-smoothstep(.38f,.64f,h));
  float middle=smoothstep(.35f,.57f,h)*(1.f-smoothstep(1.05f,1.42f,h));
  float farBand=smoothstep(1.08f,1.40f,h)*(1.f-smoothstep(2.15f,2.55f,h));
  if(nearBand+middle+farBand<.002f)continue;
  float3 motion=float3(time*.0015f,-time*.0011f,time*.0007f);
  float3 q=p+motion+float3(float(theme)*.137f,float(theme)*.191f,float(theme)*.227f);
  // Advection of the world-space density, independent of the camera.
  q+=float3(-.052f,.017f,-.027f)*npGasTravel1042;
  // Each band uses a distinct combination of the spatial noise channels.
  // Smooth envelopes avoid discontinuities at their boundaries.
  float mixBand=(middle+2.f*farBand)/max(.001f,nearBand+middle+farBand);
  float4 a=field.sample(gasFieldSampler,q*.095f+float3(.17f,.34f,.63f));
  float4 f=field.sample(gasFieldSampler,q*.27f+float3(.63f,.08f,.28f));
  float nearPocket=smoothstep(.40f,.70f,a.g*.64f+f.r*.36f);
  float midPocket=smoothstep(.42f,.73f,a.r*.68f+f.a*.32f);
  float farPocket=smoothstep(.43f,.75f,a.a*.78f+a.b*.22f);
  float support=nearBand*nearPocket*.69f+middle*midPocket*.92f+farBand*farPocket*.90f;
  float bank=smoothstep(.39f,.73f,a.r*.60f+a.g*.40f+(f.r-.5f)*.33f);
  // A zero density would transmit unchanged light and cannot affect any
  // later cell. Do not fetch expensive fine noise for these empty cells.
  if(npGasSparse1067==1&&(support<=0.f||bank<=0.f))continue;
  // Coherent cavities and filaments in world coordinates, not a uniform fog blanket.
  float4 macro=field.sample(gasFieldSampler,q*float3(.041f,.060f,.036f)+float3(.74f,.13f,.43f));
  float cavity=smoothstep(.36f,.65f,macro.r*.68f+macro.g*.32f);
  if(npGasSparse1067==1&&cavity<=0.f)continue;
  float pocket=support*cavity;
  float4 v=field.sample(gasFieldSampler,q*.52f+float3(.31f,.77f,.13f));
  float strand=pow(max(0.f,1.f-abs(f.g*2.f-1.f)),4.f)*smoothstep(.35f,.76f,v.r);
  float hole=1.f-.91f*smoothstep(.48f,.78f,v.a);
  float rho=pocket*(.94f*bank*bank+1.28f*strand*bank)*hole;
  rho*=smoothstep(.035f,.13f,length(p-ship));
  float sunDot=dot(p,sun);float oc=dot(p,p)-sunDot*sunDot;
  float shade=sunDot<0.f?smoothstep(body*.97f,body*1.12f,sqrt(max(0.f,oc))):1.f;
  float rim=.22f+1.10f*smoothstep(.33f,.79f,f.r)+.65f*strand;
  float3 col=palette1038(a.b,1.f-.25f*mixBand,theme)*rim*(.25f+.75f*shade);
  col+=float3(.28f,.18f,.08f)*shade*pow(max(0.f,dot(ray,sun)),6.f)*.24f;
  float opacity=1.f-exp(-rho*stepLen*1.35f);L+=T*opacity*col;T*=1.f-opacity;
 }
 // Art direction: keep the combat surface and nearby ships legible. The
 // limit is applied to integrated foreground optical depth, never to the
 // underlying planet material or the depth buffer. Distant gas is untouched.
 float alpha=1.f-T;
 float foregroundLimit=mix(.14f,.64f,smoothstep(185.f,570.f,z));
 if(alpha>foregroundLimit){L*=foregroundLimit/alpha;alpha=foregroundLimit;}
 // v1041: attenuate premultiplied radiance AND extinction together.
 return float4(L*.45f,alpha*.45f)*npGasPresence1042;
}
inline float depth1038(float d,float nearP){return nearP*1600.f/(1600.f-d*(1600.f-nearP));}
fragment float4 np1160GasResolve(GasQuad in [[stage_in]],constant float& nearP [[buffer(1)]],texture2d<float> gas [[texture(0)]],depth2d<float> depths [[texture(1)]]){
 float2 uv=in.uv,size=float2(gas.get_width(),gas.get_height()),p=uv*size-.5f,base=floor(p),f=fract(p);
 float center=depth1038(depths.sample(gasDepthSampler,uv),nearP);float4 sum=float4(0);float weight=0;
 for(int y=0;y<2;y++)for(int x=0;x<2;x++){
  float2 k=float2(x,y),s=clamp((base+k+.5f)/size,.5f/size,1.f-.5f/size);
  float d=depth1038(depths.sample(gasDepthSampler,s),nearP);
  float w=(x==0?1.f-f.x:f.x)*(y==0?1.f-f.y:f.y)*exp(-abs(d-center)/max(1.8f,center*.012f));
  sum+=gas.sample(gasResolveSampler,s)*w;weight+=w;
 }
 return weight>.001f?sum/weight:float4(0);
}
#endif
