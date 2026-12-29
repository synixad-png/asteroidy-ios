#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct TrophyU1160{
 float4 eye,right,up,forward,lensViewport,settings0,settings1,settings2,hallOrigin,hallAxis,hallRight,hallUp,mirrorInfo,portalCenter,portalNormal;
 float4 flyPosition[3],flyColor[3],boreasPos,boreasRGB,hasNeon;
};
struct TrophyV1160{
 float4 position [[position]];float pointSize [[point_size]];
 float3 world,normal,info,ray;float2 tex,morphDir;
 float depth,morphStretch;float3 aetherBary,aetherDir;
};
constexpr sampler trophySampler1160(address::clamp_to_edge,filter::linear);
inline float trophyMod1160(float a,float b){return a-b*floor(a/b);}
float trophy1160_hash(float n){return fract(sin(n*127.1f+78.233f)*43758.5453f);}// Five coherent layer motions adapted to the local tube frame (not the spherical GLB tracks).
inline float3 trophy1160_morphOffset(float t,float2 uv,float3 meta,constant TrophyU1160& uni){
 if(uni.settings1.w>.5f){float a=uv.x*6.2831853f,s=uv.y*166.f,layer=trophyMod1160(meta.z,5.f);float3 radial=uni.hallRight.xyz*cos(a)+uni.hallUp.xyz*sin(a),around=cross(uni.hallAxis.xyz,radial);float phase=layer*1.41f,dir=trophyMod1160(layer,2.f)<.5f?1.f:-1.f;return around*(dir*(1.25f+.28f*layer)*sin(t*(.72f+.12f*layer)+phase+s*.028f))+radial*(.55f*sin(t*1.6f+s*.17f+a*3.f+phase))+uni.hallAxis.xyz*(.65f*sin(t*.94f+phase+s*.04f));}

 float s=uv.y*240.f,k=6.28318530718f/120.f,a=uv.x*6.28318530718f,layer=trophyMod1160(meta.z,5.f);
 float3 tangent=normalize(float3(14.f*k*cos(2.f*k*s+2.6f)+4.2f*k*cos(3.f*k*s+3.2f),7.f*k*cos(k*s+3.f)+6.6f*k*cos(3.f*k*s+2.6f),1.f));
 float3 r=normalize(cross(float3(0.f,1.f,0.f),tangent)),u=cross(tangent,r),radial=r*cos(a)+u*sin(a),around=cross(tangent,radial);
 float phase=layer*1.41f,dir=trophyMod1160(layer,2.f)<.5f?1.f:-1.f;
 float angle=dir*(.18f+.035f*layer)*sin(t*(.72f+.12f*layer)+phase+s*.028f)+.06f*sin(t*1.3f+s*.07f+phase);
 float radius=4.8f+.08f+.20f*layer;
 float swell=.14f*sin(t*1.6f+s*.17f+a*3.f+phase)+.055f*cos(t*2.1f-a*5.f+s*.23f);
 return (radial*(cos(angle)-1.f)+around*sin(angle))*radius-radial*swell+tangent*(.28f*sin(t*.94f+phase+s*.04f));
}
vertex TrophyV1160 np1160TrophyVertex(uint id [[vertex_id]],device const packed_float3* positions [[buffer(0)]],device const packed_float3* normals [[buffer(1)]],device const packed_float3* metas [[buffer(2)]],device const float2* uvs [[buffer(3)]],device const packed_float3* emissive [[buffer(4)]],constant TrophyU1160& uni [[buffer(5)]]){TrophyV1160 out;float3 p=positions[id],n=normals[id],meta=metas[id],eLight=uni.hasNeon.x>.5f?float3(emissive[id]):float3(0.f);float2 uv=uvs[id];float3 q=p;float3 drawNormal=n;float h=trophy1160_hash(meta.z);if(uni.settings0.y>.5f&&uni.settings0.y<1.5f){float3 z=p-uni.hallOrigin.xyz;float breathe=.34f*sin(uni.settings0.x*2.7f+dot(z,float3(.8f,1.3f,.7f)))+.12f*sin(uni.settings0.x*1.1f+dot(z,float3(-.5f,.9f,.23f)));float ripple=.045f*sin(dot(z,float3(1.7f,-.9f,1.1f))+uni.settings0.x*2.8f)+.035f*cos(dot(z,float3(.4f,1.2f,-1.3f))-uni.settings0.x*1.9f);q+=n*(min(meta.x,2.4f)*breathe+ripple)*uni.settings0.z;}if(uni.settings0.y>2.5f&&uni.settings0.y<3.5f&&meta.y>9.5f&&meta.y<17.5f){q+=n*.34f*pow(.5f+.5f*sin(uni.settings0.x*1.55f+h*6.283f),4.f)*uni.settings0.z;}if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f){float3 cur=trophy1160_morphOffset(uni.settings0.x,uv,meta,uni);q+=cur*uni.settings0.z;if(uni.settings1.z>=0.f)q+=(trophy1160_morphOffset(uni.settings1.x,uv,meta,uni)-cur)*uni.settings1.y*uni.settings0.z;}out.aetherBary=float3(meta.x<.5f?1.f:0.f,meta.x>.5f&&meta.x<1.5f?1.f:0.f,meta.x>1.5f?1.f:0.f);out.aetherDir=float3(0.f,0.f,1.f);if(uni.settings0.y>2.5f&&uni.settings0.y<3.5f)out.aetherDir=eLight;
if(uni.settings0.y>4.5f&&uni.settings0.y<5.5f&&uni.settings1.w>.5f){float ss=uv.y*166.f,a=uv.x*6.2831853f;out.aetherDir=float3(cos(a)*cos(ss*.085f),sin(a)*cos(ss*.085f),sin(ss*.085f));if(meta.y<1.5f)q+=n*.09f*sin(dot(p-uni.hallOrigin.xyz,float3(.38f,.47f,.49f))-uni.settings0.x*1.2f)*uni.settings0.z;else if(meta.y<2.5f){float g=smoothstep(0.f,34.f,ss),cap=ss>126.f?sqrt(max(0.f,1.f-pow((ss-126.f)/40.f,2.f))):1.f;float wave=1.f+.60f*(.075f*sin(3.f*a+ss*.053f)+.045f*cos(5.f*a-ss*.071f)+.035f*sin(8.f*a+ss*.12f));float W=mix(4.8f,55.f*(.92f+.08f*sin(ss*.046f)),g)*cap,H=mix(4.8f,38.f*(.94f+.06f*cos(ss*.061f)),g)*cap;float3 radial=normalize(uni.hallRight.xyz*cos(a)+uni.hallUp.xyz*sin(a));float3 center=uni.hallOrigin.xyz+uni.hallAxis.xyz*ss+uni.hallRight.xyz*(cos(a)*W*(1.f+(wave-1.f)*g)+g*cap*5.f*sin(ss*.032f))+uni.hallUp.xyz*(sin(a)*H*(1.f+(wave-1.f)*g)+g*cap*3.f*sin(ss*.049f))-radial*.95f;float spin=uni.settings0.x*(.12f+.18f*h)*uni.settings0.z;float3 local=p-center;q=center+local*cos(spin)+cross(radial,local)*sin(spin)+radial*dot(radial,local)*(1.f-cos(spin));drawNormal=n*cos(spin)+cross(radial,n)*sin(spin)+radial*dot(radial,n)*(1.f-cos(spin));}}
else if(uni.settings0.y>4.5f&&uni.settings0.y<5.5f){float ss=uv.y*240.f,a=uv.x*6.28318530718f,k=6.28318530718f/120.f;out.aetherDir=float3(cos(a)*cos(ss*.085f),sin(a)*cos(ss*.085f),sin(ss*.085f));float3 d=out.aetherDir;
 if(meta.y<1.5f){float rippleA=sin(d.x*8.f+d.y*5.5f-uni.settings0.x*.58f)*cos(d.z*7.5f-d.x*2.6f+uni.settings0.x*.31f),rippleB=sin(d.y*10.5f+d.z*8.8f+uni.settings0.x*.43f)*cos(d.x*6.4f-uni.settings0.x*.24f);q-=n*4.8f*(rippleA*.0055f+rippleB*.0025f)*uni.settings0.z;}
 else if(meta.y<2.5f){float3 center=float3(10.f*sin(2.f*k*ss+3.1f)+2.4f*sin(3.f*k*ss+3.7f),5.5f*sin(k*ss+3.5f)+1.8f*sin(3.f*k*ss+3.1f),ss);float3 f=normalize(float3(20.f*k*cos(2.f*k*ss+3.1f)+7.2f*k*cos(3.f*k*ss+3.7f),5.5f*k*cos(k*ss+3.5f)+5.4f*k*cos(3.f*k*ss+3.1f),1.f));float3 r=normalize(cross(float3(0.f,1.f,0.f),f)),u=cross(f,r);float3 radial=r*cos(a)+u*sin(a),around=cross(f,radial);center+=radial*3.97f;float spin=uni.settings0.x*(.10f+.21f*h)*uni.settings0.z;float3 local=p-center;float3 rot=local*cos(spin)+cross(radial,local)*sin(spin)+radial*dot(radial,local)*(1.f-cos(spin));drawNormal=n*cos(spin)+cross(radial,n)*sin(spin)+radial*dot(radial,n)*(1.f-cos(spin));q=center+rot+around*.24f*sin(uni.settings0.x*.43f+h*6.28f)*uni.settings0.z+radial*.12f*sin(uni.settings0.x*.71f+h*6.28f)*uni.settings0.z;}
}float3 v=q-uni.eye.xyz;float z=dot(v,uni.forward.xyz);out.world=q;out.normal=drawNormal;out.info=meta;out.tex=uv;out.depth=z;out.ray=normalize(-v);float nearP=.09f,farP=750.f;out.position=float4(dot(v,uni.right.xyz)*uni.lensViewport.x,dot(v,uni.up.xyz)*uni.lensViewport.y,((farP+nearP)/(farP-nearP))*z-2.f*farP*nearP/(farP-nearP),z);out.pointSize=clamp((uni.settings0.w>.5f?2.4f:28.f/max(z,.2f))*(.7f+1.1f*h),1.f,9.f);if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f){float spread=uni.settings1.w>.5f?116.f:43.f;out.pointSize=clamp((uni.settings0.w>.5f?3.2f:spread/max(z,.2f))*(.75f+1.15f*h),1.6f,uni.settings1.w>.5f?16.f:13.f);}out.morphDir=float2(1.f,0.f);out.morphStretch=1.f;if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f&&uni.settings1.z>=0.f&&meta.y<6.5f){float3 cur=p+trophy1160_morphOffset(uni.settings0.x,uv,meta,uni)*uni.settings0.z-uni.eye.xyz;float cz=max(dot(cur,uni.forward.xyz),.09f);float2 old=out.position.xy/max(z,.09f),now=float2(dot(cur,uni.right.xyz)*uni.lensViewport.x,dot(cur,uni.up.xyz)*uni.lensViewport.y)/cz;float2 delta=(now-old)*uni.lensViewport.zw*.5f;float speed=length(delta);if(speed>.001f)out.morphDir=delta/speed;out.morphStretch=clamp(1.f+speed*.065f,1.f,3.4f);out.pointSize=clamp(out.pointSize*out.morphStretch*.85f,1.f,24.f);}out.position.z=(out.position.z+out.position.w)*.5f;return out;}
float3 trophy1160_env(float3 d){float band=exp(-pow((d.y+.27f*d.x)*5.f,2.f));float neb=pow(max(0.f,sin(d.x*7.f+d.z*3.f)*cos(d.y*8.f)),3.f);float lamps=pow(max(0.f,dot(d,normalize(float3(.4f,.8f,-.25f)))),28.f)+pow(max(0.f,dot(d,normalize(float3(-.6f,.15f,.65f)))),36.f);return float3(.018f,.023f,.034f)+band*float3(.43f,.58f,.82f)+neb*float3(.29f,.12f,.19f)+lamps*float3(1.f,.92f,.8f);}
// MIRROR: exact shared mesh, stackless BVH traversal. Flat geometric pane normals,
// no dominant-axis projection, no procedural duplicate frame grid.






