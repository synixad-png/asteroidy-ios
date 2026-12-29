#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct SmokeQuad{float4 position [[position]];float2 uv;};
struct SmokeU{float4x4 inverseView;float4 eyeRadius,sun,settings,lens;};
constexpr sampler smokeDepth(address::clamp_to_edge,filter::nearest);
constexpr sampler smokeNoise(address::repeat,filter::linear);
inline bool insideWake(float3 p,int box,constant float4* wakeRows){return all(p>=wakeRows[24+box].xyz)&&all(p<=wakeRows[31+box].xyz);}
inline float flow(float3 p,texture3d<float> ash){float a=ash.sample(smokeNoise,p).r;float b=ash.sample(smokeNoise,3.8f*p+.09f*a).r;return .7f*a+.3f*b;}
inline float2 terrainCloud(float3 p,texture2d<float,access::read> relief){
 float3 n=normalize(p);float2 uv=float2(.5f+atan2(n.z,n.x)/6.28318530718f,.5f+asin(clamp(n.y,-1.f,1.f))/3.14159265359f);
 int w=int(relief.get_width()),h=int(relief.get_height());
 float2 q=uv*float2(w,h)-.5f,f=fract(q);int2 base=int2(floor(q));
 int x0=((base.x%w)+w)%w,x1=(x0+1)%w,y0=clamp(base.y,0,h-1),y1=clamp(base.y+1,0,h-1);
 float2 a=mix(relief.read(uint2(x0,y0)).rg,relief.read(uint2(x1,y0)).rg,f.x);
 float2 b=mix(relief.read(uint2(x0,y1)).rg,relief.read(uint2(x1,y1)).rg,f.x);return mix(a,b,f.y);
}
// The same unperturbed density is sampled by both the body and entrained wake.
inline float cloudDensity(float3 p,thread float& noise,constant SmokeU& cfg,texture3d<float> ash,texture2d<float,access::read> relief){
 noise=0.f;float len=length(p);
 float2 ground=terrainCloud(p,relief);float h=len-ground.r;
 if(h<.0015f||h>.085f||ground.g<.035f)return 0.f;
 float3 q=p*float3(3.55f,5.1f,3.55f)+float3(cfg.settings.y*.009f,-cfg.settings.y*.003f,cfg.settings.y*.004f);
 noise=flow(q,ash);
 // v998: low cloud deck just above the terrain, with mild noise-driven lift.
 float deck=mix(.022f,.042f,smoothstep(.18f,.82f,noise));
 float radial=(h-deck)/.021f;
 if(abs(radial)>2.1f)return 0.f;
 float body=exp(-radial*radial*1.75f)*(1.f-smoothstep(1.55f,2.1f,abs(radial)));
 float vertical=smoothstep(.0018f,.009f,h)*(1.f-smoothstep(.065f,.085f,h));
 return smoothstep(.22f,.62f,ground.g+.48f*(noise-.5f))*smoothstep(.29f,.70f,noise)*body*vertical;
}
// Fixed world-space integration cells. Depth clips the weight, not the
// locations of all preceding samples. No frame-dependent jitter or history.
inline void accumulate(float3 p,float ds,thread float3& light,thread float& total,constant SmokeU& cfg,constant float4* wakeRows,texture3d<float> ash,texture2d<float,access::read> relief){
  // Swept displacement: strong clearance, rolled-up side lobes,
  // and a downstream plume transported from the actual upstream cloud.
  float best=0.f,cut=0.f,pull=0.f;float3 displaced=p,source=p;
  float3 bestPath=float3(0.f),bestCenter=p,bestDelta=float3(0.f);
  float bestAge=0.f,bestStrength=0.f,bestGrowth=0.f,bestRR=0.f,bestLen2=0.f,bestDt=0.f;
  if(int(cfg.settings.x)>0&&insideWake(p,0,wakeRows))for(int block=0;block<6;block++){
   if(block*4>=int(cfg.settings.x))break;
   if(!insideWake(p,block+1,wakeRows))continue;
   for(int k=0;k<4;k++){
   int j=block*4+k;if(j>=int(cfg.settings.x))break;
   float4 from=wakeRows[j],to=from;
   if(j+1<int(cfg.settings.x))to=wakeRows[j+1];
   float3 path=to.xyz-from.xyz;float len2=dot(path,path);
   float u=clamp(dot(p-from.xyz,path)/max(len2,.0000001f),0.f,1.f);
   float3 center=mix(from.xyz,to.xyz,u),delta=p-center;float rr2=dot(delta,delta);
   if(rr2>=.235f*.235f)continue;
   float rr=sqrt(rr2);
   float age=mix(from.w,to.w,u);
   float strength=1.f-smoothstep(.65f,5.2f,age);
   float growth=smoothstep(0.f,.75f,age);
   float core=mix(.069f,.103f,growth)*strength;
   float reach=.19f+.045f*growth;
   if(rr>=reach||core<.0001f)continue;
   float shift=core*1.12f*(1.f-smoothstep(core*.85f,reach,rr));
   float influence=shift*(1.f-smoothstep(.16f,.235f,rr));
   float opening=(1.f-smoothstep(core*.70f,core*1.32f,rr))*strength;
   cut=max(cut,opening);
   if(influence>best){
    best=influence;displaced=p-delta*(min(shift,rr*.90f)/max(rr,.0001f));
    bestPath=path;bestCenter=center;bestDelta=delta;
    bestAge=age;bestStrength=strength;bestGrowth=growth;bestRR=rr;bestLen2=len2;bestDt=to.w-from.w;
   }
  }
  }
  // Evaluate the expensive transport and eddy only once for the winning segment.
  // Newer-to-older samples encode the actual flight tangent.
  if(bestLen2>.000004f){
   float3 tangent=-bestPath*rsqrt(bestLen2),normal=normalize(bestCenter);
   tangent=normalize(tangent-normal*dot(tangent,normal));
   float3 side=normalize(cross(normal,tangent));
   float motion=clamp(sqrt(bestLen2)/max(.025f,bestDt)*2.5f,.25f,1.f);
   float along=dot(bestDelta,tangent),lateral=dot(bestDelta,side),vertical=dot(bestDelta,normal);
   float roll=sin(along*29.f+bestAge*3.1f+dot(bestCenter,float3(13.f,19.f,23.f)));
   float eddy=.034f*roll*bestStrength;
   float travel=(.115f+.19f*smoothstep(0.f,1.15f,bestAge))*motion*bestStrength;
   float lx=(abs(lateral)-.073f-.025f*bestGrowth)/.062f,ly=vertical/.075f;
   float lane=exp(-lx*lx-ly*ly);
   pull=lane*bestStrength*motion*smoothstep(-.18f,-.045f,along)*(1.f-smoothstep(.08f,.16f,along));
   float3 upstream=p-tangent*travel-side*(lateral*.58f+eddy)-normal*(vertical*.36f+eddy*.5f);
   float3 un=normalize(upstream);
   float originalHeight=length(p)-terrainCloud(p,relief).r;
   source=un*(terrainCloud(un,relief).r+clamp(originalHeight+eddy*.14f,.005f,.076f));
   displaced+=side*eddy*(1.f-smoothstep(.10f,.22f,bestRR));
  }
  float actualHeight=length(p)-terrainCloud(p,relief).r;
  if(actualHeight<.0015f||actualHeight>.085f)return;
  if(best>0.f){float3 dn=normalize(displaced);displaced=dn*(terrainCloud(dn,relief).r+actualHeight);}
  float a=0.f;float vapor=cloudDensity(displaced,a,cfg,ash,relief)*(1.f-cut*.995f);
  if(pull>.005f){
   float na;float entrained=cloudDensity(source,na,cfg,ash,relief)*pull*.95f;
   vapor+=entrained;a=max(a,na*pull);
  }
  if(vapor<.001f)return;
  float sunlit=smoothstep(-.37f,.65f,dot(normalize(p),normalize(cfg.sun.xyz)));
  float3 scatter=mix(float3(.28f,.29f,.32f),float3(.70f,.72f,.76f),sunlit)*(.52f+.70f*a);
  float opacity=(1.f-total)*(1.f-exp(-48.f*ds*vapor));
  light+=scatter*opacity;total+=opacity;
}
inline void marchShell(float3 org,float3 d,float closest,float begin,float end,thread float3& light,thread float& total,constant SmokeU& cfg,constant float4* wakeRows,texture3d<float> ash,texture2d<float,access::read> relief){
 const float stepSize=.014f;
 if(end<=begin)return;
 // Anchor the grid at the closest point on the ray. Partial cells have a
 // continuous contribution when the visible interval grows or shrinks.
 float grid=closest+floor((begin-closest)/stepSize)*stepSize;
 for(int i=0;i<192;i++){
  float cell=grid+float(i)*stepSize;
  if(cell>=end)break;
  float lo=max(begin,cell),hi=min(end,cell+stepSize);
  if(hi>lo)accumulate(org+d*(cell+.5f*stepSize),hi-lo,light,total,cfg,wakeRows,ash,relief);
 }
}
fragment float4 np1160SmokeVolume(SmokeQuad in [[stage_in]],constant SmokeU& cfg [[buffer(1)]],constant float4* wakeRows [[buffer(2)]],depth2d<float> depths [[texture(0)]],texture3d<float> ash [[texture(1)]],texture2d<float,access::read> relief [[texture(2)]]){
 float2 uv=in.uv;
 float3x3 view=float3x3(cfg.inverseView[0].xyz,cfg.inverseView[1].xyz,cfg.inverseView[2].xyz);
 float3 local=normalize(float3(float2(uv.x*2.f-1.f,1.f-uv.y*2.f)*cfg.lens.xy,-1.f));
 float3 d=normalize(view*local),org=cfg.eyeRadius.xyz/cfg.eyeRadius.w;
 float b=dot(org,d),dist2=max(0.f,dot(org,org)-b*b);
 float outer=max(1.10f,cfg.settings.z+.085f),inner=.87f;
 float disc=outer*outer-dist2;
 if(disc<=0.f){return float4(0.f);}
 float span=sqrt(disc),start=max(0.f,-b-span),end=-b+span;
 float dep=depths.sample(smokeDepth,uv);
 float z=cfg.lens.z*1600.f/(1600.f-dep*(1600.f-cfg.lens.z));
 end=min(end,z/max(.01f,-local.z)/cfg.eyeRadius.w);
 if(end<=start){return float4(0.f);}
 float3 light=float3(0.f);float total=0.f;
 float innerDisc=inner*inner-dist2;
 if(innerDisc>0.f){
  float gap=sqrt(innerDisc);
  marchShell(org,d,-b,start,min(end,-b-gap),light,total,cfg,wakeRows,ash,relief);
  marchShell(org,d,-b,max(start,-b+gap),end,light,total,cfg,wakeRows,ash,relief);
 }else marchShell(org,d,-b,start,end,light,total,cfg,wakeRows,ash,relief);
 return float4(light,total);
}
#endif
