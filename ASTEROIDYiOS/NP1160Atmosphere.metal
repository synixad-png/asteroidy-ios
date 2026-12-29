#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct AtmoU{float4x4 vp;float4 eyeTime,sun,shape,tint,key,bounds;};
struct AtmoV{float4 position [[position]];float3 shellPoint;};
constexpr sampler atmoSampler(address::clamp_to_edge,filter::linear);
vertex AtmoV np1160AtmoVertex(uint i [[vertex_id]],const device float* verts [[buffer(0)]],constant AtmoU& u [[buffer(1)]]){
 const device float* p=verts+i*3;float3 point=float3(p[0],p[1],p[2]);return {u.vp*float4(point,1),point};
}
constant float PI=3.141592653589793f;
constant float INV4PI=0.0795774715459477f;
// Spectrally approximated Rayleigh gas and dust/aerosol extinction per local planet radius.
// The scattered source and BOTH transmittances use the SAME coefficients.
constant float3 betaM=float3(4.0f,3.55f,3.10f);
inline float terrain(float3 p,texture2d<float> terrainHeight){
 float3 n=normalize(p);
 float2 uv=float2(.5f+atan2(n.z,n.x)/(2.0f*PI),.5f+asin(clamp(n.y,-1.0f,1.0f))/PI);
 float4 heightTex=terrainHeight.sample(atmoSampler,uv);
 return .40f+.65f*(heightTex.r*(65280.0f/65535.0f)+heightTex.g*(255.0f/65535.0f));
}
// Two scale heights: a relatively smooth gas atmosphere and low-lying dust.
// Density is computed in free space, never on or below a mountain surface.
inline float2 densities(float3 p,float alt,constant AtmoU& u){
 if(alt<=0.0f||alt>=u.shape.x)return float2(0.0f);
 float edge=1.0f-smoothstep(u.shape.x*.70f,u.shape.x,alt);
 float scale=max(.003f,u.shape.y);
 float ray=exp(-alt/scale)*edge;
 // Smooth 3-D aerosol variability is a DENSITY field, not an emissive crest mask.
 float w=sin(p.x*23.0f+p.z*5.0f+u.eyeTime.w*.004f)*sin(p.y*19.0f-p.z*13.0f);
 float dust=(.76f+.24f*w)*exp(-alt/(scale*.57f))*edge;
 return float2(ray,max(0.0f,dust));
}
inline float3 betaRayleigh(constant AtmoU& u){return u.tint.rgb*3.0f;}
float3 extinction(float2 rho,float3 br){return br*rho.x+betaM*rho.y;}
float phaseRayleigh(float mu){return 3.0f/(16.0f*PI)*(1.0f+mu*mu);}
float phaseMie(float mu){
 const float g=.68f;
 return (1.0f-g*g)*INV4PI/pow(max(.0001f,1.0f+g*g-2.0f*g*mu),1.5f);
}
// Beer-Lambert optical depth to the OUTER atmosphere boundary, including
// actual 16-bit GLB/procedural relief along the path of the primary light.
// Peaks only CAST SHADOWS; they never multiply the scattering radiance.
inline float4 solarTransmittance(float3 p,float3 sun,float3 br,constant AtmoU& u,texture2d<float> terrainHeight){
 const float shell=1.18f;
 float b=dot(p,sun);
 float discriminant=b*b+shell*shell-dot(p,p);
 if(discriminant<=0.0f)return float4(0.0f);
 float span=-b+sqrt(discriminant);
 if(span<=0.0f)return float4(0.0f);
 float3 tau=float3(0.0f);
 float clearance=10.0f;
 for(int j=0;j<8;j++){
  // Quadratic sample placement resolves narrow mountain occlusion near p.
  float a=float(j)/8.0f,c=float(j+1)/8.0f;
  float nearT=span*a*a,farT=span*c*c;
  float3 q=p+sun*((nearT+farT)*.5f);
  // Empty air beyond the maximum decoded terrain plus reach: original rho=0 and visibility saturates.
  // Preserve all original sample positions, penumbra, and occupied relief samples.
  float q2=dot(q,q);
  if(u.bounds.y>0.5f&&q2>u.bounds.x)continue;
  // This is the original sample, not a preflight: even the lowest decoded
  // height is above q by more than the existing occlusion threshold.
  if(u.bounds.w>0.5f&&q2<u.bounds.z)return float4(0.0f);
  float h=length(q)-terrain(q,terrainHeight);
  clearance=min(clearance,h);
  if(h<-.001f)return float4(0.0f);
  if(u.bounds.w>0.5f&&h>=u.shape.x)continue;
  tau+=extinction(densities(q,h,u),br)*(farT-nearT);
 }
 // A small continuous penumbra suppresses height-map aliasing, not a glowing rim.
 float visibility=smoothstep(-.0015f,.0020f,clearance);
 return float4(exp(-tau)*visibility,visibility);
}
fragment float4 np1160AtmoFragment(AtmoV in [[stage_in]],constant AtmoU& u [[buffer(1)]],texture2d<float> terrainHeight [[texture(0)]]){
 float3 shellPoint=in.shellPoint;
 // Sphere is only a conservative raster bound, NOT a radiating surface.
 if(dot(normalize(shellPoint),u.eyeTime.xyz-shellPoint)<.0001f)discard_fragment();
 float3 rd=normalize(shellPoint-u.eyeTime.xyz);
 float b=dot(u.eyeTime.xyz,rd);
 float distance2=dot(u.eyeTime.xyz,u.eyeTime.xyz)-b*b;
 // A guaranteed opaque inner core cannot contribute to the visible limb.
 // Reject it before the expensive ray march; the irregular terrain still
 // controls ALL light and camera occlusion near the genuine silhouette.
 if(distance2<u.shape.w)discard_fragment();
 // A ray wholly outside the density support cannot scatter. Guard against
 // cancellation in distance2 relative to the per-sample squared lengths.
 if(u.bounds.w>0.5f&&dot(u.eyeTime.xyz,u.eyeTime.xyz)<64.0f&&distance2>u.bounds.x+.010f)discard_fragment();
 float radius=1.18f;
 float discriminant=radius*radius-distance2;
 if(discriminant<=0.0f)discard_fragment();
 float d=sqrt(discriminant),start=max(0.0f,-b-d),end=-b+d;
 if(end<=start)discard_fragment();
 float3 sun=normalize(u.sun.xyz),betaR=betaRayleigh(u);
 float cosTheta=clamp(dot(rd,sun),-1.0f,1.0f);
 float pr=phaseRayleigh(cosTheta),pm=phaseMie(cosTheta);
 float3 viewTau=float3(0.0f),radiance=float3(0.0f);
 bool solidSurfaceCrossing=false;
 float ds=(end-start)/12.0f;
 // Real view-path ray march. Extinction is accumulated for every air sample,
 // including those shadowed by terrain; no ridge, grazing or radial-brightening masks.
 for(int i=0;i<12;i++){
  float3 p=u.eyeTime.xyz+rd*(start+(float(i)+.5f)*ds);
  float p2=dot(p,p);
  if(u.bounds.y>0.5f&&p2>u.bounds.x)continue;
  if(u.bounds.w>0.5f&&p2<u.bounds.z){solidSurfaceCrossing=true;break;}
  float localRadius=length(p),surfaceRadius=terrain(p,terrainHeight);
  if(localRadius<surfaceRadius-.0008f){solidSurfaceCrossing=true;break;}
  float2 rho=densities(p,localRadius-surfaceRadius,u);
  if(u.bounds.w>0.5f&&rho.x==0.0f&&rho.y==0.0f)continue;
  float3 sigma=extinction(rho,betaR);
  // Preserve the exact old optical depth; only calculate the expensive RGB
  // exponential when this sample can contribute scattering. Absorption remains
  // unconditional, including samples shadowed by terrain.
  float3 previousTau=viewTau;
  float3 transView;
  
  viewTau+=sigma*ds;
  if(rho.x+rho.y<.00004f)continue;
  float4 sunVisibility=solarTransmittance(p,sun,betaR,u,terrainHeight);
  if(sunVisibility.a<=0.0f)continue;
  transView=exp(-previousTau-sigma*(ds*.5f));
  float3 scatter=(betaR*rho.x*pr+betaM*rho.y*pm);
  radiance+=transView*sunVisibility.rgb*scatter*ds;
 }
 // The observable effect is the unobstructed illuminated LIMB, never a painted
 // veil on the opaque planet. Terrain hit along the view ray is a true occlusion.
 if(solidSurfaceCrossing)discard_fragment();
 // Physical volume radiance only: no opaque shell, 2-D aura, crest emission or flat ring.
 radiance*=u.key.xyz*u.shape.z*.48f;
 if(max(radiance.r,max(radiance.g,radiance.b))<.0015f)discard_fragment();
 return float4(clamp(radiance,0.0f,.42f),0.0f);
}
#endif
