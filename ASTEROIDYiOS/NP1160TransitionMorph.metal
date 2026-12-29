#if NP1160_NATIVE_CORE
#include "NP1160TransitionShader.metalh"
inline float np1160TransitionMorphVSHash(float n,constant TransitionU1160& uni){return fract(sin(n*127.1f+78.233f)*43758.5453f);}
inline float np1160TransitionMorphVSRamp(float t,float a,float b,constant TransitionU1160& uni){float q=clamp((t-a)/(b-a),0.f,1.f);return q*q*(3.f-2.f*q);}
inline float np1160TransitionMorphVSIntegratedRamp(float t,float a,float b,constant TransitionU1160& uni){float q=clamp((t-a)/(b-a),0.f,1.f);return (b-a)*q*q*q*(1.f-.5f*q)+max(0.f,t-b);}
inline float3 np1160TransitionMorphVSLinkedPath(float s,float4 abde,float ph,constant TransitionU1160& uni){float t=s/uni.route.x;float2 xy=float2((0.3f)*np1160TransitionMorphVSIntegratedRamp(t,0.16f,0.2f,uni)+(-0.56f)*np1160TransitionMorphVSIntegratedRamp(t,0.32f,0.36f,uni)+(0.5f)*np1160TransitionMorphVSIntegratedRamp(t,0.57f,0.61f,uni)+(-0.24f)*np1160TransitionMorphVSIntegratedRamp(t,0.83f,0.87f,uni),(-0.58f)*np1160TransitionMorphVSIntegratedRamp(t,0.235f,0.275f,uni)+(0.58f)*np1160TransitionMorphVSIntegratedRamp(t,0.36f,0.4f,uni)+(-0.72f)*np1160TransitionMorphVSIntegratedRamp(t,0.655f,0.695f,uni)+(0.72f)*np1160TransitionMorphVSIntegratedRamp(t,0.79f,0.83f,uni));return float3(uni.routeShape.xy+xy*uni.route.x*uni.routeShape.zw,s);}
inline float3 np1160TransitionMorphVSLinkedTangent(float s,float4 abde,float ph,constant TransitionU1160& uni){float t=s/uni.route.x;float2 xy=float2((0.3f)*np1160TransitionMorphVSRamp(t,0.16f,0.2f,uni)+(-0.56f)*np1160TransitionMorphVSRamp(t,0.32f,0.36f,uni)+(0.5f)*np1160TransitionMorphVSRamp(t,0.57f,0.61f,uni)+(-0.24f)*np1160TransitionMorphVSRamp(t,0.83f,0.87f,uni),(-0.58f)*np1160TransitionMorphVSRamp(t,0.235f,0.275f,uni)+(0.58f)*np1160TransitionMorphVSRamp(t,0.36f,0.4f,uni)+(-0.72f)*np1160TransitionMorphVSRamp(t,0.655f,0.695f,uni)+(0.72f)*np1160TransitionMorphVSRamp(t,0.79f,0.83f,uni));return normalize(float3(xy*uni.routeShape.zw,1.f));}
inline float np1160TransitionMorphVSRouteExpansion(float s,constant TransitionU1160& uni){float t=s/uni.route.x;return uni.route.y*(2.4f*(np1160TransitionMorphVSRamp(t,0.055f,0.085f,uni)-np1160TransitionMorphVSRamp(t,0.135f,0.16f,uni))+3.5f*(np1160TransitionMorphVSRamp(t,0.4f,0.44f,uni)-np1160TransitionMorphVSRamp(t,0.51f,0.55f,uni))+2.9f*(np1160TransitionMorphVSRamp(t,0.7f,0.73f,uni)-np1160TransitionMorphVSRamp(t,0.77f,0.8f,uni)));}
inline float np1160TransitionMorphVSIrregularRadius(float s,float a,float world,constant TransitionU1160& uni){
 float4 p=world<4.5f?float4(.58f,.72f,.56f,.28f):float4(.65f,.76f,.53f,.34f);
 float ph=world*.91f;float q=clamp(min(s,uni.route.x+6.f-s)/7.f,0.f,1.f);
 return q*q*(3.f-2.f*q)*(p.x+p.y*sin(2.f*a+s*.047f+ph)+p.z*sin(3.f*a-s*.079f+ph*1.7f)+p.w*sin(5.f*a+s*.127f-ph));
}
inline float3 np1160TransitionMorphVSMorphOffset(float t,constant TransitionU1160& uni,float2 uv,float3 meta){


 float s=uv.y*240.f,k=6.28318530718f/120.f,a=uv.x*6.28318530718f,layer=transitionMod1160(meta.z,5.f);
 float3 tangent=np1160TransitionMorphVSLinkedTangent(s,float4(7.f,7.f,1.4f,2.2f),2.6f,uni);
 float3 r=normalize(cross(float3(0.f,1.f,0.f),tangent)),u=cross(tangent,r),radial=r*cos(a)+u*sin(a),around=cross(tangent,radial);
 float phase=layer*1.41f,dir=transitionMod1160(layer,2.f)<.5f?1.f:-1.f;
 float angle=dir*(.18f+.035f*layer)*sin(t*(.72f+.12f*layer)+phase+s*.028f)+.06f*sin(t*1.3f+s*.07f+phase);
 float radius=4.8f+np1160TransitionMorphVSRouteExpansion(s,uni)+.08f+.20f*layer+np1160TransitionMorphVSIrregularRadius(s,a,4.f,uni);
 float swell=.14f*sin(t*1.6f+s*.17f+a*3.f+phase)+.055f*cos(t*2.1f-a*5.f+s*.23f);
 float delta=np1160TransitionMorphVSIrregularRadius(s,a+angle,4.f,uni)-np1160TransitionMorphVSIrregularRadius(s,a,4.f,uni);
 return (radial*(cos(angle)-1.f)+around*sin(angle))*radius+(radial*cos(angle)+around*sin(angle))*delta-radial*swell+tangent*(.28f*sin(t*.94f+phase+s*.04f));
}
vertex TransitionV1160 np1160TransitionMorphVertex(uint id [[vertex_id]],device const float* buffer [[buffer(0)]],constant TransitionU1160& uni [[buffer(5)]],constant uint &width [[buffer(6)]]){TransitionV1160 out={};out.pointSize=1;device const float* vertexData=buffer+id*width;float3 p=float3(vertexData[0],vertexData[1],vertexData[2]),n=float3(vertexData[3],vertexData[4],vertexData[5]),meta=float3(vertexData[6],vertexData[7],width==13?0.f:vertexData[8]);float2 uv=width==9?float2(0):width==13?float2(vertexData[8],vertexData[9]):float2(vertexData[9],vertexData[10]);float3 eLight=width==13?float3(vertexData[10],vertexData[11],vertexData[12]):width==14?float3(vertexData[11],vertexData[12],vertexData[13]):float3(0);float3 cur=p+np1160TransitionMorphVSMorphOffset(uni.settings0.x,uni,uv,meta)*uni.settings0.z,q=cur;float h=np1160TransitionMorphVSHash(meta.z,uni);if(uni.settings1.z>=0.f)q+=(np1160TransitionMorphVSMorphOffset(uni.settings1.x,uni,uv,meta)*uni.settings0.z-(cur-p))*uni.settings1.y;
float3 v=q-uni.eye.xyz;float z=dot(v,uni.forward.xyz);out.world=q;out.normal=n;out.info=meta;out.depth=z;out.ray=normalize(-v);float nearP=.09f,farP=uni.settings0.w>.5f?5000.f:750.f;out.position=float4(dot(v,uni.right.xyz)*uni.lensViewport.x,dot(v,uni.up.xyz)*uni.lensViewport.y,((farP+nearP)/(farP-nearP))*z-2.f*farP*nearP/(farP-nearP),z);
out.pointSize=clamp((uni.settings0.w>.5f?3.2f:43.f/max(z,.2f))*(.75f+1.15f*h),1.6f,13.f);out.morphDir=float2(1.f,0.f);out.morphStretch=1.f;if(uni.settings1.z>=0.f&&meta.y<6.5f){float3 cv=cur-uni.eye.xyz;float cz=max(dot(cv,uni.forward.xyz),.09f);float2 old=out.position.xy/max(z,.09f),now=float2(dot(cv,uni.right.xyz)*uni.lensViewport.x,dot(cv,uni.up.xyz)*uni.lensViewport.y)/cz;float2 delta=(now-old)*uni.lensViewport.zw*.5f;float speed=length(delta);if(speed>.001f)out.morphDir=delta/speed;out.morphStretch=clamp(1.f+speed*.065f,1.f,3.4f);out.pointSize=clamp(out.pointSize*out.morphStretch*.85f,1.f,24.f);}out.position.z=(out.position.z+out.position.w)*.5f;return out;}
inline float np1160TransitionMorphFSHash(float n,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){return fract(sin(n*127.1f+78.233f)*43758.5453f);}
inline float3 np1160TransitionMorphFSEnv(float3 d,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float band=exp(-pow((d.y+.27f*d.x)*5.f,2.f));float neb=pow(max(0.f,sin(d.x*7.f+d.z*3.f)*cos(d.y*8.f)),3.f);float lamps=pow(max(0.f,dot(d,normalize(float3(.4f,.8f,-.25f)))),28.f)+pow(max(0.f,dot(d,normalize(float3(-.6f,.15f,.65f)))),36.f);return float3(.018f,.023f,.034f)+band*float3(.43f,.58f,.82f)+neb*float3(.29f,.12f,.19f)+lamps*float3(1.f,.92f,.8f);}
inline float3 np1160TransitionMorphFSFlyingDirect(float3 p,float3 n,float3 v,float metallic,float shininess,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){
 float3 sum=float3(0.f);if(uni.settings2.y<=0.f)return sum;
 for(int j=0;j<3;j++){
  float3 delta=uni.flyPosition[j].xyz-p;float d=length(delta),q=d/max(.01f,uni.flyPosition[j].w);if(q>=1.8f)continue;float3 L=delta/max(d,.001f);
  
  float a=(1.f-smoothstep(.85f,1.8f,q))/(1.f+2.8f*q*q);
  float ndl=max(0.f,dot(n,L));float3 H=normalize(L+v+float3(.00001f));float nh=max(0.f,dot(n,H));
  float spec=pow(nh,shininess),broad=pow(nh,8.f);
  
  float diffuse=ndl*(.78f-.24f*metallic);
  float reflection=ndl*(spec*(.52f+1.9f*metallic)+broad*(.13f+.32f*metallic));
  sum+=uni.flyColor[j].rgb*a*(diffuse+reflection);
 }
 return sum*(1.15f*uni.settings2.y);
}
inline float4 np1160TransitionMorphShade(TransitionV1160 in,float2 pointCoord,constant TransitionU1160& uni,texture2d<float> texAlloy1160,texture2d<float> texCore1160,texture2d<float> texMirror1160){float h=np1160TransitionMorphFSHash(in.info.z,uni,texAlloy1160,texCore1160,texMirror1160),pulse=pow(.5f+.5f*cos(in.world.z*.42f-uni.settings0.x*3.1f),12.f);float3 n=normalize(in.normal),v=normalize(in.ray),col=float3(.02f);float fog=1.f;

 
 float facing=.48f+.52f*abs(dot(n,v));
 float wash=.82f+.18f*sin(in.world.z*.11f+in.world.y*.08f+in.world.x*.13f);
 float ambient=(.76f+.24f*facing)*wash;
 if(in.info.y>6.5f){float3 refl=np1160TransitionMorphFSEnv(reflect(-v,n),uni,texAlloy1160,texCore1160,texMirror1160);float gleam=pow(max(0.f,dot(n,normalize(v+float3(.15f,.65f,-.35f)))),20.f);col=(float3(.24f,.27f,.32f)+refl*float3(.70f,.76f,.82f)*(.50f+.42f*h))*ambient+gleam*float3(.55f,.58f,.64f)*(.25f+.32f*pulse);}
 else{float2 pp=pointCoord-.5f;pp.y=-pp.y;float d=length(float2(dot(pp,in.morphDir),dot(pp,float2(-in.morphDir.y,in.morphDir.x))*in.morphStretch));if(d>.5f)discard_fragment();float star=pow(.5f+.5f*sin(uni.settings0.x*1.9f+h*67.f),18.f);float silver=.54f+.39f*h;float coreGlow=1.f-smoothstep(.20f,.50f,d);col=float3(.91f,.95f,1.f)*silver*ambient*coreGlow+float3(.82f,.91f,1.f)*star*uni.settings0.z*.55f*coreGlow;}
 
 fog=uni.settings0.w>.5f?exp(-in.depth*.0008f):exp(-max(0.f,in.depth-7.f)* .008f);
 
 if(uni.settings1.z>=0.f)col*=.57f;
if(uni.settings2.y>0.f){float3 direct=np1160TransitionMorphFSFlyingDirect(in.world,n,v,.42f,20.f,uni,texAlloy1160,texCore1160,texMirror1160)*.95f;if(in.info.y<6.5f){float fall=1.f-smoothstep(.15f,.5f,length(pointCoord-.5f));direct*=fall;if(uni.settings1.z>=0.f)direct*=.45f;}direct=direct/(1.f+.72f*max(max(direct.r,direct.g),direct.b));col+=direct*(float3(1.f)-.58f*clamp(col,0.f,1.f));}
if(uni.settings2.w>.5f)for(int j=0;j<4;j++){float3 delta=uni.laserHeads[j].xyz-in.world;float d2=dot(delta,delta);if(d2<16.f && uni.laserHeads[j].w>0.f){float hot=exp(-d2*.9f)*uni.laserHeads[j].w;col+=float3(.85f,.025f,.009f)*hot*(.35f+.65f*max(0.f,dot(n,normalize(delta+float3(.0001f)))));}}if(uni.settings1.z>=0.f){float fade=1.f-smoothstep(42.f,78.f,in.depth);return float4(col*fog,uni.settings1.z*fade);}col=mix(float3(.004f,.008f,.016f),col,fog);return float4(col,1.f);}
fragment float4 np1160TransitionMorphFragment(TransitionV1160 in [[stage_in]],constant TransitionU1160& uni [[buffer(5)]],texture2d<float> texAlloy1160 [[texture(0)]],texture2d<float> texCore1160 [[texture(1)]],texture2d<float> texMirror1160 [[texture(2)]]){return np1160TransitionMorphShade(in,float2(.5f),uni,texAlloy1160,texCore1160,texMirror1160);}
fragment float4 np1160TransitionMorphPointFragment(TransitionV1160 in [[stage_in]],float2 pointCoord [[point_coord]],constant TransitionU1160& uni [[buffer(5)]],texture2d<float> texAlloy1160 [[texture(0)]],texture2d<float> texCore1160 [[texture(1)]],texture2d<float> texMirror1160 [[texture(2)]]){return np1160TransitionMorphShade(in,pointCoord,uni,texAlloy1160,texCore1160,texMirror1160);}
#endif
