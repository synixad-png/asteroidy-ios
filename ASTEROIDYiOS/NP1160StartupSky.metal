#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct StartupSkyU1160{float4x4 vp;float4 eye,forward,right,up,sun,lens,coarseA,coarseB,viewport,exposure,motion;};
struct StartupSkyV1160{float4 position [[position]];float2 uv;};
struct StartupStarV1160{float4 position [[position]];float pointSize [[point_size]];float3 color;float lum,halo,depth;};
struct StartupCloudV1160{float4 color [[color(0)]],transmission [[color(1)]];};
constexpr sampler skyClamp1160(address::clamp_to_edge,filter::linear);
constexpr sampler skyRepeat1160(address::repeat,filter::linear);
inline float skyMod1160(float a,float b){return a-b*floor(a/b);}
inline float3 skyMod1160(float3 a,float b){return a-b*floor(a/b);}
inline float2 skyUV1160(float2 uv){return float2(uv.x,1.f-uv.y);}
vertex StartupSkyV1160 np1160SkyScreen(uint id [[vertex_id]]){float2 p=float2(float((id<<1)&2),float(id&2));return {float4(p*2.f-1.f,0.f,1.f),p};}

inline float np1160SkySpaceH3(float3 p,constant StartupSkyU1160& u){p=fract(p*.1031f);p+=dot(p,p.yxz+33.33f);return fract((p.x+p.y)*p.z);}
inline float np1160SkySpacePn(float3 p,float period,constant StartupSkyU1160& u){float3 i=floor(p),f=fract(p);f=f*f*(3.f-2.f*f);float3 a=skyMod1160(i,period),b=skyMod1160(i+1.f,period);return mix(mix(mix(np1160SkySpaceH3(a,u),np1160SkySpaceH3(float3(b.x,a.y,a.z),u),f.x),mix(np1160SkySpaceH3(float3(a.x,b.y,a.z),u),np1160SkySpaceH3(float3(b.x,b.y,a.z),u),f.x),f.y),mix(mix(np1160SkySpaceH3(float3(a.x,a.y,b.z),u),np1160SkySpaceH3(float3(b.x,a.y,b.z),u),f.x),mix(np1160SkySpaceH3(float3(a.x,b.y,b.z),u),np1160SkySpaceH3(b,u),f.x),f.y),f.z);}
inline float np1160SkySpaceCloud(float3 p,constant StartupSkyU1160& u){return .57f*np1160SkySpacePn(p/16.f,32.f,u)+.28f*np1160SkySpacePn(p/8.f+float3(3.2f,5.1f,7.3f),64.f,u)+.15f*np1160SkySpacePn(p/4.f+float3(9.3f,1.2f,4.7f),128.f,u);}
fragment float4 np1160SkySpace( StartupSkyV1160 stage [[stage_in]],constant StartupSkyU1160& u [[buffer(0)]]){float2 ndc=stage.uv*2.f-1.f;float3 ray=normalize(u.forward.xyz+u.right.xyz*ndc.x*u.lens.x*u.lens.y+u.up.xyz*ndc.y*u.lens.y);float3 col=float3(.00060f,.0011f,.0044f);float haze=0.f,bulge=0.f,tint=0.f;for(int i=0;i<5;i++){float3 p=u.eye.xyz+ray*(3.f+float(i)*5.f);float n=np1160SkySpaceCloud(p,u);float dark=np1160SkySpacePn(p/8.f+float3(4.f,8.f,12.f),64.f,u);haze+=.17f+.54f*smoothstep(.22f,.82f,n)*(1.f-.52f*smoothstep(.46f,.79f,dark));bulge+=pow(n,3.f);tint+=np1160SkySpacePn(p/16.f+float3(11.f,6.f,2.f),32.f,u);}haze*=.20f;bulge*=.20f;tint*=.20f;
float3 neb=mix(float3(.045f,.155f,.315f),float3(.145f,.082f,.295f),smoothstep(.2f,.8f,tint));col+=neb*haze*1.f*1.65f;col+=float3(.18f,.23f,.36f)*pow(haze,1.8f)*1.f*.23f;col+=float3(.40f,.38f,.57f)*bulge*1.f*.32f;col+=float3(.045f,.12f,.27f)*pow(haze,.52f)*1.f*.32f;float lum=dot(col,float3(.2126f,.7152f,.0722f));col=mix(float3(lum),col,1.5f)*1.f*.40f;return float4(1.f-exp(-max(col,float3(0.f))*1.28f),1.f);}
inline float np1160SkyNebulaH3(float3 p,constant StartupSkyU1160& u){p=fract(p*.1031f);p+=dot(p,p.yxz+33.33f);return fract((p.x+p.y)*p.z);}
inline float np1160SkyNebulaPn(float3 p,float period,constant StartupSkyU1160& u){float3 i=floor(p),f=fract(p);f=f*f*(3.f-2.f*f);float3 a=skyMod1160(i,period),b=skyMod1160(i+1.f,period);return mix(mix(mix(np1160SkyNebulaH3(a,u),np1160SkyNebulaH3(float3(b.x,a.y,a.z),u),f.x),mix(np1160SkyNebulaH3(float3(a.x,b.y,a.z),u),np1160SkyNebulaH3(float3(b.x,b.y,a.z),u),f.x),f.y),mix(mix(np1160SkyNebulaH3(float3(a.x,a.y,b.z),u),np1160SkyNebulaH3(float3(b.x,a.y,b.z),u),f.x),mix(np1160SkyNebulaH3(float3(a.x,b.y,b.z),u),np1160SkyNebulaH3(b,u),f.x),f.y),f.z);}
inline float np1160SkyNebulaCloud(float3 p,constant StartupSkyU1160& u){return .57f*np1160SkyNebulaPn(p/16.f,32.f,u)+.28f*np1160SkyNebulaPn(p/8.f+float3(3.2f,5.1f,7.3f),64.f,u)+.15f*np1160SkyNebulaPn(p/4.f+float3(9.3f,1.2f,4.7f),128.f,u);}
inline float3 np1160SkyNebulaPaletteA(float t,constant StartupSkyU1160& u){float3 A1=float3(.075f,.63f,1.22f),B1=float3(.66f,.19f,.91f),C1=float3(.22f,.21f,.75f);return mix(mix(A1,B1,smoothstep(.24f,.78f,t)),C1,smoothstep(.68f,.96f,t)*.24f);}
inline float3 np1160SkyNebulaPaletteB(float t,constant StartupSkyU1160& u){float3 A2=float3(.10f,.48f,1.12f),B2=float3(1.10f,.40f,.14f),C2=float3(.56f,.22f,.60f);return mix(mix(A2,B2,smoothstep(.20f,.74f,t)),C2,smoothstep(.55f,.95f,t)*.28f);}
inline float3 np1160SkyNebulaPaletteC(float t,constant StartupSkyU1160& u){float3 A3=float3(.18f,.84f,.82f),B3=float3(.98f,.28f,.56f),C3=float3(.90f,.60f,.18f);return mix(mix(A3,B3,smoothstep(.28f,.72f,t)),C3,smoothstep(.48f,.92f,t)*.22f);}
inline float np1160SkyNebulaStarGlow(float3 pos, float3 center, float power,constant StartupSkyU1160& u){float3 d=pos-center;return power/(1.0f+dot(d,d)*.055f);}
fragment float4 np1160SkyNebula( StartupSkyV1160 stage [[stage_in]],constant StartupSkyU1160& u [[buffer(0)]]){float2 v=stage.uv*2.f-1.f;float3 ray=normalize(u.forward.xyz+u.right.xyz*(v.x*u.lens.x*u.lens.y)+u.up.xyz*(v.y*u.lens.y));
 float3 accum=float3(0.f);float stepLen=2.8f*1.1f;
 float3 star1=u.eye.xyz+float3(13.0f*sin(u.lens.z*.11f), 7.0f*cos(u.lens.z*.09f), 24.0f+4.0f*sin(u.lens.z*.05f));
 float3 star2=u.eye.xyz+float3(-16.0f*cos(u.lens.z*.07f), 10.0f*sin(u.lens.z*.08f), 33.0f);
 float3 star3=u.eye.xyz+float3(8.0f*sin(u.lens.z*.13f+1.7f), -9.0f*cos(u.lens.z*.10f), 17.0f);
 for(int i=0;i<6;i++){
   float3 pos=u.eye.xyz+ray*(float(i)+.5f)*stepLen+float3(0.f,skyMod1160(u.lens.z*.013f,512.f),0.f);
   float n=np1160SkyNebulaCloud(pos,u),fine=np1160SkyNebulaPn(pos/4.f+float3(7.f,2.f,11.f),128.f,u),voids=np1160SkyNebulaPn(pos/8.f+float3(4.1f,3.7f,9.2f),64.f,u);
   float wisps=smoothstep(.29f,.72f,n*.82f+fine*.37f);
   float density=(.09f+1.05f*pow(wisps,2.1f))*(1.f-smoothstep(.39f,.72f,voids)*.85f);
   float tint=np1160SkyNebulaPn(pos/16.f+float3(5.3f,9.f,3.f),32.f,u);
   float cycle=fract(u.lens.z*.018f+u.lens.w+dot(pos,float3(.0012f,.0008f,.0010f)));
   float3 c1=np1160SkyNebulaPaletteA(tint,u),c2=np1160SkyNebulaPaletteB(tint,u),c3=np1160SkyNebulaPaletteC(tint,u);
   float3 color=mix(mix(mix(c1,c2,smoothstep(.10f,.52f,cycle)),c3,smoothstep(.56f,.94f,cycle)),c1,smoothstep(.94f,1.f,cycle));
   float sunScatter=pow(max(0.0f,dot(ray,u.sun.xyz)),4.0f)*density*1.6f;
   float starLight=np1160SkyNebulaStarGlow(pos,star1,1.6f,u)+np1160SkyNebulaStarGlow(pos,star2,1.3f,u)+np1160SkyNebulaStarGlow(pos,star3,1.1f,u);
   float3 lighting=float3(.95f,.72f,.48f)*sunScatter + float3(.52f,.72f,1.0f)*starLight;
   accum+=(color*(.72f+lighting)+lighting*.20f)*density*stepLen*.018f;
 }
 return float4(1.f-exp(-max(accum*.9f*.70f,float3(0.f))),1.f);
}
inline float4 np1160SkyCloudSampleField(float3 p,constant StartupSkyU1160& u,texture3d<float> uNoise){return uNoise.sample(skyRepeat1160,p/512.f);}
inline float3 np1160SkyCloudPaletteA(float t,constant StartupSkyU1160& u,texture3d<float> uNoise){float3 blue=float3(.035f,.20f,.43f), violet=float3(.29f,.075f,.36f), cyan=float3(.16f,.52f,.68f);return mix(mix(blue,violet,smoothstep(.28f,.72f,t)),cyan,smoothstep(.60f,.92f,t)*.24f);}
inline float3 np1160SkyCloudPaletteB(float t,constant StartupSkyU1160& u,texture3d<float> uNoise){float3 blue=float3(.035f,.16f,.38f), ember=float3(.46f,.13f,.038f), mag=float3(.64f,.24f,.52f);return mix(mix(blue,ember,smoothstep(.28f,.72f,t)),mag,smoothstep(.56f,.91f,t)*.20f);}
inline float3 np1160SkyCloudPaletteC(float t,constant StartupSkyU1160& u,texture3d<float> uNoise){float3 mint=float3(.08f,.30f,.26f), gold=float3(.54f,.34f,.08f), rose=float3(.44f,.12f,.24f);return mix(mix(mint,gold,smoothstep(.22f,.76f,t)),rose,smoothstep(.52f,.90f,t)*.25f);}
inline float np1160SkyCloudStarGlow(float3 pos, float3 center, float power,constant StartupSkyU1160& u,texture3d<float> uNoise){float3 d=pos-center;return power/(1.0f+dot(d,d)*.06f);}
fragment StartupCloudV1160 np1160SkyCloud( StartupSkyV1160 stage [[stage_in]],constant StartupSkyU1160& u [[buffer(0)]],texture3d<float> uNoise [[texture(0)]]){StartupCloudV1160 result;
 float2 v=stage.uv*2.f-1.f;float3 ray=normalize(u.forward.xyz+u.right.xyz*v.x*u.lens.x*u.lens.y+u.up.xyz*v.y*u.lens.y);
 float3 motion=float3(0.f,skyMod1160(u.lens.z*.023f,512.f),0.f);float T=1.f;float3 L=float3(0.f);float4 depths=float4(1.f);
 float3 star1=u.eye.xyz+float3(12.0f*sin(u.lens.z*.11f), 6.0f*cos(u.lens.z*.09f), 19.0f+5.0f*sin(u.lens.z*.05f));
 float3 star2=u.eye.xyz+float3(-18.0f*cos(u.lens.z*.07f), 11.0f*sin(u.lens.z*.08f), 31.0f);
 float3 star3=u.eye.xyz+float3(9.0f*sin(u.lens.z*.13f+1.7f), -10.0f*cos(u.lens.z*.10f), 16.0f);
 for(int layer=0;layer<4;layer++){
  float lo=layer==0?0.f:layer==1?6.f:layer==2?14.f:26.f;
  float hi=layer==0?6.f:layer==1?14.f:layer==2?26.f:48.f;
  float ds=(hi-lo)*.25f;
  for(int j=0;j<4;j++){
   float3 pos=u.eye.xyz+ray*(lo+(float(j)+.5f)*ds)+motion;
   float4 broad=np1160SkyCloudSampleField(pos*2.f+float3(83.f,29.f,171.f),u,uNoise);
   float4 fine=np1160SkyCloudSampleField(pos*4.f+float3(43.f,191.f,7.f),u,uNoise);
   float4 wisps=np1160SkyCloudSampleField(pos*8.f+float3(101.f,13.f,73.f),u,uNoise);
   float banks=smoothstep(.40f,.65f,broad.r*.65f+broad.g*.35f+(fine.b-.5f)*.22f);
   float eddies=smoothstep(.40f,.72f,fine.g*.65f+fine.b*.35f)*smoothstep(.23f,.66f,broad.g);
   float threads=pow(1.f-abs(wisps.b*2.f-1.f),3.f)*smoothstep(.48f,.75f,fine.r);
   float holes=smoothstep(.36f,.72f,broad.a*.55f+fine.a*.45f);
   float4 coarseA=np1160SkyCloudSampleField(pos*.55f+u.coarseA.xyz+float3(17.f,59.f,101.f),u,uNoise);
   float4 coarseB=np1160SkyCloudSampleField(pos*.24f+u.coarseB.xyz+float3(91.f,11.f,37.f),u,uNoise);
   float pocketA=smoothstep(.54f,.77f,coarseA.r*.58f+coarseA.b*.42f);
   float pocketB=smoothstep(.48f,.72f,coarseB.g*.66f+coarseB.r*.34f);
   float lanes=1.f-smoothstep(.28f,.62f,coarseB.a*.78f+coarseA.a*.22f);
   float pocketMask=clamp(pocketA*(.45f+.55f*pocketB)-lanes*.28f,0.f,1.f);
   pocketMask=pow(pocketMask,1.15f);
   float localShape=(.12f*banks*banks+.11f*eddies*eddies+.034f*threads*1.7f)*(.28f+.72f*holes);
   float rho=localShape*1.f*pocketMask;
   float a=1.f-exp(-rho*ds);
   float cycle=fract(u.lens.z*.017f+u.lens.w+dot(pos,float3(.0011f,.0007f,.0009f)));
   float3 c1=np1160SkyCloudPaletteA(broad.g,u,uNoise),c2=np1160SkyCloudPaletteB(broad.g,u,uNoise),c3=np1160SkyCloudPaletteC(broad.g,u,uNoise);
   float3 color=mix(mix(mix(c1,c2,smoothstep(.10f,.52f,cycle)),c3,smoothstep(.58f,.94f,cycle)),c1,smoothstep(.94f,1.f,cycle));
   float phase=pow(max(0.0f,dot(ray,u.sun.xyz)),5.0f);
   float sunScatter=phase*(.20f+.80f*holes)*pocketMask;
   float starLight=np1160SkyCloudStarGlow(pos,star1,1.7f,u,uNoise)+np1160SkyCloudStarGlow(pos,star2,1.3f,u,uNoise)+np1160SkyCloudStarGlow(pos,star3,1.0f,u,uNoise);
   float3 scatter=float3(1.0f,.76f,.50f)*sunScatter + float3(.45f,.70f,1.0f)*starLight;
   color*= (.13f+.86f*eddies+.64f*threads+.52f*4.f*banks*(1.f-banks))*1.f*(.30f+.95f*pocketMask);
   color += scatter*(.09f+.24f*rho);
   L+=T*a*color; T*=1.f-a;
  }
  depths[layer]=T;
 }
 result.color=float4(L,T);result.transmission=depths;
return result;}
fragment float4 np1160SkyCopy( StartupSkyV1160 stage [[stage_in]],constant StartupSkyU1160& u [[buffer(0)]],texture2d<float> uScene [[texture(0)]],texture2d<float> uCloudColor [[texture(1)]]){float3 base=uScene.sample(skyClamp1160,skyUV1160(stage.uv)).rgb;if(1!=0){float4 c=uCloudColor.sample(skyClamp1160,skyUV1160(stage.uv));base=base*c.a+c.rgb;}return float4(base,1.f);}
inline float np1160SkyStarsStarTransmission(float4 q,float d,constant StartupSkyU1160& u,texture2d<float> uCloudDepth){if(d<=6.f)return mix(1.f,q.r,d/6.f);if(d<=14.f)return mix(q.r,q.g,(d-6.f)/8.f);if(d<=26.f)return mix(q.g,q.b,(d-14.f)/12.f);return mix(q.b,q.a,clamp((d-26.f)/22.f,0.f,1.f));}
fragment float4 np1160SkyStars( StartupStarV1160 stage [[stage_in]],float2 pointCoord [[point_coord]],constant StartupSkyU1160& u [[buffer(0)]],texture2d<float> uCloudDepth [[texture(0)]]){
 float2 p=(pointCoord-.5f)*2.f;float r2=dot(p,p);
 float core=exp(-r2*18.0f);
 float halo=exp(-r2*(2.4f+3.2f*(1.f-stage.halo)));
 float disk=core*(.81f)+halo*(.13f+.22f*stage.halo);
 float value=disk*stage.lum;
 if(value<.004f)discard_fragment();
 if(1!=0)value*=np1160SkyStarsStarTransmission(uCloudDepth.sample(skyClamp1160,stage.position.xy/u.viewport.xy),stage.depth,u,uCloudDepth);
 return float4(stage.color*value,1.0f);
}
fragment float4 np1160SkyExposure938( StartupSkyV1160 stage [[stage_in]],constant StartupSkyU1160& u [[buffer(0)]],texture2d<float> uScene [[texture(0)]],texture2d<float> uPrevious [[texture(1)]]){float avg=0.f;for(int y=0;y<8;y++)for(int x=0;x<8;x++){
 float2 uv=(float2(x,y)+.5f)/8.f;avg+=dot(uScene.sample(skyClamp1160,skyUV1160(uv),level(0.f)).rgb,float3(.2126f,.7152f,.0722f));}
 float target=clamp(.30f/max(avg/64.f,.025f),.72f,1.65f);
 float value=int(u.exposure.y)!=0?target:mix(uPrevious.read(uint2(0)).r,target,u.exposure.x);
 return float4(value,0.f,0.f,1.f);
}
inline float np1160SkyToneLum(float3 c,constant StartupSkyU1160& u,texture2d<float> uScene,texture2d<float> uAdaptedExposure){return dot(c,float3(.2126f,.7152f,.0722f));}
inline float3 np1160SkyToneSampleScene(float2 uv,constant StartupSkyU1160& u,texture2d<float> uScene,texture2d<float> uAdaptedExposure){return uScene.sample(skyClamp1160,skyUV1160(clamp(uv,float2(0.f),float2(1.f)))).rgb;}
inline float3 np1160SkyToneSolarRays(float2 p,float d,float r,float t,constant StartupSkyU1160& u,texture2d<float> uScene,texture2d<float> uAdaptedExposure){
 float theta=atan2(p.x,p.y); float rays=0.0f;
 for(int i=0;i<7;i++){
  float k=float(i);
  float center=(k-3.0f)*.195f;
  float bend=.053f*sin(t*.36f+k*1.73f+d*6.2f)+.027f*sin(t*.23f-k*.92f+d*10.0f);
  float drift=.014f*sin(t*.47f+k*2.4f);
  float span=.085f+d*.06f;
  float angular=(theta-center-bend-drift)/span;
  float streak=exp(-angular*angular*1.4f);
  float flicker=.76f+.24f*sin(t*.64f+k*1.7f);
  rays+=streak*flicker*(.065f+.02f*sin(k*4.1f));
 }
 float outward=smoothstep(r*.75f,r*1.7f,d)*(1.0f-smoothstep(.15f,.70f,d));
 float up=smoothstep(-.01f,.22f,p.y);
 float fade=pow(max(0.0f,1.f-d*.8f),1.4f);
 return float3(1.0f,.61f,.49f)*rays*outward*up*fade*1.f;
}
inline float3 np1160SkyToneBloomPass(float2 uv,constant StartupSkyU1160& u,texture2d<float> uScene,texture2d<float> uAdaptedExposure){
 float2 px=1.0f/u.viewport.xy;
 float3 sum=float3(0.0f); float w=0.0f;
 for(int x=-2;x<=2;x++) for(int y=-2;y<=2;y++){
   float2 o=float2(float(x),float(y))*px*2.0f;
   float ww=1.0f/(1.0f+dot(float2(x,y),float2(x,y)));
   float3 s=np1160SkyToneSampleScene(uv+o,u,uScene,uAdaptedExposure); float l=max(np1160SkyToneLum(s,u,uScene,uAdaptedExposure)-0.38f,0.0f);
   sum+=s*l*ww; w+=ww;
 }
 return sum/max(w,0.0001f);
}
inline float3 np1160SkyToneLensFlare(float2 uv, float2 sun, float visible,constant StartupSkyU1160& u,texture2d<float> uScene,texture2d<float> uAdaptedExposure){
 if(visible<0.5f)return float3(0.0f);
 float2 dir=(float2(.5f)-sun);
 float2 p=(uv-sun);
 float dist=length(p);
 float streak=max(0.0f,1.0f-abs(dot(normalize(dir+1e-6f),p))*7.5f-dist*1.5f);
 float ghost1=exp(-pow(length(uv-(sun+dir*.33f)),2.f)*55.0f);
 float ghost2=exp(-pow(length(uv-(sun+dir*.62f)),2.f)*80.0f);
 float ghost3=exp(-pow(length(uv-(sun-dir*.18f)),2.f)*120.0f);
 float ring=exp(-pow(abs(length(uv-(sun+dir*.48f))-.055f),2.f)*2200.0f);
 float3 c=float3(1.0f,.55f,.28f)*ghost1 + float3(.45f,.78f,1.0f)*ghost2 + float3(1.0f,.83f,.55f)*ghost3 + float3(1.0f,.44f,.22f)*ring;
 c += float3(1.0f,.7f,.35f)*streak*.12f;
 return c*0.55f;
}
fragment float4 np1160SkyTone( StartupSkyV1160 stage [[stage_in]],constant StartupSkyU1160& u [[buffer(0)]],texture2d<float> uScene [[texture(0)]],texture2d<float> uAdaptedExposure [[texture(1)]]){
 float2 uv=stage.uv; 
 float adaptive=uAdaptedExposure.read(uint2(0)).r*u.exposure.z;
 float3 base=np1160SkyToneSampleScene(stage.uv,u,uScene,uAdaptedExposure)*1.f*adaptive;
 float mb=u.exposure.w;
 if(mb>0.f){
  float2 center=u.motion.xy;
  float2 dir=stage.uv-center; float d=max(length(dir),1e-4f); dir/=d;
  float3 motion=base*.24f;
  for(int i=1;i<=4;i++){
    float t=float(i)/4.0f;
    float2 off=dir*(.006f+.022f*mb)*t;
    motion+=np1160SkyToneSampleScene(stage.uv-off,u,uScene,uAdaptedExposure)*(0.20f-0.03f*float(i));
  }
  base=mix(base,motion,clamp(mb,0.f,0.85f));
 }
 float3 bloom=np1160SkyToneBloomPass(stage.uv,u,uScene,uAdaptedExposure);
 float3 c=1.f-exp(-max(base+bloom*(1.45f+.75f*1.f),float3(0.f))*.92f);
 c=pow(c,float3(.92f));
 float vign=pow(clamp(16.f*stage.uv.x*stage.uv.y*(1.f-stage.uv.x)*(1.f-stage.uv.y),0.f,1.f),.09f);c*=mix(.88f,1.f,vign);
 if(int(u.viewport.w)!=0){
   float aspect=u.viewport.x/u.viewport.y;float t=u.lens.z;float2 p=(uv-u.motion.zw)*float2(aspect,1.0f);float dist=length(p);
   float radius = .097f * u.viewport.z * (1.0f + .0075f*sin(t*.91f) + .0040f*sin(t*1.33f));
    
   c+=np1160SkyToneSolarRays(p,dist,radius,t,u,uScene,uAdaptedExposure);
   float glowPulse = 1.f + .075f*sin(t*.64f) + .038f*sin(t*.93f);
    float outer = exp(-pow(dist/(radius*2.85f),2.0f)) * .18f * 1.0f;
    float ambient = exp(-pow(dist/(radius*2.1f),2.0f)) * .22f * 1.0f;
    float amber = exp(-pow(max(dist-radius*.65f,0.0f)/(radius*.60f),1.55f)) * .58f;
    float gold = exp(-pow(max(dist-radius*.77f,0.0f)/(radius*.30f),1.55f)) * .60f;
    float3 sbloom = (float3(1.0f,.38f,.25f)*outer + float3(1.0f,.44f,.30f)*ambient
                +float3(1.0f,.46f,.24f)*amber + float3(1.0f,.67f,.33f)*gold)
                * 1.f * glowPulse;

    
   c+=sbloom;
   float edge = max(.0014f, 1.7f / u.viewport.y);
    float disc = 1.0f - smoothstep(radius-edge, radius+edge, dist);
    float3 white = float3(1.0f,.994f,.969f);

    
   c=mix(c,white,disc);
   if(.5f>0.0f)c += np1160SkyToneLensFlare(uv,u.motion.zw,1.0f,u,uScene,uAdaptedExposure)*.5f;
 }
 c=clamp(c,0.0f,1.0f);
 c=pow(c,float3(.97f));
 
 c*=1.f-.08f*clamp((length((stage.uv-float2(.5f,.6f))/float2(.70710678f,.84852814f))-.30f)/.70f,0.f,1.f);
 return float4(c,1.0f);
}
vertex StartupStarV1160 np1160SkyStarVertex(uint id [[vertex_id]],device const float* buffer [[buffer(0)]],constant StartupSkyU1160& u [[buffer(1)]]){StartupStarV1160 out;device const float* a=buffer+id*10;float3 aPos=float3(a[0],a[1],a[2]);float4 aMeta=float4(a[3],a[4],a[5],a[6]);float3 aColor=float3(a[7],a[8],a[9]);
 float span=64.f*1.f;
 float3 p=skyMod1160(aPos*1.f-u.eye.xyz+span*.5f,span)-span*.5f;
 float4 clip=u.vp*float4(p,1.f);
 out.position=clip;
 float d=max(0.5f,length(p));
 float gain=clamp(42.f/d,.24f,3.1f);
 // Four intrinsic size classes; size variation is adjustable without new buffers.
 float sz=aMeta.x*gain*1.f;
 float classScale=1.0f+(aMeta.w-.43f)*.62f*1.2f;
 out.pointSize=clamp(sz*max(.45f,classScale),1.0f,28.0f);
 out.color=mix(float3(dot(aColor,float3(.2126f,.7152f,.0722f))),aColor,1.5f);
 out.lum=aMeta.y*(1.f+aMeta.z*(1.f-1.f))*1.f*1.35f*smoothstep(.035f,.22f,clip.w)*(1.f-smoothstep(span*.40f,span*.49f,max(max(abs(p.x),abs(p.y)),abs(p.z))));
 out.halo=aMeta.w;out.depth=d;
out.position.z=(out.position.z+out.position.w)*.5f;return out;}
#endif