// Analytic sphere/halo reflection at the actual world-space position; no animated UVs.
inline float3 trophy1160_flyingReflection(float3 o,float3 d,float limit,constant TrophyU1160& uni){float3 c=float3(0.f);if(uni.settings2.z<=0.f)return c;for(int j=0;j<3;j++){float3 delta=uni.flyPosition[j].xyz-o;float t=dot(delta,d);float r=uni.flyColor[j].w;float r2=max(0.f,dot(delta,delta)-t*t);if(t>0.02f&&t<limit){float halo=exp(-r2/max(.001f,r*r)*3.2f);float core=1.f-smoothstep(.035f,.12f,r2/max(.001f,r*r));c+=uni.flyColor[j].rgb*(halo*.80f+core*2.0f)*uni.settings2.z;}}return c;}
inline float3 trophy1160_flyingDirect(float3 p,float3 n,float3 v,float metallic,float shininess,constant TrophyU1160& uni){
 float3 sum=float3(0.f);if(uni.settings2.z<=0.f)return sum;
 for(int j=0;j<3;j++){
  float3 delta=uni.flyPosition[j].xyz-p;float d=length(delta),q=d/max(.01f,uni.flyPosition[j].w);float3 L=delta/max(d,.001f);
  // Range is a world-space radius. Broad, smooth falloff covers the chamber walls.
  float a=(1.f-smoothstep(.85f,1.8f,q))/(1.f+2.8f*q*q);
  float ndl=max(0.f,dot(n,L));float3 H=normalize(L+v+float3(.00001f));float nh=max(0.f,dot(n,H));
  float spec=pow(nh,shininess),broad=pow(nh,8.f);
  // A strong coloured local wash, plus separate metallic specular response.
  float diffuse=ndl*(.78f-.24f*metallic);
  float reflection=ndl*(spec*(.52f+1.9f*metallic)+broad*(.13f+.32f*metallic));
  sum+=uni.flyColor[j].rgb*a*(diffuse+reflection);
 }
 return sum*(1.15f*uni.settings2.z);
}

