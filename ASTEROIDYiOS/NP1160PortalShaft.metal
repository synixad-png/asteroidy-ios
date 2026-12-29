#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct PortalShaftU{float4x4 vp;float4 originScale,rightFormation,upAge,normalKind,eyeClock,membraneStyle,portalSize;};
struct PortalShaftV{float4 position [[position]];float3 wp,wn;float2 tc;float4 tint;};
constexpr sampler portalSampler1160(address::clamp_to_edge,filter::linear);
inline PortalShaftV portalShaftVertex1160(float3 p,float3 n,float2 uv,float4 color,constant PortalShaftU& u){
 float kind=u.normalKind.w,formation=u.rightFormation.w;
 PortalShaftV out;
 out.wp=kind>3.5f&&kind<4.5f?float3(p.xy*(u.membraneStyle.y/.177f)*formation,u.membraneStyle.x):float3(p.xy*formation,p.z);
 out.wn=normalize(float3(n.xy/max(formation,.0001f),n.z));out.tc=uv;out.tint=color;
 float3 world=u.originScale.xyz+u.originScale.w*(u.rightFormation.xyz*out.wp.x+u.upAge.xyz*out.wp.y+u.normalKind.xyz*out.wp.z);
 out.position=u.vp*float4(world,1.f);return out;
}
vertex PortalShaftV np1160PortalShaftVertex(uint i [[vertex_id]],device const float* src [[buffer(0)]],constant PortalShaftU& u [[buffer(1)]]){
 const device float* p=src+i*12;
 return portalShaftVertex1160(float3(p[0],p[1],p[2]),float3(p[3],p[4],p[5]),float2(p[6],p[7]),float4(p[8],p[9],p[10],p[11]),u);
}
vertex PortalShaftV np1160PortalRimVertex(uint i [[vertex_id]],device const packed_float3* pos [[buffer(0)]],constant PortalShaftU& u [[buffer(1)]],device const packed_float3* nor [[buffer(2)]],device const float2* uv [[buffer(3)]]){
 return portalShaftVertex1160(float3(pos[i]),float3(nor[i]),uv[i],float4(1.f),u);
}
fragment float np1160PortalMaskFragment(){return 1.f;}
struct PortalWarpU{float4 sizeLens,eyeClock,rightAmount,upInside,forwardBirth,planeRadiusExact;};
struct PortalScreenV{float4 position [[position]];float2 uv;};
fragment float4 np1160PortalSceneCopy(PortalScreenV in [[stage_in]],texture2d<float> scene [[texture(0)]]){
 return scene.read(uint2(in.position.xy));
}
fragment float4 np1160PortalShaftFragment(PortalShaftV in [[stage_in]],constant PortalShaftU& u [[buffer(1)]],texture2d<float> destination [[texture(0)]],texture2d<float> rimBase951 [[texture(1)]],texture2d<float> rimRm951 [[texture(2)]],texture2d<float> rimNormal951 [[texture(3)]]){float3 n=normalize(in.wn),v=normalize(u.eyeClock.xyz-in.wp);float3 key=normalize(float3(-.6f,.8f,1.f));float lit=.19f+.81f*max(0.f,dot(n,key));float3 col;
// Cut only the opening of the active shaft in the planet draw, not the source GLB.
float shaftDepth=0.f-in.wp.z;
float radius=length(in.wp.xy);float cutRadius=.224f*u.rightFormation.w;
if(u.normalKind.w<1.5f && u.rightFormation.w>0.f && shaftDepth<.70f && radius<cutRadius)discard_fragment();
if(u.normalKind.w>=1.5f && u.rightFormation.w<=0.f)discard_fragment();


float dist=length(in.wp-float3(0.f,0.f,0.f));float spill=1.f*exp(-dist*dist*11.f)*.75f;
if(u.normalKind.w<.5f){col=rimBase951.sample(portalSampler1160,in.tc).rgb*lit+float3(.04f,.40f,.65f)*spill;}
else if(u.normalKind.w<1.5f){col=in.tint.rgb*(.25f+lit*.95f)+float3(.06f,.48f,.75f)*spill;
 if(u.membraneStyle.z>.5f&&u.membraneStyle.z<2.5f){float3 refl=reflect(-v,n);float band=pow(.5f+.5f*sin(refl.x*11.f+refl.z*7.f),7.f);float shine=pow(max(0.f,dot(n,normalize(key+v))),32.f);col=in.tint.rgb*(.07f+.45f*lit+.60f*band)+float3(.45f,.58f,.72f)*shine*.8f+float3(.06f,.36f,.60f)*spill;}
 if(u.membraneStyle.z>3.5f&&u.membraneStyle.z<4.5f)col=in.tint.rgb*(.5f+.5f*lit)+float3(.14f,.29f,.45f)*spill;
 if(u.membraneStyle.z>4.5f&&u.membraneStyle.z<5.5f){float vein=pow(.5f+.5f*sin(16.f*in.wp.x+13.f*in.wp.y+u.eyeClock.w*1.1f),15.f);col=in.tint.rgb*(.5f+lit)+float3(.025f,.48f,.63f)*vein*.45f+float3(.04f,.40f,.65f)*spill;}}
else if(u.normalKind.w<2.5f){float spec=pow(max(0.f,dot(n,normalize(key+v))),26.f);col=in.tint.rgb*(.25f+lit)+spec*.24f+float3(.08f,.58f,.85f)*spill*.5f;}
else if(u.normalKind.w<3.5f){float seg=.35f+.65f*pow(.5f+.5f*sin(in.tc.x*6.283185f*6.f-u.eyeClock.w*2.f),5.f);col=in.tint.rgb*(.18f+1.f*seg*1.35f);}
else if(u.normalKind.w<4.5f){float2 q=in.tc*2.f-1.f;float r=length(q),a=atan2(q.y,q.x+.00001f);float t=u.eyeClock.w;float bend=a+1.6f*log(1.f+r*3.f)+.19f*sin(r*15.f-t*2.f);float fil=pow(.5f+.5f*sin(bend*8.f-r*24.f+t*2.6f),7.f);float shell=pow(.5f+.5f*sin(r*38.f+sin(a*4.f)*2.f+t*4.f),12.f);float rim=exp(-pow((r-.78f)*7.f,2.f));float center=smoothstep(.04f,.40f,r);float3 hue=mix(float3(.39f,.075f,.9f),float3(.04f,.65f,.95f),.5f+.5f*sin(bend*2.f+t*.75f));float3 energy=hue*(fil*.85f+shell*.30f)*center+hue*rim*.22f;float3 through=destination.sample(portalSampler1160,in.position.xy/u.portalSize.xy).rgb;col=mix(float3(.008f,.009f,.025f)+1.f*energy,through+1.f*energy*.15f*smoothstep(.001f,.08f,u.eyeClock.xyz.z-in.wp.z),u.membraneStyle.w*smoothstep(.12f,.85f,u.rightFormation.w));}
else if(u.normalKind.w>8.5f){
 // Tangent frame reconstructed from the original UVs; no generated mesh or texture.
 float3 dp1=dfdx(in.wp),dp2=(-dfdy(in.wp));float2 du1=dfdx(in.tc),du2=(-dfdy(in.tc));
 float3 t=dp1*du2.y-dp2*du1.y,b=dp2*du1.x-dp1*du2.x;float det=du1.x*du2.y-du1.y*du2.x;
 if(abs(det)>1e-10 && dot(t,t)>1e-12 && dot(b,b)>1e-12){t=normalize((t-n*dot(n,t))*sign(det));b=normalize((b-n*dot(n,b))*sign(det));float3 m=rimNormal951.sample(portalSampler1160,in.tc).xyz*2.f-1.f;n=normalize(t*m.x+b*m.y+n*m.z);}
 float3 base=rimBase951.sample(portalSampler1160,in.tc).rgb;float2 rm=rimRm951.sample(portalSampler1160,in.tc).gb;float rough=clamp(rm.x,.08f,1.f);float metal=rm.y;float nd=max(0.f,dot(n,key));float spec=pow(max(0.f,dot(n,normalize(key+v))),mix(96.f,6.f,rough));
 col=base*(.32f+.68f*nd)*(1.f-metal*.20f)+mix(float3(.18f),base,metal)*spec*(.30f+.55f*(1.f-rough))+float3(.04f,.24f,.38f)*spill*.35f;
 }
else if(u.normalKind.w>=7.f){float dep=clamp((0.f-in.wp.z)/(u.membraneStyle.z>3.5f&&u.membraneStyle.z<4.5f?.207f:.62f),0.f,1.f);float3 inward=normalize(float3(-in.wp.xy,.0001f));float nd=max(0.f,dot(n,inward));float shine=pow(max(0.f,dot(n,normalize(v+inward))),24.f);float3 refl=reflect(-v,n);float band=pow(.5f+.5f*sin(refl.x*9.f+refl.z*13.f+u.eyeClock.w*.30f),6.f);float pulse=.5f+.5f*sin(dep*24.f-u.eyeClock.w*3.f);float illumination=.35f+.55f*exp(-dep*3.f)+.30f*nd;col=in.tint.rgb*illumination+float3(.06f,.23f,.44f)*spill;
 if(u.membraneStyle.z>.5f&&u.membraneStyle.z<2.5f)col=in.tint.rgb*(.12f+.48f*band+.28f*illumination)+float3(.32f,.44f,.60f)*shine*.7f;
 if(u.normalKind.w>7.5f)col+=in.tint.rgb*(.6f+.6f*pulse)*1.f;
 if(u.membraneStyle.z>3.5f&&u.membraneStyle.z<4.5f)col=in.tint.rgb*(.55f+.45f*pulse);
 if(u.membraneStyle.z>5.5f)col=in.tint.rgb*(.5f+.45f*nd+.2f*exp(-dep*2.f));
 }else { // Same real hexagonal armor as NEW HOME, with depth and moving reflected energy.
 float dep=clamp((0.f-in.wp.z)/.62f,0.f,1.f);float ang=atan2(in.wp.y,in.wp.x+.00001f);float3 inward=normalize(float3(-in.wp.xy,.0001f));float rim=pow(.5f+.5f*sin(ang*3.f+u.eyeClock.w*1.6f-dep*7.f),3.f);float sweep=pow(.5f+.5f*cos(dep*22.f-u.eyeClock.w*3.2f+sin(ang*2.f)*1.5f),12.f);
 float3 energy=mix(float3(.36f,.055f,.62f),float3(.035f,.48f,.70f),rim);float diffuse=max(0.f,dot(n,inward));float spec=pow(max(0.f,dot(n,normalize(v+inward))),18.f);float mouth=exp(-dep*7.f);float fall=.16f+.55f*mouth+.45f*dep*dep;
 if(u.normalKind.w<5.5f)col=in.tint.rgb*(.38f+diffuse*.45f)*fall+1.f*float3(.32f,.048f,.009f)*(.55f+.35f*sweep);
 else col=in.tint.rgb*(.35f+.70f*mouth+.38f*diffuse)+energy*1.f*(.11f+.45f*sweep)*(.40f+.60f*diffuse)+energy*spec*.32f*1.f;
}
// Birth lighting is applied to the actual textured surface, using its normals.
if(u.upAge.w>=0.f && u.upAge.w<4.10f){
 float t=u.upAge.w-1.42f,dt=max(0.f,t);float hit=step(0.f,t);float fade=1.f-smoothstep(2.65f,4.10f,u.upAge.w);
 float pre=smoothstep(.15f,1.20f,u.upAge.w)*(1.f-smoothstep(1.33f,1.42f,u.upAge.w));
 float ang=atan2(in.wp.y,in.wp.x+.00001f);float rough=sin(ang*13.f+radius*45.f)*.012f+sin(ang*29.f-radius*31.f)*.007f;
 float r=radius+rough;float front=.035f+.69f*(1.f-exp(-dt*1.35f));
 float wave=hit*exp(-pow((r-front)/(.024f+.035f*dt),2.f))*exp(-dt*2.7f);
 float edge=hit*exp(-pow((r-(.224f*u.rightFormation.w+.012f))/.032f,2.f))*fade;
 float flash=hit*exp(-dt*13.f);float after=hit*exp(-dt*2.15f);
 float3 delta=float3(0.f,0.f,0.f+.13f)-in.wp;float dist2=dot(delta,delta);float incidence=max(.05f,dot(n,normalize(delta+float3(0.f,0.f,.0001f))));
 float atten=.035f/(.035f+dist2);float face=smoothstep(-.65f,-.12f,in.wp.z-0.f);
 float3 cold=float3(.39f,.66f,1.f),hot=float3(1.f,.43f,.12f);float detail=.55f+.45f*clamp(dot(col,float3(.299f,.587f,.114f))*2.f,0.f,1.f);
 if(u.normalKind.w<1.5f){float3 light=face*incidence*atten*(cold*pre*.8f+float3(1.f,.95f,.85f)*flash*3.1f+hot*after*.68f);col=col*(1.f+light*.85f)+light*.45f;col+=face*detail*(hot*edge*.48f+float3(.55f,.75f,1.f)*wave*.58f);}
 else {col+=atten*(cold*pre*.28f+float3(1.f,.94f,.83f)*flash*.9f+hot*after*.34f)+hot*edge*.30f;}
}
return float4(col,1.f);}
float portalHexD1160(float2 p){return max(abs(p.x),max(abs(.5f*p.x+.8660254f*p.y),abs(.5f*p.x-.8660254f*p.y)));}
inline float3 portalWarpSample1160(float2 p,texture2d<float> scene){return scene.sample(portalSampler1160,float2(clamp(p.x,.001f,.999f),1.f-clamp(p.y,.001f,.999f))).rgb;}
inline float portalAperture1160(float2 p,constant PortalWarpU& u){float2 ndc=p*2.f-1.f;float3 r=u.forwardBirth.xyz+u.rightAmount.xyz*ndc.x/u.sizeLens.z+u.upInside.xyz*ndc.y/u.sizeLens.w;float t=(0.f+.006f-u.eyeClock.xyz.z)/min(-.001f,r.z);return t>0.f?length(u.eyeClock.xyz.xy+r.xy*t)/.1656f:10.f;}
inline float portalCoverage1160(float2 p,texture2d<float> coverage897){return coverage897.sample(portalSampler1160,float2(clamp(p.x,.001f,.999f),1.f-clamp(p.y,.001f,.999f))).r;}
inline float3 portalSafeScene1160(float2 p,float2 base,constant PortalWarpU& u,texture2d<float> scene,texture2d<float> coverage897){if(u.planeRadiusExact.z>.5f){float valid=smoothstep(.55f,.98f,portalCoverage1160(p,coverage897));return portalWarpSample1160(mix(base,p,valid),scene);}float valid=1.f-smoothstep(.88f,.97f,portalAperture1160(p,u));return portalWarpSample1160(mix(base,p,mix(valid,1.f,u.upInside.w)),scene);}
fragment float4 np1160PortalWarpFragment(PortalScreenV in [[stage_in]],constant PortalWarpU& u [[buffer(0)]],texture2d<float> scene [[texture(0)]],texture2d<float> coverage897 [[texture(1)]]){float2 uv=in.uv;
 if(u.forwardBirth.w>=0.f && u.forwardBirth.w<3.18f){float3 c=float3(0.f,0.f,0.f+.018f)-u.eyeClock.xyz;float z=max(.03f,dot(c,u.forwardBirth.xyz));float2 center=.5f+.5f*float2(dot(c,u.rightAmount.xyz)*u.sizeLens.z,dot(c,u.upInside.xyz)*u.sizeLens.w)/z;float2 aspect=float2(u.sizeLens.x/u.sizeLens.y,1.f);float2 p=(uv-center)*aspect;float r=length(p);float2 dir=p/max(.0001f,r);float t=u.forwardBirth.w-1.42f,dt=max(0.f,t);float proj=.5f*u.sizeLens.w/z;float front=(.035f+.69f*(1.f-exp(-dt*1.35f)))*proj;float width=max(.012f,.065f*proj);float ring=exp(-pow((r-front)/width,2.f))*step(0.f,t)*exp(-dt*2.6f);float pre=smoothstep(.25f,1.35f,u.forwardBirth.w)*(1.f-smoothstep(1.42f,1.60f,u.forwardBirth.w));float pull=exp(-r*r/max(.001f,.12f*proj*proj))*pre;float fade=1.f-smoothstep(2.75f,3.18f,u.forwardBirth.w);float2 off=dir*(ring*.012f*sin((r-front)/width*2.4f)-pull*.009f)*u.rightAmount.w*fade/aspect;float3 base=portalWarpSample1160(uv+off,scene);float flash=step(0.f,t)*exp(-dt*15.f);float halo=exp(-r*r/max(.0002f,.028f*proj*proj));float3 glow=float3(.76f,.87f,1.f)*halo*flash*.27f*fade;return float4(base+glow*min(u.rightAmount.w,1.5f),1.f);}
 float2 ndc=uv*2.f-1.f;float3 ray=u.forwardBirth.xyz+u.rightAmount.xyz*ndc.x/u.sizeLens.z+u.upInside.xyz*ndc.y/u.sizeLens.w;float dz=ray.z;float plane=u.planeRadiusExact.z>.5f?u.planeRadiusExact.x:0.f;float rad=u.planeRadiusExact.z>.5f?u.planeRadiusExact.y:.1656f;float hit=clamp((plane-u.eyeClock.xyz.z)/min(-.001f,dz),-100.f,100.f);float2 q=(u.eyeClock.xyz.xy+ray.xy*hit)/rad;float mask=hit>0.f?1.f-smoothstep(.72f,.93f,portalAperture1160(uv,u)):0.f;mask=mix(mask,1.f,u.upInside.w);if(u.planeRadiusExact.z>.5f){mask=smoothstep(.50f,.99f,portalCoverage1160(uv,coverage897));}if(mask<=0.f)discard_fragment();float r=length(q);float2 p=(uv-.5f)*float2(u.sizeLens.x/u.sizeLens.y,1.f);float2 field=mix(q,p*2.f,u.upInside.w);float d=length(field),a=atan2(field.y,field.x+.00001f);float wave=sin(d*16.f-u.eyeClock.w*4.f+2.f*sin(a*5.f+u.eyeClock.w*.8f));float twist=.13f*sin(d*9.f-u.eyeClock.w*2.7f)+.055f*cos(a*3.f+u.eyeClock.w*2.f);float2 dir=field/max(.12f,d),tangent=float2(-dir.y,dir.x);float2 delta=(dir*(.12f*sin(d*9.f-u.eyeClock.w*3.1f)+.075f*wave)+tangent*twist)*u.rightAmount.w;
// Transform aperture-plane displacement back to screen pixels; u.upInside.w the shaft it becomes a full-view u.sizeLens.zw.
float projected=clamp(rad*u.sizeLens.w/max(.025f,abs(plane-u.eyeClock.xyz.z))*.5f,.005f,.35f);float scale=mix(projected,.13f,u.upInside.w);float2 aspect=float2(u.sizeLens.y/u.sizeLens.x,1.f);float2 off=delta*aspect*scale;float2 split=dir*aspect*scale*(.045f+.025f*wave)*u.rightAmount.w;float2 warped=uv+off;float3 rgb=float3(portalSafeScene1160(warped+split,uv,u,scene,coverage897).r,portalSafeScene1160(warped,uv,u,scene,coverage897).g,portalSafeScene1160(warped-split,uv,u,scene,coverage897).b);float ribbon=pow(.5f+.5f*sin(d*21.f-u.eyeClock.w*5.f+sin(a*4.f+u.eyeClock.w)*2.f),18.f);float envelope=exp(-d*d*.85f);float3 glow=mix(float3(.29f,.035f,.68f),float3(.025f,.43f,.80f),.5f+.5f*sin(a*3.f+u.eyeClock.w));rgb+=glow*ribbon*envelope*.26f*u.rightAmount.w;float3 base=portalWarpSample1160(uv,scene);return float4(mix(base,rgb,clamp(mask,0.f,1.f)),1.f);}
#endif
