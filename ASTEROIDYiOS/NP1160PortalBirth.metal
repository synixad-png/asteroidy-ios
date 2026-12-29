#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct PortalBirthU{float4x4 vp;float4 originScale,rightAge,upHeight,normalMode,eyeLens,forwardPoint;};
struct PortalBirthV{float4 position [[position]];float3 color;float alpha,edge;};
struct PortalSpawnV{float4 position [[position]];float3 rgb;float opacity;float size [[point_size]];};
float3 portalBirthPath(float t,float4 s){
 float q=clamp(t,0.f,1.f),a=s.x*6.2831853f+(1.f-q)*(2.f+s.y*3.f),r=(.18f+.48f*s.y)*pow(1.f-q,1.28f);
 return float3(cos(a)*r,sin(a)*r,.035f+(.46f+.44f*s.z)*pow(1.f-q,.9f));
}
float3 portalBirthRotate(float3 p,float a,float b){
 p=float3(p.x,p.y*cos(a)-p.z*sin(a),p.y*sin(a)+p.z*cos(a));
 return float3(p.x*cos(b)+p.z*sin(b),p.y,-p.x*sin(b)+p.z*cos(b));
}
float4 portalBirthProject(float3 p,constant PortalBirthU &u){
 return u.vp*float4(u.originScale.xyz+u.originScale.w*(u.rightAge.xyz*p.x+u.upHeight.xyz*p.y+u.normalMode.xyz*p.z),1.f);
}
vertex PortalBirthV np1160PortalBirthVertex(uint i [[vertex_id]],device const float *data [[buffer(0)]],constant PortalBirthU &u [[buffer(1)]]){
 const device float *src=data+i*10;float4 seed=float4(src[0],src[1],src[2],src[3]);
 float3 shape=float3(src[4],src[5],src[6]),normal=float3(src[7],src[8],src[9]),eye=u.eyeLens.xyz,p;
 float age=u.rightAge.w,mode=u.normalMode.w,a=seed.x*6.2831853f,r=seed.y,k=seed.z;
 PortalBirthV out;out.alpha=0.f;out.edge=0.f;
 if(mode<.5f){
  float start=.04f+.76f*k,t=(age-start)/(1.42f-start),q=t-shape.x*(.10f+.16f*r);
  float fade=smoothstep(0.f,.09f,q)*(1.f-smoothstep(.90f,1.f,q)),w=(.0013f+.003f*r)*(1.f-shape.x*.9f);
  float3 c=portalBirthPath(q,seed),tangent=portalBirthPath(q+.008f,seed)-portalBirthPath(q-.008f,seed);
  float3 side=cross(tangent,eye-c);side/=max(.000001f,length(side));p=c+side*shape.y*w;
  out.alpha=fade*(1.f-shape.x)*step(start,age)*(1.f-step(1.48f,age))*(.45f+.40f*r);
  out.color=mix(float3(.30f,.54f,1.f),float3(.85f,.91f,1.f),pow(r,2.f));out.edge=shape.y;
 }else{
  float t=age-1.42f-k*.14f,q=max(0.f,t),v=.13f+.43f*r,rad=.022f+.075f*k+v*q;
  float lift=(.33f+.65f*k)*q-.48f*q*q,life=1.f-smoothstep(1.f,1.8f,q),sc=(.006f+.026f*r*r)*life;
  float3 c=float3(cos(a)*rad,sin(a)*rad,.025f-.13f*rad*rad+lift);
  float3 nn=portalBirthRotate(normal,q*(3.f+r*7.f)+a,q*(2.f+k*5.f));
  p=c+portalBirthRotate(shape,q*(3.f+r*7.f)+a,q*(2.f+k*5.f))*sc;
  float lit=.19f+.81f*max(0.f,dot(nn,normalize(float3(-.6f,.8f,1.f)))),heat=exp(-q*3.6f);
  out.color=mix(float3(.12f,.13f,.14f),float3(.39f,.36f,.33f),r)*lit+
   float3(.98f,.34f,.06f)*heat*(.16f+.42f*max(0.f,dot(nn,normalize(float3(-c.xy,.05f)))));
  out.alpha=step(0.f,t)*step(.001f,lift+.018f)*step(.015f,life);
 }
 out.position=portalBirthProject(p,u);return out;
}
fragment float4 np1160PortalBirthFragment(PortalBirthV in [[stage_in]],constant PortalBirthU &u [[buffer(1)]]){
 float a=in.alpha;if(u.normalMode.w<.5f)a*=pow(max(0.f,1.f-abs(in.edge)),1.6f);
 if(a<.003f)discard_fragment();return float4(in.color,a);
}
vertex PortalSpawnV np1160PortalSpawnVertex(uint i [[vertex_id]],device const float4 *data [[buffer(0)]],constant PortalBirthU &u [[buffer(1)]]){
 float4 seed=data[i];float age=u.rightAge.w,a=seed.x*6.2831853f,r=seed.y,k=seed.z,kind=floor(seed.w),tail=fract(seed.w)*4.f;
 float3 p=float3(0,0,.035f);float life=0.f,size=.01f;
 PortalSpawnV out;
 if(kind<.5f){float start=.08f+.72f*k,span=max(.22f,1.42f-start),t=clamp((age-start)/span,0.f,1.f),q=clamp(t-tail*.06f,0.f,1.f);
  float spiral=a+(1.f-q)*(1.9f+1.7f*r),rad=(.18f+.43f*r)*pow(1.f-q,1.55f),fall=(.55f+.35f*k)*pow(1.f-q,1.08f);
  p+=float3(cos(spiral)*rad,sin(spiral)*rad,fall);life=step(start,age)*(1.f-smoothstep(.82f,1.f,q))*(1.f-step(1.50f,age))*(1.f-tail*.18f);
  size=.0025f+.0045f*r;out.rgb=mix(float3(.20f,.42f,.92f),float3(.52f,.18f,.76f),.35f+.45f*r);
 }else if(kind<1.5f){float t=age-1.42f-k*.12f,q=max(t,0.f),rad=.02f+(.11f+.26f*r)*q,lift=(.28f+.55f*k)*q-.40f*q*q,drift=.12f*q*q;
  p+=float3(cos(a)*rad+sin(a*2.1f)*drift*.15f,sin(a)*rad+cos(a*1.7f)*drift*.15f,max(.01f,lift));
  life=step(0.f,t)*(1.f-smoothstep(.18f,1.25f,q));size=.0025f+.007f*r;out.rgb=mix(float3(.34f,.31f,.30f),float3(.92f,.58f,.26f),pow(1.f-k,.7f));
 }else{float t=age-1.42f;life=step(0.f,t)*exp(-max(0.f,t)*6.5f);size=.045f+.07f*max(t,0.f);out.rgb=mix(float3(1.f,.92f,.84f),float3(.56f,.72f,.98f),.55f);p.z+=.018f;}
 float z=dot(p-u.eyeLens.xyz,u.forwardPoint.xyz);out.opacity=life*step(.002f,z)*.65f;
 out.position=portalBirthProject(p,u);out.size=clamp(size*u.upHeight.w*u.eyeLens.w/max(.02f,z),1.f,u.forwardPoint.w);return out;
}
fragment float4 np1160PortalSpawnFragment(PortalSpawnV in [[stage_in]],float2 uv [[point_coord]]){
 float d=length(uv*2.f-1.f),core=exp(-d*d*6.f),fringe=1.f-smoothstep(.42f,1.f,d);
 float a=(core*.45f+fringe*.55f)*in.opacity;if(a<.003f)discard_fragment();return float4(in.rgb,a);
}
#endif