inline float4 trophy1160_mirrorFetch(float i,constant TrophyU1160& uni,texture2d<float> mirrorBVH){float y=floor(i/uni.mirrorInfo.x);return mirrorBVH.read(uint2(uint(i-y*uni.mirrorInfo.x),uint(y)));}
bool trophy1160_mirrorBox(float3 o,float3 inv,float3 lo,float3 hi,float best){float3 a=(lo-o)*inv,b=(hi-o)*inv;float3 mn=min(a,b),mx=max(a,b);float t0=max(max(mn.x,mn.y),max(mn.z,.008f)),t1=min(min(mx.x,mx.y),mx.z);return t0<=min(t1,best);}
inline float3 trophy1160_mirrorContinuous(float3 o,float3 d,float3 n,constant TrophyU1160& uni,texture2d<float> mirrorBVH){
 float3 fallback=trophy1160_env(d)*1.48f+float3(.035f,.045f,.059f);if(uni.portalNormal.w<.5f)return fallback+trophy1160_flyingReflection(o,d,600.f,uni);
 float3 safe=float3(d.x>=0.f?max(d.x,.000001f):min(d.x,-.000001f),d.y>=0.f?max(d.y,.000001f):min(d.y,-.000001f),d.z>=0.f?max(d.z,.000001f):min(d.z,-.000001f));float3 inv=1.f/safe;
 o+=n*.014f;float node=0.f,best=600.f,hit=-1.f,bu=0.f,bv=0.f;float3 hn=n;
 for(int it=0;it<512;it++){if(node>=uni.mirrorInfo.z)break;float4 l=trophy1160_mirrorFetch(node*2.f,uni,mirrorBVH),h=trophy1160_mirrorFetch(node*2.f+1.f,uni,mirrorBVH);if(!trophy1160_mirrorBox(o,inv,l.xyz,h.xyz,best)){node=l.w;continue;}if(h.w<0.f){node+=1.f;continue;}
  for(int j=0;j<4;j++){float idx=h.w+float(j);float off=uni.mirrorInfo.w+idx*6.f;float4 a=trophy1160_mirrorFetch(off,uni,mirrorBVH);if(a.w<0.f)break;float3 e1=trophy1160_mirrorFetch(off+1.f,uni,mirrorBVH).xyz-a.xyz,e2=trophy1160_mirrorFetch(off+2.f,uni,mirrorBVH).xyz-a.xyz,k=cross(d,e2);float det=dot(e1,k);if(abs(det)<.000001f)continue;float3 q=o-a.xyz;float u=dot(q,k)/det;float3 r=cross(q,e1);float v=dot(d,r)/det,t=dot(e2,r)/det;if(u>=0.f&&v>=0.f&&u+v<=1.f&&t>.008f&&t<best){best=t;hit=off;bu=u;bv=v;}}
  node=l.w;
 }
 if(hit<0.f)return fallback+trophy1160_flyingReflection(o,d,600.f,uni);
 float4 a=trophy1160_mirrorFetch(hit,uni,mirrorBVH);float3 p1=trophy1160_mirrorFetch(hit+1.f,uni,mirrorBVH).xyz,p2=trophy1160_mirrorFetch(hit+2.f,uni,mirrorBVH).xyz;hn=normalize(cross(p1-a.xyz,p2-a.xyz));float3 ref=reflect(d,hn);float3 exact=trophy1160_env(ref)*1.55f+float3(.043f,.055f,.070f);
 // The actual black frames remain visible; a subdued contribution avoids a second dense black wire grid.
 float frame=1.f-smoothstep(a.w*.65f,a.w*1.35f,min(min(bu,bv),1.f-bu-bv));exact=mix(exact,exact*.60f+float3(.012f,.015f,.020f),frame);
 if(dot(hn,-d)<0.f)hn=-hn;
 float3 litHit=trophy1160_flyingDirect(o+d*best,hn,-d,.95f,120.f,uni)*.33f*(1.f-frame*.9f);
 exact+=litHit/(1.f+.42f*max(max(litHit.r,litHit.g),litHit.b));
 float confidence=exp(-best*.003f);return mix(fallback,exact,.86f*confidence)+trophy1160_flyingReflection(o,d,best,uni)+trophy1160_flyingReflection(o+d*best+ref*.02f,ref,600.f,uni)*.22f*(1.f-frame);
}
// Values below are extracted from eclipse_armor812.glb materials 0..7.
inline void trophy1160_eclipseMaterial(float kind,thread float3& base,thread float& metal,thread float& rough,thread float3& emit){if(kind<10.5f){base=float3(0.17f,0.22f,0.26f);metal=0.73f;rough=0.46f;emit=float3(0.f,0.003f,0.004f);}else if(kind<11.5f){base=float3(0.26f,0.32f,0.36f);metal=0.78f;rough=0.36f;emit=float3(0.f,0.002f,0.003f);}else if(kind<12.5f){base=float3(0.12f,0.23f,0.33f);metal=0.78f;rough=0.38f;emit=float3(0.001f,0.007f,0.018f);}else if(kind<13.5f){base=float3(0.19f,0.28f,0.37f);metal=0.78f;rough=0.41f;emit=float3(0.f,0.006f,0.014f);}else if(kind<14.5f){base=float3(0.2f,0.25f,0.27f);metal=0.7f;rough=0.58f;emit=float3(0.001f,0.003f,0.005f);}else if(kind<15.5f){base=float3(0.065f,0.36f,0.39f);metal=0.64f;rough=0.29f;emit=float3(0.002f,0.028f,0.032f);}else if(kind<16.5f){base=float3(0.12f,0.68f,0.72f);metal=0.38f;rough=0.23f;emit=float3(0.012f,0.38f,0.43f);}else{base=float3(0.09f,0.4f,0.78f);metal=0.45f;rough=0.21f;emit=float3(0.011f,0.17f,0.62f);}}
inline float3 trophy1160_hallLocal(float3 p,constant TrophyU1160& uni){float3 d=p-uni.hallOrigin.xyz;return float3(dot(d,uni.hallRight.xyz),dot(d,uni.hallUp.xyz),dot(d,uni.hallAxis.xyz));}
inline float3 trophy1160_hallWeights(float3 n,constant TrophyU1160& uni){float3 w=pow(abs(float3(dot(n,uni.hallRight.xyz),dot(n,uni.hallUp.xyz),dot(n,uni.hallAxis.xyz))),float3(7.f));return w/max(.0001f,w.x+w.y+w.z);}
inline float3 trophy1160_hallTex(texture2d<float> t,float3 p,float3 n,float scale,constant TrophyU1160& uni){float3 q=trophy1160_hallLocal(p,uni)/scale,w=trophy1160_hallWeights(n,uni);return t.sample(trophySampler1160,fract(q.yz)).rgb*w.x+t.sample(trophySampler1160,fract(q.xz)).rgb*w.y+t.sample(trophySampler1160,fract(q.xy)).rgb*w.z;}
float trophy1160_checker2(float2 q){float2 f=fract(q*.5f)*2.f;return trophyMod1160(floor(f.x)+floor(f.y),2.f);}
inline float trophy1160_hallChecker(float3 p,float3 n,constant TrophyU1160& uni){float3 q=trophy1160_hallLocal(p,uni)/2.8f,w=trophy1160_hallWeights(n,uni);return trophy1160_checker2(q.yz)*w.x+trophy1160_checker2(q.xz)*w.y+trophy1160_checker2(q.xy)*w.z;}

