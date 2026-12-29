#if NP1160_NATIVE_CORE
#include "NP1160TransitionShader.metalh"
inline float np1160TransitionTunnelVSHash(float n,constant TransitionU1160& uni){return fract(sin(n*127.1f+78.233f)*43758.5453f);}
inline float np1160TransitionTunnelVSRamp(float t,float a,float b,constant TransitionU1160& uni){float q=clamp((t-a)/(b-a),0.f,1.f);return q*q*(3.f-2.f*q);}
inline float np1160TransitionTunnelVSIntegratedRamp(float t,float a,float b,constant TransitionU1160& uni){float q=clamp((t-a)/(b-a),0.f,1.f);return (b-a)*q*q*q*(1.f-.5f*q)+max(0.f,t-b);}
inline float3 np1160TransitionTunnelVSLinkedPath(float s,float4 abde,float ph,constant TransitionU1160& uni){float t=s/uni.route.x;float2 xy=float2((0.3f)*np1160TransitionTunnelVSIntegratedRamp(t,0.16f,0.2f,uni)+(-0.56f)*np1160TransitionTunnelVSIntegratedRamp(t,0.32f,0.36f,uni)+(0.5f)*np1160TransitionTunnelVSIntegratedRamp(t,0.57f,0.61f,uni)+(-0.24f)*np1160TransitionTunnelVSIntegratedRamp(t,0.83f,0.87f,uni),(-0.58f)*np1160TransitionTunnelVSIntegratedRamp(t,0.235f,0.275f,uni)+(0.58f)*np1160TransitionTunnelVSIntegratedRamp(t,0.36f,0.4f,uni)+(-0.72f)*np1160TransitionTunnelVSIntegratedRamp(t,0.655f,0.695f,uni)+(0.72f)*np1160TransitionTunnelVSIntegratedRamp(t,0.79f,0.83f,uni));return float3(uni.routeShape.xy+xy*uni.route.x*uni.routeShape.zw,s);}
inline float3 np1160TransitionTunnelVSLinkedTangent(float s,float4 abde,float ph,constant TransitionU1160& uni){float t=s/uni.route.x;float2 xy=float2((0.3f)*np1160TransitionTunnelVSRamp(t,0.16f,0.2f,uni)+(-0.56f)*np1160TransitionTunnelVSRamp(t,0.32f,0.36f,uni)+(0.5f)*np1160TransitionTunnelVSRamp(t,0.57f,0.61f,uni)+(-0.24f)*np1160TransitionTunnelVSRamp(t,0.83f,0.87f,uni),(-0.58f)*np1160TransitionTunnelVSRamp(t,0.235f,0.275f,uni)+(0.58f)*np1160TransitionTunnelVSRamp(t,0.36f,0.4f,uni)+(-0.72f)*np1160TransitionTunnelVSRamp(t,0.655f,0.695f,uni)+(0.72f)*np1160TransitionTunnelVSRamp(t,0.79f,0.83f,uni));return normalize(float3(xy*uni.routeShape.zw,1.f));}
inline float np1160TransitionTunnelVSRouteExpansion(float s,constant TransitionU1160& uni){float t=s/uni.route.x;return uni.route.y*(2.4f*(np1160TransitionTunnelVSRamp(t,0.055f,0.085f,uni)-np1160TransitionTunnelVSRamp(t,0.135f,0.16f,uni))+3.5f*(np1160TransitionTunnelVSRamp(t,0.4f,0.44f,uni)-np1160TransitionTunnelVSRamp(t,0.51f,0.55f,uni))+2.9f*(np1160TransitionTunnelVSRamp(t,0.7f,0.73f,uni)-np1160TransitionTunnelVSRamp(t,0.77f,0.8f,uni)));}
inline float np1160TransitionTunnelVSIrregularRadius(float s,float a,float world,constant TransitionU1160& uni){
 float4 p=world<4.5f?float4(.58f,.72f,.56f,.28f):float4(.65f,.76f,.53f,.34f);
 float ph=world*.91f;float q=clamp(min(s,uni.route.x+6.f-s)/7.f,0.f,1.f);
 return q*q*(3.f-2.f*q)*(p.x+p.y*sin(2.f*a+s*.047f+ph)+p.z*sin(3.f*a-s*.079f+ph*1.7f)+p.w*sin(5.f*a+s*.127f-ph));
}
inline float3 np1160TransitionTunnelVSMorphOffset(float t,constant TransitionU1160& uni,float2 uv,float3 meta){
 if(uni.settings1.w>.5f){float a=uv.x*6.2831853f,s=uv.y*166.f,layer=transitionMod1160(meta.z,5.f);float3 radial=uni.hallRight.xyz*cos(a)+uni.hallUp.xyz*sin(a),around=cross(uni.hallAxis.xyz,radial);float phase=layer*1.41f,dir=transitionMod1160(layer,2.f)<.5f?1.f:-1.f;return around*(dir*(1.25f+.28f*layer)*sin(t*(.72f+.12f*layer)+phase+s*.028f))+radial*(.55f*sin(t*1.6f+s*.17f+a*3.f+phase))+uni.hallAxis.xyz*(.65f*sin(t*.94f+phase+s*.04f));}

 float s=uv.y*240.f,k=6.28318530718f/120.f,a=uv.x*6.28318530718f,layer=transitionMod1160(meta.z,5.f);
 float3 tangent=np1160TransitionTunnelVSLinkedTangent(s,float4(7.f,7.f,1.4f,2.2f),2.6f,uni);
 float3 r=normalize(cross(float3(0.f,1.f,0.f),tangent)),u=cross(tangent,r),radial=r*cos(a)+u*sin(a),around=cross(tangent,radial);
 float phase=layer*1.41f,dir=transitionMod1160(layer,2.f)<.5f?1.f:-1.f;
 float angle=dir*(.18f+.035f*layer)*sin(t*(.72f+.12f*layer)+phase+s*.028f)+.06f*sin(t*1.3f+s*.07f+phase);
 float radius=4.8f+np1160TransitionTunnelVSRouteExpansion(s,uni)+.08f+.20f*layer+np1160TransitionTunnelVSIrregularRadius(s,a,4.f,uni);
 float swell=.14f*sin(t*1.6f+s*.17f+a*3.f+phase)+.055f*cos(t*2.1f-a*5.f+s*.23f);
 float delta=np1160TransitionTunnelVSIrregularRadius(s,a+angle,4.f,uni)-np1160TransitionTunnelVSIrregularRadius(s,a,4.f,uni);
 return (radial*(cos(angle)-1.f)+around*sin(angle))*radius+(radial*cos(angle)+around*sin(angle))*delta-radial*swell+tangent*(.28f*sin(t*.94f+phase+s*.04f));
}
vertex TransitionV1160 np1160TransitionTunnelVertex(uint id [[vertex_id]],device const float* buffer [[buffer(0)]],constant TransitionU1160& uni [[buffer(5)]],constant uint &width [[buffer(6)]]){TransitionV1160 out={};out.pointSize=1;device const float* vertexData=buffer+id*width;float3 p=float3(vertexData[0],vertexData[1],vertexData[2]),n=float3(vertexData[3],vertexData[4],vertexData[5]),meta=float3(vertexData[6],vertexData[7],width==13?0.f:vertexData[8]);float2 uv=width==9?float2(0):width==13?float2(vertexData[8],vertexData[9]):float2(vertexData[9],vertexData[10]);float3 eLight=width==13?float3(vertexData[10],vertexData[11],vertexData[12]):width==14?float3(vertexData[11],vertexData[12],vertexData[13]):float3(0);float3 decodedMeta=meta;if(uni.route.z>.5f){float id=floor(meta.y/32.f);decodedMeta=float3(meta.x,meta.y-id*32.f,id);}float3 q=p;float3 drawNormal=n;float h=np1160TransitionTunnelVSHash(decodedMeta.z,uni);if(uni.settings0.y>.5f&&uni.settings0.y<1.5f){float3 z=p-uni.hallOrigin.xyz;float a=uv.x*6.28318530718f,ss=uv.y*240.f;float breathe=.13f*sin(uni.settings0.x*1.25f+2.f*a+ss*.21f)+.065f*sin(uni.settings0.x*.72f-3.f*a+ss*.13f)+.04f*smoothstep(.55f,1.6f,decodedMeta.x)*sin(uni.settings0.x*2.15f+ss*.91f+6.f*a);float ripple=.035f*sin(5.f*a+ss*.31f+uni.settings0.x*1.45f)+.020f*cos(7.f*a-ss*.44f-uni.settings0.x*.93f);q+=n*(min(decodedMeta.x,2.4f)*breathe+ripple)*uni.settings0.z*(uni.settings1.w>.5f?1.f:smoothstep(0.f,5.f,uv.y*240.f));}if(uni.settings0.y>2.5f&&uni.settings0.y<3.5f&&decodedMeta.y>9.5f&&decodedMeta.y<17.5f){q+=n*.34f*pow(.5f+.5f*sin(uni.settings0.x*1.55f+h*6.283f),4.f)*uni.settings0.z;}if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f){float3 cur=np1160TransitionTunnelVSMorphOffset(uni.settings0.x,uni,uv,meta);q+=cur*uni.settings0.z;if(uni.settings1.z>=0.f)q+=(np1160TransitionTunnelVSMorphOffset(uni.settings1.x,uni,uv,meta)-cur)*uni.settings1.y*uni.settings0.z;}out.aetherBary=float3(decodedMeta.x<.5f?1.f:0.f,decodedMeta.x>.5f&&decodedMeta.x<1.5f?1.f:0.f,decodedMeta.x>1.5f?1.f:0.f);out.aetherDir=float3(0.f,0.f,1.f);if(uni.settings0.y>2.5f&&uni.settings0.y<3.5f)out.aetherDir=eLight;
if(uni.settings0.y>4.5f&&uni.settings0.y<5.5f&&uni.settings1.w>.5f){float ss=uv.y*166.f,a=uv.x*6.2831853f;out.aetherDir=float3(cos(a)*cos(ss*.085f),sin(a)*cos(ss*.085f),sin(ss*.085f));if(decodedMeta.y<1.5f)q+=n*.09f*sin(dot(p-uni.hallOrigin.xyz,float3(.38f,.47f,.49f))-uni.settings0.x*1.2f)*uni.settings0.z;else if(decodedMeta.y<2.5f){float g=smoothstep(0.f,34.f,ss),cap=ss>126.f?sqrt(max(0.f,1.f-pow((ss-126.f)/40.f,2.f))):1.f;float wave=1.f+.60f*(.075f*sin(3.f*a+ss*.053f)+.045f*cos(5.f*a-ss*.071f)+.035f*sin(8.f*a+ss*.12f));float W=mix(4.8f,55.f*(.92f+.08f*sin(ss*.046f)),g)*cap,H=mix(4.8f,38.f*(.94f+.06f*cos(ss*.061f)),g)*cap;float3 radial=normalize(uni.hallRight.xyz*cos(a)+uni.hallUp.xyz*sin(a));float3 center=uni.hallOrigin.xyz+uni.hallAxis.xyz*ss+uni.hallRight.xyz*(cos(a)*W*(1.f+(wave-1.f)*g)+g*cap*5.f*sin(ss*.032f))+uni.hallUp.xyz*(sin(a)*H*(1.f+(wave-1.f)*g)+g*cap*3.f*sin(ss*.049f))-radial*.95f;float spin=uni.settings0.x*(.12f+.18f*h)*uni.settings0.z;float3 local=p-center;q=center+local*cos(spin)+cross(radial,local)*sin(spin)+radial*dot(radial,local)*(1.f-cos(spin));drawNormal=n*cos(spin)+cross(radial,n)*sin(spin)+radial*dot(radial,n)*(1.f-cos(spin));}}
else if(uni.settings0.y>4.5f&&uni.settings0.y<5.5f){float ss=uv.y*240.f,a=uv.x*6.28318530718f,k=6.28318530718f/120.f;out.aetherDir=float3(cos(a)*cos(ss*.085f),sin(a)*cos(ss*.085f),sin(ss*.085f));float3 d=out.aetherDir;
 if(decodedMeta.y<1.5f){float rippleA=sin(d.x*8.f+d.y*5.5f-uni.settings0.x*.58f)*cos(d.z*7.5f-d.x*2.6f+uni.settings0.x*.31f),rippleB=sin(d.y*10.5f+d.z*8.8f+uni.settings0.x*.43f)*cos(d.x*6.4f-uni.settings0.x*.24f);q-=n*4.8f*(rippleA*.0055f+rippleB*.0025f)*uni.settings0.z*smoothstep(0.f,5.f,ss);}
 else if(decodedMeta.y<2.5f){float3 center=np1160TransitionTunnelVSLinkedPath(ss,float4(10.f,5.5f,2.4f,1.8f),3.1f,uni);float3 f=np1160TransitionTunnelVSLinkedTangent(ss,float4(10.f,5.5f,2.4f,1.8f),3.1f,uni);float3 r=normalize(cross(float3(0.f,1.f,0.f),f)),u=cross(f,r);float3 radial=r*cos(a)+u*sin(a),around=cross(f,radial);center+=radial*(3.97f+np1160TransitionTunnelVSRouteExpansion(ss,uni)+np1160TransitionTunnelVSIrregularRadius(ss,a,5.f,uni));float spin=uni.settings0.x*(.10f+.21f*h)*uni.settings0.z;float3 local=p-center;float3 rot=local*cos(spin)+cross(radial,local)*sin(spin)+radial*dot(radial,local)*(1.f-cos(spin));drawNormal=n*cos(spin)+cross(radial,n)*sin(spin)+radial*dot(radial,n)*(1.f-cos(spin));q=center+rot+around*.24f*sin(uni.settings0.x*.43f+h*6.28f)*uni.settings0.z+radial*.12f*sin(uni.settings0.x*.71f+h*6.28f)*uni.settings0.z;}
}float3 v=q-uni.eye.xyz;float z=dot(v,uni.forward.xyz);out.world=q;out.normal=drawNormal;out.info=decodedMeta;out.tex=uv;out.depth=z;out.ray=normalize(-v);float nearP=.09f,farP=uni.settings0.w>.5f?5000.f:750.f;out.position=float4(dot(v,uni.right.xyz)*uni.lensViewport.x,dot(v,uni.up.xyz)*uni.lensViewport.y,((farP+nearP)/(farP-nearP))*z-2.f*farP*nearP/(farP-nearP),z);out.pointSize=clamp((uni.settings0.w>.5f?2.4f:28.f/max(z,.2f))*(.7f+1.1f*h),1.f,9.f);if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f){float spread=uni.settings1.w>.5f?116.f:43.f;out.pointSize=clamp((uni.settings0.w>.5f?3.2f:spread/max(z,.2f))*(.75f+1.15f*h),1.6f,uni.settings1.w>.5f?16.f:13.f);}out.morphDir=float2(1.f,0.f);out.morphStretch=1.f;if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f&&uni.settings1.z>=0.f&&decodedMeta.y<6.5f){float3 cur=p+np1160TransitionTunnelVSMorphOffset(uni.settings0.x,uni,uv,meta)*uni.settings0.z-uni.eye.xyz;float cz=max(dot(cur,uni.forward.xyz),.09f);float2 old=out.position.xy/max(z,.09f),now=float2(dot(cur,uni.right.xyz)*uni.lensViewport.x,dot(cur,uni.up.xyz)*uni.lensViewport.y)/cz;float2 delta=(now-old)*uni.lensViewport.zw*.5f;float speed=length(delta);if(speed>.001f)out.morphDir=delta/speed;out.morphStretch=clamp(1.f+speed*.065f,1.f,3.4f);out.pointSize=clamp(out.pointSize*out.morphStretch*.85f,1.f,24.f);}out.position.z=(out.position.z+out.position.w)*.5f;return out;}
inline float np1160TransitionTunnelFSHash(float n,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){return fract(sin(n*127.1f+78.233f)*43758.5453f);}
inline float3 np1160TransitionTunnelFSEnv(float3 d,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float band=exp(-pow((d.y+.27f*d.x)*5.f,2.f));float neb=pow(max(0.f,sin(d.x*7.f+d.z*3.f)*cos(d.y*8.f)),3.f);float lamps=pow(max(0.f,dot(d,normalize(float3(.4f,.8f,-.25f)))),28.f)+pow(max(0.f,dot(d,normalize(float3(-.6f,.15f,.65f)))),36.f);return float3(.018f,.023f,.034f)+band*float3(.43f,.58f,.82f)+neb*float3(.29f,.12f,.19f)+lamps*float3(1.f,.92f,.8f);}
inline float3 np1160TransitionTunnelFSFlyingReflection(float3 o,float3 d,float limit,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float3 c=float3(0.f);if(uni.settings2.y<=0.f)return c;for(int j=0;j<3;j++){float3 delta=uni.flyPosition[j].xyz-o;float t=dot(delta,d);float r=uni.flyColor[j].w;float r2=max(0.f,dot(delta,delta)-t*t);if(t>0.02f&&t<limit){float halo=exp(-r2/max(.001f,r*r)*3.2f);float core=1.f-smoothstep(.035f,.12f,r2/max(.001f,r*r));c+=uni.flyColor[j].rgb*(halo*.80f+core*2.0f)*uni.settings2.y;}}return c;}
inline float3 np1160TransitionTunnelFSFlyingDirect(float3 p,float3 n,float3 v,float metallic,float shininess,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){
 float3 sum=float3(0.f);if(uni.settings2.y<=0.f)return sum;
 for(int j=0;j<3;j++){
  float3 delta=uni.flyPosition[j].xyz-p;float d=length(delta),q=d/max(.01f,uni.flyPosition[j].w);float3 L=delta/max(d,.001f);
  
  float a=(1.f-smoothstep(.85f,1.8f,q))/(1.f+2.8f*q*q);
  float ndl=max(0.f,dot(n,L));float3 H=normalize(L+v+float3(.00001f));float nh=max(0.f,dot(n,H));
  float spec=pow(nh,shininess),broad=pow(nh,8.f);
  
  float diffuse=ndl*(.78f-.24f*metallic);
  float reflection=ndl*(spec*(.52f+1.9f*metallic)+broad*(.13f+.32f*metallic));
  sum+=uni.flyColor[j].rgb*a*(diffuse+reflection);
 }
 return sum*(1.15f*uni.settings2.y);
}
inline float4 np1160TransitionTunnelFSMirrorFetch(float i,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float y=floor(i/uni.mirrorInfo.x);return texMirror1160.read(uint2(uint(i-y*uni.mirrorInfo.x),uint(y)));}
inline bool np1160TransitionTunnelFSMirrorBox(float3 o,float3 inv,float3 lo,float3 hi,float best,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float3 a=(lo-o)*inv,b=(hi-o)*inv;float3 mn=min(a,b),mx=max(a,b);float t0=max(max(mn.x,mn.y),max(mn.z,.008f)),t1=min(min(mx.x,mx.y),mx.z);return t0<=min(t1,best);}
inline float3 np1160TransitionTunnelFSMirrorContinuous(float3 o,float3 d,float3 n,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){
 float3 fallback=np1160TransitionTunnelFSEnv(d,uni,texAlloy1160,texCore1160,texMirror1160)*1.48f+float3(.035f,.045f,.059f);if(uni.route.w<.5f)return fallback+np1160TransitionTunnelFSFlyingReflection(o,d,600.f,uni,texAlloy1160,texCore1160,texMirror1160);
 float3 safe=float3(d.x>=0.f?max(d.x,.000001f):min(d.x,-.000001f),d.y>=0.f?max(d.y,.000001f):min(d.y,-.000001f),d.z>=0.f?max(d.z,.000001f):min(d.z,-.000001f));float3 inv=1.f/safe;
 o+=n*.014f;float node=0.f,best=600.f,hit=-1.f,bu=0.f,bv=0.f;float3 hn=n;
 for(int it=0;it<512;it++){if(node>=uni.mirrorInfo.z)break;float4 l=np1160TransitionTunnelFSMirrorFetch(node*2.f,uni,texAlloy1160,texCore1160,texMirror1160),h=np1160TransitionTunnelFSMirrorFetch(node*2.f+1.f,uni,texAlloy1160,texCore1160,texMirror1160);if(!np1160TransitionTunnelFSMirrorBox(o,inv,l.xyz,h.xyz,best,uni,texAlloy1160,texCore1160,texMirror1160)){node=l.w;continue;}if(h.w<0.f){node+=1.f;continue;}
  for(int j=0;j<4;j++){float idx=h.w+float(j);float off=uni.mirrorExtra.x+idx*6.f;float4 a=np1160TransitionTunnelFSMirrorFetch(off,uni,texAlloy1160,texCore1160,texMirror1160);if(a.w<0.f)break;float3 e1=np1160TransitionTunnelFSMirrorFetch(off+1.f,uni,texAlloy1160,texCore1160,texMirror1160).xyz-a.xyz,e2=np1160TransitionTunnelFSMirrorFetch(off+2.f,uni,texAlloy1160,texCore1160,texMirror1160).xyz-a.xyz,k=cross(d,e2);float det=dot(e1,k);if(abs(det)<.000001f)continue;float3 q=o-a.xyz;float u=dot(q,k)/det;float3 r=cross(q,e1);float v=dot(d,r)/det,t=dot(e2,r)/det;if(u>=0.f&&v>=0.f&&u+v<=1.f&&t>.008f&&t<best){best=t;hit=off;bu=u;bv=v;}}
  node=l.w;
 }
 if(hit<0.f)return fallback+np1160TransitionTunnelFSFlyingReflection(o,d,600.f,uni,texAlloy1160,texCore1160,texMirror1160);
 float4 a=np1160TransitionTunnelFSMirrorFetch(hit,uni,texAlloy1160,texCore1160,texMirror1160);float3 p1=np1160TransitionTunnelFSMirrorFetch(hit+1.f,uni,texAlloy1160,texCore1160,texMirror1160).xyz,p2=np1160TransitionTunnelFSMirrorFetch(hit+2.f,uni,texAlloy1160,texCore1160,texMirror1160).xyz;hn=normalize(cross(p1-a.xyz,p2-a.xyz));float3 ref=reflect(d,hn);float3 exact=np1160TransitionTunnelFSEnv(ref,uni,texAlloy1160,texCore1160,texMirror1160)*1.55f+float3(.043f,.055f,.070f);
 
 float frame=1.f-smoothstep(a.w*.65f,a.w*1.35f,min(min(bu,bv),1.f-bu-bv));exact=mix(exact,exact*.60f+float3(.012f,.015f,.020f),frame);
 if(dot(hn,-d)<0.f)hn=-hn;
 float3 litHit=np1160TransitionTunnelFSFlyingDirect(o+d*best,hn,-d,.95f,120.f,uni,texAlloy1160,texCore1160,texMirror1160)*.33f*(1.f-frame*.9f);
 exact+=litHit/(1.f+.42f*max(max(litHit.r,litHit.g),litHit.b));
 float confidence=exp(-best*.003f);return mix(fallback,exact,.86f*confidence)+np1160TransitionTunnelFSFlyingReflection(o,d,best,uni,texAlloy1160,texCore1160,texMirror1160)+np1160TransitionTunnelFSFlyingReflection(o+d*best+ref*.02f,ref,600.f,uni,texAlloy1160,texCore1160,texMirror1160)*.22f*(1.f-frame);
}
inline void np1160TransitionTunnelFSEclipseMaterial(float kind,thread float3& base,thread float& metal,thread float& rough,thread float3& emit,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){if(kind<10.5f){base=float3(0.17f,0.22f,0.26f);metal=0.73f;rough=0.46f;emit=float3(0.f,0.003f,0.004f);}else if(kind<11.5f){base=float3(0.26f,0.32f,0.36f);metal=0.78f;rough=0.36f;emit=float3(0.f,0.002f,0.003f);}else if(kind<12.5f){base=float3(0.12f,0.23f,0.33f);metal=0.78f;rough=0.38f;emit=float3(0.001f,0.007f,0.018f);}else if(kind<13.5f){base=float3(0.19f,0.28f,0.37f);metal=0.78f;rough=0.41f;emit=float3(0.f,0.006f,0.014f);}else if(kind<14.5f){base=float3(0.2f,0.25f,0.27f);metal=0.7f;rough=0.58f;emit=float3(0.001f,0.003f,0.005f);}else if(kind<15.5f){base=float3(0.065f,0.36f,0.39f);metal=0.64f;rough=0.29f;emit=float3(0.002f,0.028f,0.032f);}else if(kind<16.5f){base=float3(0.12f,0.68f,0.72f);metal=0.38f;rough=0.23f;emit=float3(0.012f,0.38f,0.43f);}else{base=float3(0.09f,0.4f,0.78f);metal=0.45f;rough=0.21f;emit=float3(0.011f,0.17f,0.62f);}}
inline float3 np1160TransitionTunnelFSHallLocal(float3 p,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float3 d=p-uni.hallOrigin.xyz;return float3(dot(d,uni.hallRight.xyz),dot(d,uni.hallUp.xyz),dot(d,uni.hallAxis.xyz));}
inline float3 np1160TransitionTunnelFSHallWeights(float3 n,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float3 w=pow(abs(float3(dot(n,uni.hallRight.xyz),dot(n,uni.hallUp.xyz),dot(n,uni.hallAxis.xyz))),float3(7.f));return w/max(.0001f,w.x+w.y+w.z);}
inline float3 np1160TransitionTunnelFSHallTex(texture2d<float> t,float3 p,float3 n,float scale,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float3 q=np1160TransitionTunnelFSHallLocal(p,uni,texAlloy1160,texCore1160,texMirror1160)/scale,w=np1160TransitionTunnelFSHallWeights(n,uni,texAlloy1160,texCore1160,texMirror1160);return t.sample(transitionSampler1160,fract(q.yz)).rgb*w.x+t.sample(transitionSampler1160,fract(q.xz)).rgb*w.y+t.sample(transitionSampler1160,fract(q.xy)).rgb*w.z;}
inline float np1160TransitionTunnelFSChecker2(float2 q,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float2 f=fract(q*.5f)*2.f;return transitionMod1160(floor(f.x)+floor(f.y),2.f);}
inline float np1160TransitionTunnelFSHallChecker(float3 p,float3 n,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float3 q=np1160TransitionTunnelFSHallLocal(p,uni,texAlloy1160,texCore1160,texMirror1160)/2.8f,w=np1160TransitionTunnelFSHallWeights(n,uni,texAlloy1160,texCore1160,texMirror1160);return np1160TransitionTunnelFSChecker2(q.yz,uni,texAlloy1160,texCore1160,texMirror1160)*w.x+np1160TransitionTunnelFSChecker2(q.xz,uni,texAlloy1160,texCore1160,texMirror1160)*w.y+np1160TransitionTunnelFSChecker2(q.xy,uni,texAlloy1160,texCore1160,texMirror1160)*w.z;}
inline float4 np1160TransitionTunnelShade(TransitionV1160 in,float2 pointCoord,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float id=in.info.z,h=np1160TransitionTunnelFSHash(id,uni,texAlloy1160,texCore1160,texMirror1160),phase=in.world.z*.42f-uni.settings0.x*3.1f,pulse=pow(.5f+.5f*cos(phase),12.f);float3 n=normalize(in.normal),v=normalize(in.ray);float light=.48f+.52f*abs(dot(n,normalize(float3(.4f,.8f,.25f))));float lamp=uni.settings0.w>.5f?0.f:.25f*exp(-max(in.depth,0.f)*.055f);float3 col=float3(.02f);float seam=smoothstep(.88f,.975f,in.info.x),bevel=smoothstep(.68f,.89f,in.info.x)*(1.f-seam);float fog=uni.settings0.w>.5f?exp(-in.depth*.0008f):exp(-max(0.f,in.depth-7.f)*(uni.settings1.w>.5f?.0048f:(uni.settings0.y>.5f&&uni.settings0.y<1.5f?.011f:.018f)));
if(uni.settings0.y<.5f){
 float3 nn=normalize(cross(dfdx(in.world),dfdy(in.world)));if(dot(nn,n)<0.f)nn=-nn;
 float key=max(0.f,dot(nn,normalize(float3(.6f,.7f,.4f)))),fill=max(0.f,dot(nn,normalize(float3(-.5f,.1f,-.8f))));
 if(in.info.y>5.5f){float3 metal=mix(float3(.075f,.082f,.09f),float3(.21f,.19f,.17f),h);float lip=smoothstep(.55f,.96f,in.info.x);float3 refl=np1160TransitionTunnelFSEnv(reflect(-v,nn),uni,texAlloy1160,texCore1160,texMirror1160);col=metal*(.38f+.85f*key+.22f*fill+lamp)+refl*(.12f+.10f*h)+lip*float3(.035f,.014f,.006f);}
 else {col=float3(.050f,.014f,.007f)+float3(.22f,.038f,.004f)*(.55f+.45f*uni.settings0.z);}
}
else if(uni.settings0.y<1.5f){
 
 float3 gn=normalize(cross(dfdx(in.world),dfdy(in.world)));if(dot(gn,n)<0.f)gn=-gn;float3 nn=normalize(mix(n,gn,.16f));float3 ref=reflect(-v,nn);
 float strip=exp(-pow((ref.y+.28f*ref.x-.08f)*3.25f,2.f));
 float softbox=pow(max(0.f,dot(ref,normalize(float3(-.62f,.65f,.38f)))),12.f);
 float rimbox=pow(max(0.f,dot(ref,normalize(float3(.72f,-.34f,-.42f)))),22.f);
 float broad=pow(max(0.f,dot(ref,normalize(float3(.15f,.55f,-.82f)))),4.f);
 float fres=.65f+.35f*pow(1.f-clamp(dot(nn,v),0.f,1.f),4.f);
 col=(float3(.028f,.035f,.046f)+strip*float3(.30f,.34f,.39f)+softbox*float3(.74f,.78f,.81f)+rimbox*float3(.43f,.48f,.53f)+broad*float3(.12f,.15f,.19f))*fres;
 col+=float3(.025f,.027f,.031f)*(.55f+.45f*max(0.f,dot(nn,v)));
 
 if(uni.boreasRGB.w>0.f){float3 delta=uni.boreasPos.xyz-in.world;float dist=length(delta);float3 L=delta/max(dist,.001f);float q=dist/max(uni.boreasPos.w,.001f);float atten=(1.f-smoothstep(1.f,2.1f,q))/(1.f+q*q*4.f);float ndl=max(0.f,dot(nn,L));float3 H=normalize(L+v+float3(.00001f));float shine=pow(max(0.f,dot(nn,H)),52.f);float wash=pow(max(0.f,dot(nn,H)),10.f);float3 direct=uni.boreasRGB.xyz*ndl*(.15f+shine*1.45f+wash*.27f)*atten*uni.boreasRGB.w;col+=direct/(1.f+.65f*max(max(direct.r,direct.g),direct.b));}
}
else if(uni.settings0.y<2.5f){float3 ref=reflect(normalize(in.world-uni.eye.xyz),n);if(in.info.y>8.5f)col=float3(.009f,.012f,.017f)*(light+lamp);else col=uni.settings0.w>.5f?np1160TransitionTunnelFSEnv(ref,uni,texAlloy1160,texCore1160,texMirror1160)*1.45f:np1160TransitionTunnelFSMirrorContinuous(in.world,ref,n,uni,texAlloy1160,texCore1160,texMirror1160);}
else if(uni.settings0.y<3.5f){
 float3 nn=normalize(cross(dfdx(in.world),dfdy(in.world)));if(dot(nn,n)<0.f)nn=-nn;nn=normalize(mix(n,nn,.55f));
 float3 keyDir=normalize(float3(.48f,.82f,.24f)),fillDir=normalize(float3(-.66f,.18f,.72f));
 float key=max(0.f,dot(nn,keyDir)),fill=max(0.f,dot(nn,fillDir));
 float fres=pow(1.f-clamp(abs(dot(nn,v)),0.f,1.f),2.4f),specHi=pow(max(0.f,dot(nn,normalize(v+keyDir))),28.f);
 float cavity=clamp((.95f-in.info.x)*1.25f,0.f,1.f),ridge=smoothstep(.56f,.90f,in.info.x)*(1.f-seam),shadow=(1.f-key)*(.16f+.44f*cavity)+ridge*.12f;
 float3 shade=float3(.10f,.12f,.16f)+float3(1.00f,.98f,.94f)*key*1.02f+float3(.10f,.15f,.22f)*fill*.36f+float3(.07f,.14f,.22f)*fres*.34f;
 if(in.info.y>18.5f){ 
  float3 ref=reflect(-v,nn);float3 reflection=np1160TransitionTunnelFSEnv(ref,uni,texAlloy1160,texCore1160,texMirror1160);float facet=.34f+.66f*key;float crystalMask=mix(.70f,1.16f,clamp((in.info.x-.50f)/.35f,0.f,1.f));
  col=reflection*float3(.78f,.80f,.84f)*(1.02f*crystalMask)+float3(.018f,.021f,.028f)*(facet+lamp);
  col*=shade*(1.02f-shadow*.32f);
  col+=specHi*float3(.76f,.88f,1.0f)*.24f + fres*float3(.12f,.22f,.30f)*.14f;
 }else if(in.info.y>17.5f){ 
  float seamGlow=.32f+uni.settings0.z*(.44f+.46f*pulse);
  col=(float3(.10f,.36f,.42f)+float3(.08f,.48f,.56f)*key)*.34f + float3(.08f,.80f,.94f)*2.7f*seamGlow;
  col+=fres*float3(.04f,.40f,.56f)*.26f;
 }else if(in.info.y>9.5f){
  float3 base,emit;float metal,rough;np1160TransitionTunnelFSEclipseMaterial(in.info.y,base,metal,rough,emit,uni,texAlloy1160,texCore1160,texMirror1160);
  float3 texel=float3(1.f);if(in.info.y<16.f)texel=uni.settings1.w>.5f?np1160TransitionTunnelFSHallTex(texAlloy1160,in.world,nn,5.5f,uni,texAlloy1160,texCore1160,texMirror1160):texAlloy1160.sample(transitionSampler1160,float2(fract(in.tex.x*8.f),fract(in.tex.y*20.f))).rgb;
  float3 refl=np1160TransitionTunnelFSEnv(reflect(-v,nn),uni,texAlloy1160,texCore1160,texMirror1160);float fresnel=pow(1.f-clamp(abs(dot(nn,v)),0.f,1.f),4.f);
  float3 lit=base*texel*shade*(1.28f+.22f*(1.f-metal));
  float3 reflCol=refl*mix(float3(.045f),base,metal)*(.28f+.62f*(1.f-rough))*(.45f+.55f*fresnel);
  col=(lit+reflCol)*(1.f-shadow*.42f);
  col+=ridge*(.06f+metal*.08f)*base + bevel*(.03f+metal*.04f)*base;
  col+=emit*(.82f+uni.settings0.z*(.72f+.72f*pulse));
  if(in.info.y>15.5f){float3 neon=in.info.y<16.5f?float3(.055f,.91f,.94f):float3(.055f,.32f,1.f);float face=1.f-.38f*smoothstep(.72f,1.f,in.info.x);col+=neon*face*(.70f+.16f*pulse)*uni.settings2.x;}
  col+=specHi*mix(float3(.12f),base,metal)*(.16f+.26f*metal);
  col+=seam*float3(.09f,.78f,.92f)*(.045f+.18f*uni.settings0.z*pulse);
 }else if(in.info.y>8.5f){
  col=(float3(.10f,.11f,.13f)*shade*(.42f+lamp)+np1160TransitionTunnelFSEnv(reflect(-v,nn),uni,texAlloy1160,texCore1160,texMirror1160)*.16f)*(1.f-shadow*.30f);
 }
 else if(in.info.y>7.5f){
  col=np1160TransitionTunnelFSEnv(reflect(-v,nn),uni,texAlloy1160,texCore1160,texMirror1160)*float3(.80f,.81f,.84f)*1.52f+float3(.038f,.043f,.052f);
  col*=shade*(.88f+.12f*h);
 }
 else {
  float3 coreTex=uni.settings1.w>.5f?np1160TransitionTunnelFSHallTex(texCore1160,in.world,nn,11.f,uni,texAlloy1160,texCore1160,texMirror1160):texCore1160.sample(transitionSampler1160,float2(fract(in.tex.x),fract(in.tex.y*5.f))).rgb;
  col=coreTex*float3(.72f,.92f,.94f)*(.60f+.78f*uni.settings0.z)*(float3(.18f,.26f,.30f)+shade*.62f)+float3(.05f,.76f,.93f)*1.9f*(.065f+.17f*uni.settings0.z*(.5f+.5f*pulse));
  col+=fres*float3(.08f,.40f,.58f)*.12f;
 }
 float3 bounce=in.aetherDir*uni.settings2.x;
 float response=in.info.y>18.5f?.78f:in.info.y>17.5f?.28f:in.info.y>15.5f?.23f:in.info.y>9.5f?1.f:.80f;
 col+=bounce*response*(.84f+.16f*pulse);
}
else if(uni.settings0.y<4.5f){
 
 float facing=.48f+.52f*abs(dot(n,v));
 float wash=.82f+.18f*sin(in.world.z*.11f+in.world.y*.08f+in.world.x*.13f);
 float ambient=(.76f+.24f*facing)*wash;
 if(in.info.y>6.5f){float3 refl=np1160TransitionTunnelFSEnv(reflect(-v,n),uni,texAlloy1160,texCore1160,texMirror1160);float gleam=pow(max(0.f,dot(n,normalize(v+float3(.15f,.65f,-.35f)))),20.f);col=(float3(.24f,.27f,.32f)+refl*float3(.70f,.76f,.82f)*(.50f+.42f*h))*ambient+gleam*float3(.55f,.58f,.64f)*(.25f+.32f*pulse);}
 else{float2 pp=pointCoord-.5f;pp.y=-pp.y;float d=length(float2(dot(pp,in.morphDir),dot(pp,float2(-in.morphDir.y,in.morphDir.x))*in.morphStretch));if(d>.5f)discard_fragment();float star=pow(.5f+.5f*sin(uni.settings0.x*1.9f+h*67.f),18.f);float silver=.54f+.39f*h;float coreGlow=1.f-smoothstep(.20f,.50f,d);col=float3(.91f,.95f,1.f)*silver*ambient*coreGlow+float3(.82f,.91f,1.f)*star*uni.settings0.z*.55f*coreGlow;}
 
 fog=uni.settings0.w>.5f?exp(-in.depth*.0008f):exp(-max(0.f,in.depth-7.f)*(uni.settings1.w>.5f?.0018f:.008f));
 
 if(uni.settings1.z>=0.f)col*=.57f;
}
else if(uni.settings0.y<5.5f){float3 cyan=float3(.20f,.95f,.94f),blue=float3(.32f,.50f,1.f);float energy=.74f*uni.settings0.z;
 if(in.info.y>2.5f){float glow=.38f+.36f*pow(max(0.f,sin(in.tex.y*240.f*2.2f-uni.settings0.x*1.1f)),9.f);col=float3(0.f,.72f,1.f)*(.43f+glow*energy);}
 else{float edge=min(min(in.aetherBary.x,in.aetherBary.y),in.aetherBary.z),pixel=max(fwidth(edge),.0005f),line=1.f-smoothstep(0.f,pixel*1.5f+.006f,edge),aura=1.f-smoothstep(0.f,pixel*5.5f+.020f,edge);float3 d=normalize(in.aetherDir);float fres=pow(1.f-max(0.f,dot(n,v)),2.4f);float wave=sin(d.x*17.f+d.y*11.f+d.z*8.f-uni.settings0.x*1.6f+sin(d.z*13.f));float current=pow(max(0.f,wave),12.f);float lattice=pow(max(0.f,sin(d.x*27.f+d.y*15.f-uni.settings0.x*.9f)*sin(d.y*29.f-d.z*21.f+uni.settings0.x*.4f)),7.f);float3 wires=mix(blue,cyan,.48f+.38f*sin(d.y*9.f+uni.settings0.x*.37f));float flux=.43f+1.05f*current+.48f*lattice+fres*.80f;float3 bed=float3(.005f,.018f,.045f);if(in.info.y>1.5f){wires=mix(cyan,blue,h);flux=.48f+.26f*h+fres*.5f;bed=float3(.013f,.035f,.060f);}
 col=bed+wires*line*flux*(.54f+.34f*energy)+cyan*fres*(.08f+.20f*energy)+wires*(aura*.22f*energy+line*.10f);if(in.info.y<1.5f)col+=blue*pow(max(0.f,sin(d.x*14.f+d.y*11.f+uni.settings0.x*.26f)),18.f)*.07f;
 }}
else {col=uni.settings1.w>.5f?mix(float3(233.f,20.f,32.f),float3(249.f,249.f,246.f),smoothstep(.42f,.58f,np1160TransitionTunnelFSHallChecker(in.world,n,uni,texAlloy1160,texCore1160,texMirror1160)))/255.f:(in.info.y<2.5f?float3(233.f,20.f,32.f):float3(249.f,249.f,246.f))/255.f;col*=light+lamp;col+=float3(.13f)*pow(abs(dot(n,v)),8.f);}

if(uni.settings0.y>1.5f&&uni.settings0.y<2.5f&&uni.settings2.z>0.f){if(in.info.y<8.5f){float e=min(min(in.aetherBary.x,in.aetherBary.y),in.aetherBary.z);float edge=1.f-smoothstep(0.f,.065f,e);col*=1.f-edge*.48f*uni.settings2.z;}else col*=1.f-.30f*uni.settings2.z;}
if(uni.settings2.y>0.f){
 float mat=uni.settings0.y<.5f?.24f:uni.settings0.y<1.5f?.9f:uni.settings0.y<2.5f?.95f:uni.settings0.y<3.5f?.70f:uni.settings0.y<4.5f?.42f:uni.settings0.y<5.5f?.18f:.10f;
 float sh=uni.settings0.y>1.5f&&uni.settings0.y<2.5f?120.f:uni.settings0.y<1.5f?48.f:20.f;
 float3 ln=n;if(uni.settings0.y>.5f&&uni.settings0.y<1.5f){float3 gn=normalize(cross(dfdx(in.world),dfdy(in.world)));if(dot(gn,n)<0.f)gn=-gn;ln=normalize(mix(n,gn,.08f));}
 float response=uni.settings0.y<.5f?.92f:uni.settings0.y<1.5f?.48f:uni.settings0.y<2.5f?.67f:uni.settings0.y<3.5f?.92f:uni.settings0.y<4.5f?.95f:uni.settings0.y<5.5f?.72f:.80f;
 if(uni.settings0.y>1.5f&&uni.settings0.y<2.5f&&in.info.y>8.5f){mat=.08f;response=.10f;}
 if(uni.settings0.y>2.5f&&uni.settings0.y<3.5f&&in.info.y>15.5f&&in.info.y<18.5f)response=.42f;
 float3 direct=np1160TransitionTunnelFSFlyingDirect(in.world,ln,v,mat,sh,uni,texAlloy1160,texCore1160,texMirror1160)*response;
 if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f&&in.info.y<6.5f){float fall=1.f-smoothstep(.15f,.5f,length(pointCoord-.5f));direct*=fall;if(uni.settings1.z>=0.f)direct*=.45f;}
 
 direct=direct/(1.f+.72f*max(max(direct.r,direct.g),direct.b));
 col+=direct*(float3(1.f)-.58f*clamp(col,0.f,1.f));
}
if(uni.settings1.w>.5f&&uni.settings0.y>2.5f&&uni.settings0.y<3.5f&&in.info.y<16.f)col+=float3(.028f,.037f,.046f)*(.45f+.55f*max(0.f,dot(n,v)));
if(uni.settings1.w>.5f&&!(uni.settings0.y>3.5f&&uni.settings0.y<4.5f)){float pool=exp(-max(in.depth,0.f)*.015f),fac=max(0.f,dot(n,v));col*=1.02f+.22f*pool;if(uni.settings0.y<.5f||uni.settings0.y>2.5f&&uni.settings0.y<3.5f||uni.settings0.y>5.5f)col+=float3(.11f,.14f,.18f)*fac*pool*.32f;}
if(uni.settings2.w>.5f)for(int j=0;j<4;j++){float3 delta=uni.laserHeads[j].xyz-in.world;float d2=dot(delta,delta);if(d2<16.f && uni.laserHeads[j].w>0.f){float hot=exp(-d2*.9f)*uni.laserHeads[j].w;col+=float3(.85f,.025f,.009f)*hot*(.35f+.65f*max(0.f,dot(n,normalize(delta+float3(.0001f)))));}}if(uni.settings0.y>3.5f&&uni.settings0.y<4.5f&&uni.settings1.z>=0.f){return float4(col*fog,uni.settings1.z);}col=mix(float3(.004f,.008f,.016f),col,fog);return float4(col,1.f);}
fragment float4 np1160TransitionTunnelFragment(TransitionV1160 in [[stage_in]],constant TransitionU1160& uni [[buffer(5)]],texture2d<float> texAlloy1160 [[texture(0)]],texture2d<float> texCore1160 [[texture(1)]],texture2d<float> texMirror1160 [[texture(2)]]){return np1160TransitionTunnelShade(in,float2(.5f),uni,texAlloy1160,texCore1160,texMirror1160);}
fragment float4 np1160TransitionTunnelPointFragment(TransitionV1160 in [[stage_in]],float2 pointCoord [[point_coord]],constant TransitionU1160& uni [[buffer(5)]],texture2d<float> texAlloy1160 [[texture(0)]],texture2d<float> texCore1160 [[texture(1)]],texture2d<float> texMirror1160 [[texture(2)]]){return np1160TransitionTunnelShade(in,pointCoord,uni,texAlloy1160,texCore1160,texMirror1160);}
#endif