inline float4 trophyShade1160(TrophyV1160 in, float2 pointCoord,constant TrophyU1160& uni,texture2d<float> alloy,texture2d<float> core,texture2d<float> mirrorBVH){if(uni.portalCenter.w>.5f){float3 d=in.world-uni.eye.xyz;float den=dot(d,uni.portalNormal.xyz);if(abs(den)<.00001f)discard_fragment();float t=dot(uni.portalCenter.xyz-uni.eye.xyz,uni.portalNormal.xyz)/den;if(t<0.f||t>1.001f||length(uni.eye.xyz+d*t-uni.portalCenter.xyz)>4.78f)discard_fragment();}float id=in.info.z,h=trophy1160_hash(id),phase=in.world.z*.42f-uni.settings0.x*3.1f,pulse=pow(.5f+.5f*cos(phase),12.f);float3 n=normalize(in.normal),v=normalize(in.ray);float light=.48f+.52f*abs(dot(n,normalize(float3(.4f,.8f,.25f))));float lamp=uni.settings0.w>.5f?0.f:.25f*exp(-max(in.depth,0.f)*.055f);float3 col=float3(.02f);float seam=smoothstep(.88f,.975f,in.info.x),bevel=smoothstep(.68f,.89f,in.info.x)*(1.f-seam);float fog=uni.settings0.w>.5f?exp(-in.depth*.0008f):exp(-max(0.f,in.depth-7.f)*(uni.settings1.w>.5f?.0048f:.018f));
if(uni.settings0.y<.5f){
 float3 nn=normalize(cross(dfdx(in.world),dfdy(in.world)));if(dot(nn,n)<0.f)nn=-nn;
 float key=max(0.f,dot(nn,normalize(float3(.6f,.7f,.4f)))),fill=max(0.f,dot(nn,normalize(float3(-.5f,.1f,-.8f))));
 if(in.info.y>5.5f){float3 metal=mix(float3(.075f,.082f,.09f),float3(.21f,.19f,.17f),h);float lip=smoothstep(.55f,.96f,in.info.x);float3 refl=trophy1160_env(reflect(-v,nn));col=metal*(.38f+.85f*key+.22f*fill+lamp)+refl*(.12f+.10f*h)+lip*float3(.035f,.014f,.006f);}
 else {col=float3(.050f,.014f,.007f)+float3(.22f,.038f,.004f)*(.55f+.45f*uni.settings0.z);}
}
else if(uni.settings0.y<1.5f){float3 nn=normalize(cross(dfdx(in.world),dfdy(in.world)));if(dot(nn,n)<0.f)nn=-nn;nn=normalize(mix(n,nn,.08f));float3 ref=reflect(-v,nn);col=trophy1160_env(ref)*float3(.37f,.40f,.45f)*(uni.settings1.w>.5f?2.05f:1.30f)+float3(.018f,.021f,.027f)*(uni.settings1.w>.5f?1.7f:1.f);float spec=pow(max(0.f,dot(nn,normalize(v+float3(.25f,.55f,-.4f)))),28.f);float live=.5f+.5f*sin(in.world.z*1.35f+in.world.x*2.3f-uni.settings0.x*3.1f);col+=spec*(.35f+.18f*live);col+=float3(.03f,.05f,.06f)*pow(live,4.f)*uni.settings0.z*.55f;
 // A in.world-space moving point light: local attenuation, diffuse and metallic specular.
 if(uni.boreasPos.w>0.f){float3 delta=uni.boreasPos.xyz-in.world;float dist=length(delta);float3 L=delta/max(dist,.001f);float q=dist/max(uni.boreasRGB.w,.001f);float atten=1.f/(1.f+q*q*5.f);atten*=1.f-smoothstep(1.0f,2.1f,q);float ndl=max(0.f,dot(nn,L));float3 H=normalize(L+v+float3(.00001f));float shine=pow(max(0.f,dot(nn,H)),48.f);float broad=pow(max(0.f,dot(nn,H)),9.f);float fres=.20f+.80f*pow(1.f-clamp(dot(nn,v),0.f,1.f),3.f);float3 tint=uni.boreasRGB.xyz;float3 direct=tint*(ndl*.29f+ndl*(shine*2.35f+broad*.48f)*(.7f+.3f*fres));col+=direct*atten*uni.boreasPos.w;}
}
else if(uni.settings0.y<2.5f){float3 ref=reflect(normalize(in.world-uni.eye.xyz),n);if(in.info.y>8.5f)col=float3(.009f,.012f,.017f)*(light+lamp);else col=uni.settings0.w>.5f?trophy1160_env(ref)*1.45f:trophy1160_mirrorContinuous(in.world,ref,n,uni,mirrorBVH);}
else if(uni.settings0.y<3.5f){
 float3 nn=normalize(cross(dfdx(in.world),dfdy(in.world)));if(dot(nn,n)<0.f)nn=-nn;nn=normalize(mix(n,nn,.55f));
 float3 keyDir=normalize(float3(.48f,.82f,.24f)),fillDir=normalize(float3(-.66f,.18f,.72f));
 float key=max(0.f,dot(nn,keyDir)),fill=max(0.f,dot(nn,fillDir));
 float fres=pow(1.f-clamp(abs(dot(nn,v)),0.f,1.f),2.4f),specHi=pow(max(0.f,dot(nn,normalize(v+keyDir))),28.f);
 float cavity=clamp((.95f-in.info.x)*1.25f,0.f,1.f),ridge=smoothstep(.56f,.90f,in.info.x)*(1.f-seam),shadow=(1.f-key)*(.16f+.44f*cavity)+ridge*.12f;
 float3 shade=float3(.10f,.12f,.16f)+float3(1.00f,.98f,.94f)*key*1.02f+float3(.10f,.15f,.22f)*fill*.36f+float3(.07f,.14f,.22f)*fres*.34f;
 if(in.info.y>18.5f){ // Original mineral mirror material 11 with deeper faceted shading.
  float3 ref=reflect(-v,nn);float3 reflection=trophy1160_env(ref);float facet=.34f+.66f*key;float crystalMask=mix(.70f,1.16f,clamp((in.info.x-.50f)/.35f,0.f,1.f));
  col=reflection*float3(.78f,.80f,.84f)*(1.02f*crystalMask)+float3(.018f,.021f,.028f)*(facet+lamp);
  col*=shade*(1.02f-shadow*.32f);
  col+=specHi*float3(.76f,.88f,1.0f)*.24f + fres*float3(.12f,.22f,.30f)*.14f;
 }else if(in.info.y>17.5f){ // cyan thin illuminated seams: original material 9, separate fixed geometry
  float seamGlow=.32f+uni.settings0.z*(.44f+.46f*pulse);
  col=(float3(.10f,.36f,.42f)+float3(.08f,.48f,.56f)*key)*.34f + float3(.08f,.80f,.94f)*2.7f*seamGlow;
  col+=fres*float3(.04f,.40f,.56f)*.26f;
 }else if(in.info.y>9.5f){
  float3 base,emit;float metal,rough;trophy1160_eclipseMaterial(in.info.y,base,metal,rough,emit);
  float3 texel=float3(1.f);if(in.info.y<16.f)texel=uni.settings1.w>.5f?trophy1160_hallTex(alloy,in.world,nn,5.5f,uni):alloy.sample(trophySampler1160,float2(fract(in.tex.x*8.f),fract(in.tex.y*20.f))).rgb;
  float3 refl=trophy1160_env(reflect(-v,nn));float fresnel=pow(1.f-clamp(abs(dot(nn,v)),0.f,1.f),4.f);
  float3 lit=base*texel*shade*(1.28f+.22f*(1.f-metal));
  float3 reflCol=refl*mix(float3(.045f),base,metal)*(.28f+.62f*(1.f-rough))*(.45f+.55f*fresnel);
  col=(lit+reflCol)*(1.f-shadow*.42f);
  col+=ridge*(.06f+metal*.08f)*base + bevel*(.03f+metal*.04f)*base;
  col+=emit*(.82f+uni.settings0.z*(.72f+.72f*pulse));
  if(in.info.y>15.5f){float3 neon=in.info.y<16.5f?float3(.055f,.91f,.94f):float3(.055f,.32f,1.f);float face=1.f-.38f*smoothstep(.72f,1.f,in.info.x);col+=neon*face*(.70f+.16f*pulse)*uni.settings2.y;}
  col+=specHi*mix(float3(.12f),base,metal)*(.16f+.26f*metal);
  col+=seam*float3(.09f,.78f,.92f)*(.045f+.18f*uni.settings0.z*pulse);
 }else if(in.info.y>8.5f){
  col=(float3(.10f,.11f,.13f)*shade*(.42f+lamp)+trophy1160_env(reflect(-v,nn))*.16f)*(1.f-shadow*.30f);
 }
 else if(in.info.y>7.5f){
  col=trophy1160_env(reflect(-v,nn))*float3(.80f,.81f,.84f)*1.52f+float3(.038f,.043f,.052f);
  col*=shade*(.88f+.12f*h);
 }
 else {
  float3 coreTex=uni.settings1.w>.5f?trophy1160_hallTex(core,in.world,nn,11.f,uni):core.sample(trophySampler1160,float2(fract(in.tex.x),fract(in.tex.y*5.f))).rgb;
  col=coreTex*float3(.72f,.92f,.94f)*(.60f+.78f*uni.settings0.z)*(float3(.18f,.26f,.30f)+shade*.62f)+float3(.05f,.76f,.93f)*1.9f*(.065f+.17f*uni.settings0.z*(.5f+.5f*pulse));
  col+=fres*float3(.08f,.40f,.58f)*.12f;
 }
 float3 bounce=in.aetherDir*uni.settings2.y;
 float response=in.info.y>18.5f?.78f:in.info.y>17.5f?.28f:in.info.y>15.5f?.23f:in.info.y>9.5f?1.f:.80f;
 col+=bounce*response*(.84f+.16f*pulse);
}
else if(uni.settings0.y<4.5f){
 // Silver dust: persistent illumination, independent of the animated glints.
 float facing=.48f+.52f*abs(dot(n,v));
 float wash=.82f+.18f*sin(in.world.z*.11f+in.world.y*.08f+in.world.x*.13f);
 float ambient=(.76f+.24f*facing)*wash;
 if(in.info.y>6.5f){float3 refl=trophy1160_env(reflect(-v,n));float gleam=pow(max(0.f,dot(n,normalize(v+float3(.15f,.65f,-.35f)))),20.f);col=(float3(.24f,.27f,.32f)+refl*float3(.70f,.76f,.82f)*(.50f+.42f*h))*ambient+gleam*float3(.55f,.58f,.64f)*(.25f+.32f*pulse);}
 else{float2 pp=pointCoord-.5f;pp.y=-pp.y;float d=length(float2(dot(pp,in.morphDir),dot(pp,float2(-in.morphDir.y,in.morphDir.x))*in.morphStretch));if(d>.5f)discard_fragment();float star=pow(.5f+.5f*sin(uni.settings0.x*1.9f+h*67.f),18.f);float silver=.54f+.39f*h;float coreGlow=1.f-smoothstep(.20f,.50f,d);col=float3(.91f,.95f,1.f)*silver*ambient*coreGlow+float3(.82f,.91f,1.f)*star*uni.settings0.z*.55f*coreGlow;}
 // Preserve the long-distance shape of the dust wall without relying on a flash.
 fog=uni.settings0.w>.5f?exp(-in.depth*.0008f):exp(-max(0.f,in.depth-7.f)*(uni.settings1.w>.5f?.0018f:.008f));
 // History remains a faint additive trace instead of overexposing the brighter live layer.
 if(uni.settings1.z>=0.f)col*=.57f;
}
else if(uni.settings0.y<5.5f){float3 cyan=float3(.20f,.95f,.94f),blue=float3(.32f,.50f,1.f);float energy=.74f*uni.settings0.z;
 if(in.info.y>2.5f){float glow=.38f+.36f*pow(max(0.f,sin(in.tex.y*240.f*2.2f-uni.settings0.x*1.1f)),9.f);col=float3(0.f,.72f,1.f)*(.43f+glow*energy);}
 else{float edge=min(min(in.aetherBary.x,in.aetherBary.y),in.aetherBary.z),pixel=max(fwidth(edge),.0005f),line=1.f-smoothstep(0.f,pixel*1.5f+.006f,edge),aura=1.f-smoothstep(0.f,pixel*5.5f+.020f,edge);float3 d=normalize(in.aetherDir);float fres=pow(1.f-max(0.f,dot(n,v)),2.4f);float wave=sin(d.x*17.f+d.y*11.f+d.z*8.f-uni.settings0.x*1.6f+sin(d.z*13.f));float current=pow(max(0.f,wave),12.f);float lattice=pow(max(0.f,sin(d.x*27.f+d.y*15.f-uni.settings0.x*.9f)*sin(d.y*29.f-d.z*21.f+uni.settings0.x*.4f)),7.f);float3 wires=mix(blue,cyan,.48f+.38f*sin(d.y*9.f+uni.settings0.x*.37f));float flux=.43f+1.05f*current+.48f*lattice+fres*.80f;float3 bed=float3(.005f,.018f,.045f);if(in.info.y>1.5f){wires=mix(cyan,blue,h);flux=.48f+.26f*h+fres*.5f;bed=float3(.013f,.035f,.060f);}
 col=bed+wires*line*flux*(.54f+.34f*energy)+cyan*fres*(.08f+.20f*energy)+wires*(aura*.22f*energy+line*.10f);if(in.info.y<1.5f)col+=blue*pow(max(0.f,sin(d.x*14.f+d.y*11.f+uni.settings0.x*.26f)),18.f)*.07f;
 }}
else {col=uni.settings1.w>.5f?mix(float3(233.f,20.f,32.f),float3(249.f,249.f,246.f),smoothstep(.42f,.58f,trophy1160_hallChecker(in.world,n,uni)))/255.f:(in.info.y<2.5f?float3(233.f,20.f,32.f):float3(249.f,249.f,246.f))/255.f;col*=light+lamp;col+=float3(.13f)*pow(abs(dot(n,v)),8.f);}
// Separate frame-edge contact shading, preserves the flat mirror planes.
if(uni.settings0.y>1.5f&&uni.settings0.y<2.5f&&uni.settings2.w>0.f){if(in.info.y<8.5f){float e=min(min(in.aetherBary.x,in.aetherBary.y),in.aetherBary.z);float edge=1.f-smoothstep(0.f,.065f,e);col*=1.f-edge*.48f*uni.settings2.w;}else col*=1.f-.30f*uni.settings2.w;}
if(uni.settings2.z>0.f){
 float mat=uni.settings0.y<.5f?.24f:uni.settings0.y<1.5f?.9f:uni.settings0.y<2.5f?.95f:uni.settings0.y<3.5f?.70f:uni.settings0.y<4.5f?.42f:uni.settings0.y<5.5f?.18f:.10f;
 float sh=uni.settings0.y>1.5f&&uni.settings0.y<2.5f?120.f:uni.settings0.y<1.5f?48.f:20.f;
 float3 ln=n;if(uni.settings0.y>.5f&&uni.settings0.y<1.5f){float3 gn=normalize(cross(dfdx(in.world),dfdy(in.world)));if(dot(gn,n)<0.f)gn=-gn;ln=normalize(mix(n,gn,.08f));}
 float response=uni.settings0.y<.5f?.92f:uni.settings0.y<1.5f?.83f:uni.settings0.y<2.5f?.67f:uni.settings0.y<3.5f?.92f:uni.settings0.y<4.5f?.95f:uni.settings0.y<5.5f?.72f:.80f;
 if(uni.settings0.y>1.5f&&uni.settings0.y<2.5f&&in.info.y>8.5f){mat=.08f;response=.10f;}
 if(uni.settings0.y>2.5f&&uni.settings0.y<3.5f&&in.info.y>15.5f&&in.info.y<18.5f)response=.42f;
 float3 direct=trophy1160_flyingDirect(in.world,ln,v,mat,sh,uni)*response;
 if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f&&in.info.y<6.5f){float fall=1.f-smoothstep(.15f,.5f,length(pointCoord-.5f));direct*=fall;if(uni.settings1.z>=0.f)direct*=.45f;}
 // Soft shoulder avoids clipping the coloured light to white, retains dark material texture.
 direct=direct/(1.f+.72f*max(max(direct.r,direct.g),direct.b));
 col+=direct*(float3(1.f)-.58f*clamp(col,0.f,1.f));
}
if(uni.settings1.w>.5f&&uni.settings0.y>2.5f&&uni.settings0.y<3.5f&&in.info.y<16.f)col+=float3(.028f,.037f,.046f)*(.45f+.55f*max(0.f,dot(n,v)));
if(uni.settings1.w>.5f&&!(uni.settings0.y>3.5f&&uni.settings0.y<4.5f)){float pool=exp(-max(in.depth,0.f)*.015f),fac=max(0.f,dot(n,v));col*=1.02f+.22f*pool;if(uni.settings0.y<.5f||uni.settings0.y>2.5f&&uni.settings0.y<3.5f||uni.settings0.y>5.5f)col+=float3(.11f,.14f,.18f)*fac*pool*.32f;}
if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f){col*=1.f-.65f*uni.settings2.x;}if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f&&uni.settings1.z>=0.f){return float4(col*fog,uni.settings1.z);}col=mix(float3(.004f,.008f,.016f),col,fog);return float4(col,1.f);}
fragment float4 np1160TrophyFragment(TrophyV1160 in [[stage_in]],constant TrophyU1160& uni [[buffer(5)]],texture2d<float> alloy [[texture(0)]],texture2d<float> core [[texture(1)]],texture2d<float> mirrorBVH [[texture(2)]]){
 return trophyShade1160(in,float2(.5f),uni,alloy,core,mirrorBVH);
}
fragment float4 np1160TrophyPointFragment(TrophyV1160 in [[stage_in]],float2 uv [[point_coord]],constant TrophyU1160& uni [[buffer(5)]],texture2d<float> alloy [[texture(0)]],texture2d<float> core [[texture(1)]],texture2d<float> mirrorBVH [[texture(2)]]){
 return trophyShade1160(in,uv,uni,alloy,core,mirrorBVH);
}
#endif
