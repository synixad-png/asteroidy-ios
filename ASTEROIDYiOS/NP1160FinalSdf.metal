#if NP1160_NATIVE_CORE
#include <metal_stdlib>
#include "NP1160TrophyBossLight.metalh"
using namespace metal;
struct FinalUniform{float4x4 vp,inverseVP,inverseView,view;};
struct FinalRaster{float4 position [[position]];float2 ndc;};
struct FinalResult{float4 color [[color(0)]];float depth [[depth(any)]];};
vertex FinalRaster np1160FinalSdfVertex(uint id [[vertex_id]]){
    const float2 p[3]={float2(-1,-1),float2(3,-1),float2(-1,3)};
    FinalRaster o;o.position=float4(p[id],0,1);o.ndc=p[id];return o;
}
float3 finalCenter1160(const device float* data,int i){const device float* p=data+16+i*4;return float3(p[0],p[1],p[2]);}
float3x3 finalRotation1160(const device float* data,int i){const device float* p=data+64+i*9;return float3x3(float3(p[0],p[1],p[2]),float3(p[3],p[4],p[5]),float3(p[6],p[7],p[8]));}
constant float R=1.49f;
float easing(float a,float b,float x){float t=clamp((x-a)/(b-a),0.f,1.f);return t*t*(3.f-2.f*t);}
float smoothUnion(float a,float b,float k){float kk=max(k,.0001f);float h=max(kk-abs(a-b),0.f)/kk;return min(a,b)-h*h*kk*.25f;}
float planetSdf(const device float* data,float3 p){
 float d=length(p)-R;
 // The time/morph coefficient is invariant across all ray steps and pixels.
 // Keep precisely the same radial eruption function and full resolution.
 if(data[11]>0.f){
  float3 direction=normalize(p+float3(.00001f));
  d-=pow(max(dot(direction,float3(data[12],data[13],data[14])),0.f),18.f)*data[11];
 }
 return d;
}
float3 cubeLocal(const device float* data,float3 v,int j){
 return transpose(finalRotation1160(data,j))*v;
}
float orbMorphPart693(const device float* data,int j){
 int parent=j<4?j:j-4;
 return easing(.18f,.82f,data[56+(parent)]);
}
float childSdf(const device float* data,float3 pos,int j){
 int parent=j<4?j:j-4;
 float r=data[3]*mix(1.0f,data[4],data[56+(parent)]);
 float3 delta=pos-finalCenter1160(data,j);
 float child=length(delta)-r;
 float cubeMorph=data[8]*(1.f-orbMorphPart693(data,j));
 if(cubeMorph>.0001f){
  float3 local=cubeLocal(data,delta,parent);
  float corner=r*(.015f+.10f*.48f);
  float halfSide=r*.805f-corner;
  float3 q=abs(local)-float3(halfSide);
  float cube=length(max(q,float3(0.f)))+min(max(q.x,max(q.y,q.z)),0.f)-corner;
  child=mix(child,cube,cubeMorph);
 }
 return child;
}
float offspringSdf(const device float* data,float3 p,float reachSq){
 float d=1000.f;bool started=false;
 for(int j=0;j<8;j++){
  bool on=j<4?data[48+(j)]>.5f:data[52+(j-4)]>.5f;
  if(!on)continue;
  // Conservative rejection BEFORE rotation/rounded-cube evaluation.
  // The margin encloses both shape radii and all accumulated unions.
  float3 diff=p-finalCenter1160(data,j);
  if(dot(diff,diff)>reachSq)continue;
  float child=childSdf(data,p,j);
  if(!started){d=child;started=true;}
  else d=smoothUnion(d,child,j<4?data[5]:data[60+(j-4)]);
 }
 return d;
}
// One distance-culling pass instead of the original scan for any affected
// cube followed by an unconditional full eight-core union.
float volumeSdf(const device float* data,float3 p){
 float planet=planetSdf(data,p);
 float reach=max(planet,0.f)+data[3]*1.42f+data[10];
 float kids=offspringSdf(data,p,reach*reach);
 float d=kids<999.f?smoothUnion(planet,kids,data[6]):planet;
 if(d<.048f&&d>-.06f)
  d+=.0040f*.85f*(sin(p.x*16.f+data[0]*2.f)*sin(p.y*18.f-data[0]*1.1f)+.48f*sin(p.z*16.f+data[0]*.75f));
 return d;
}
// Strictly enclosing analytic spheres accelerate entry into the implicit
// surface.  Inflated by the same conservative smoothing margin used by the
// per-fragment SDF cull: they cannot clip the joined planet/cube geometry.
float finalRaySphereNear(float3 ro,float3 rd,float3 center,float r){
 float3 o=ro-center;
 float b=dot(o,rd),c=dot(o,o)-r*r;
 float disc=b*b-c;
 if(disc<0.f)return 1.e20f;
 float h=sqrt(disc);
 if(-b+h<=0.f)return 1.e20f;
 return max(0.f,-b-h);
}
// Once the planetary extrusion is fully detached, all eight bodies are
// disjoint.  Keep the exact shared SDF ray marcher during either morph;
// in the combat phase test each independent implicit body only inside its
// own conservative bounding sphere.  This prevents a full eight-body union
// on every pixel/step of the huge background planet.
// The same planetary SDF plus exactly the same small ripple, but without
// visiting daughter nuclei when a ray cannot intersect their influence.
float planetOnlyMorph691(const device float* data,float3 p){
 float d=planetSdf(data,p);
 if(d<.048f&&d>-.06f)
  d+=.0040f*.85f*(sin(p.x*16.f+data[0]*2.f)*sin(p.y*18.f-data[0]*1.1f)+.48f*sin(p.z*16.f+data[0]*.75f));
 return d;
}
float3 planetNormalMorph691(const device float* data,float3 p){
 const float h=.0035f;
 return normalize(float3(
  planetOnlyMorph691(data,p+float3(h,0.f,0.f))-planetOnlyMorph691(data,p-float3(h,0.f,0.f)),
  planetOnlyMorph691(data,p+float3(0.f,h,0.f))-planetOnlyMorph691(data,p-float3(0.f,h,0.f)),
  planetOnlyMorph691(data,p+float3(0.f,0.f,h))-planetOnlyMorph691(data,p-float3(0.f,0.f,h))));
}
float finalPlanetBattleSdf(const device float* data,float3 p){
 float d=length(p)-R;
 if(d<.048f&&d>-.06f)
  d+=.0040f*.85f*(sin(p.x*16.f+data[0]*2.f)*sin(p.y*18.f-data[0]*1.1f)+.48f*sin(p.z*16.f+data[0]*.75f));
 return d;
}
float3 surfaceNormal(const device float* data,float3 p){
 // Post-morph planet fragments are no longer joined to the nuclei.
 // The small ripples have a closed-form derivative: identical SDF field,
 // six fewer expensive field evaluations per visible planet fragment.
 if(data[8]>.985f&&abs(length(p)-R)<.055f){
  float r=data[3]*1.42f+data[10]+.06f;
  bool nearCore=false;
  for(int j=0;j<8;j++){
   bool live=j<4?data[48+(j)]>.5f:data[52+(j-4)]>.5f;
   if(!live)continue;
   float3 diff=p-finalCenter1160(data,j);
   if(dot(diff,diff)<r*r){nearCore=true;break;}
  }
  if(!nearCore){
   float x=p.x*16.f+data[0]*2.f,y=p.y*18.f-data[0]*1.1f,z=p.z*16.f+data[0]*.75f;
   float3 wave=.0034f*float3(16.f*cos(x)*sin(y),18.f*sin(x)*cos(y),.48f*16.f*cos(z));
   return normalize(normalize(p)+wave);
  }
 }
 const float h=.0035f;
 return normalize(float3(volumeSdf(data,p+float3(h,0,0))-volumeSdf(data,p-float3(h,0,0)),
 volumeSdf(data,p+float3(0,h,0))-volumeSdf(data,p-float3(0,h,0)),
 volumeSdf(data,p+float3(0,0,h))-volumeSdf(data,p-float3(0,0,h))));
}
constant float3 icoV[12]={
 float3(-.525731112f,.850650808f,0.f),float3(.525731112f,.850650808f,0.f),
 float3(-.525731112f,-.850650808f,0.f),float3(.525731112f,-.850650808f,0.f),
 float3(0.f,-.525731112f,.850650808f),float3(0.f,.525731112f,.850650808f),
 float3(0.f,-.525731112f,-.850650808f),float3(0.f,.525731112f,-.850650808f),
 float3(.850650808f,0.f,-.525731112f),float3(.850650808f,0.f,.525731112f),
 float3(-.850650808f,0.f,-.525731112f),float3(-.850650808f,0.f,.525731112f)};
constant int3 icoF[20]={
 int3(0,11,5),int3(0,5,1),int3(0,1,7),int3(0,7,10),int3(0,10,11),
 int3(1,5,9),int3(5,11,4),int3(11,10,2),int3(10,7,6),int3(7,1,8),
 int3(3,9,4),int3(3,4,2),int3(3,2,6),int3(3,6,8),int3(3,8,9),
 int3(4,9,5),int3(2,4,11),int3(6,2,10),int3(8,6,7),int3(9,8,1)};
constant float3 icoN[20]={
 float3(-0.577350269f,0.577350269f,0.577350269f),
 float3(-0.000000000f,0.934172359f,0.356822090f),
 float3(0.000000000f,0.934172359f,-0.356822090f),
 float3(-0.577350269f,0.577350269f,-0.577350269f),
 float3(-0.934172359f,0.356822090f,0.000000000f),
 float3(0.577350269f,0.577350269f,0.577350269f),
 float3(-0.356822090f,0.000000000f,0.934172359f),
 float3(-0.934172359f,-0.356822090f,-0.000000000f),
 float3(-0.356822090f,0.000000000f,-0.934172359f),
 float3(0.577350269f,0.577350269f,-0.577350269f),
 float3(0.577350269f,-0.577350269f,0.577350269f),
 float3(0.000000000f,-0.934172359f,0.356822090f),
 float3(-0.000000000f,-0.934172359f,-0.356822090f),
 float3(0.577350269f,-0.577350269f,-0.577350269f),
 float3(0.934172359f,-0.356822090f,0.000000000f),
 float3(0.356822090f,-0.000000000f,0.934172359f),
 float3(-0.577350269f,-0.577350269f,0.577350269f),
 float3(-0.577350269f,-0.577350269f,-0.577350269f),
 float3(0.356822090f,0.000000000f,-0.934172359f),
 float3(0.934172359f,0.356822090f,0.000000000f)};
// A regular icosahedron has the same plane offset for each face.
// The face with maximum normal dot is exactly the face intersected by the
// radial ray.  Scan only 20 cheap dot products, calculate barycentrics ONCE.
// Geometric lattice coordinates and line antialiasing are unchanged.
float triangularGrid(float3 dir){
 // Exact regular-icosahedron face selection. Every outward face normal
 // belongs to one of four symmetry families: the eight (1,1,1) corners
 // and twelve cyclic (0.934f,0.356f,0) normals. Four scores select the same
 // face as scanning twenty dot products, with no loop or GPU array reads.
 float3 aDir=abs(dir);
 float sc=.577350269f*(aDir.x+aDir.y+aDir.z);
 float sx=.934172359f*aDir.x+.356822090f*aDir.y;
 float sy=.934172359f*aDir.y+.356822090f*aDir.z;
 float sz=.934172359f*aDir.z+.356822090f*aDir.x;
 bool px=dir.x>=0.f,py=dir.y>=0.f,pz=dir.z>=0.f;
 int face;
 if(sc>=sx&&sc>=sy&&sc>=sz){
  if(py)face=px?(pz?5:9):(pz?0:3);
  else face=px?(pz?10:13):(pz?16:17);
 }else if(sx>=sy&&sx>=sz){
  face=px?(py?19:14):(py?4:7);
 }else if(sy>=sz){
  face=py?(pz?1:2):(pz?11:12);
 }else{
  face=pz?(px?15:6):(px?18:8);
 }
 int3 ix=icoF[face];
 float3 a=icoV[ix.x],v1=icoV[ix.y]-a,v2=icoV[ix.z]-a;
 float3 nn=icoN[face];
 float t=dot(nn,a)/max(dot(nn,dir),.0001f);
 float3 p=dir*t-a;
 float d00=dot(v1,v1),d01=dot(v1,v2),d11=dot(v2,v2);
 float d20=dot(p,v1),d21=dot(p,v2);
 float inv=1.f/(d00*d11-d01*d01);
 float vv=(d11*d20-d01*d21)*inv,ww=(d00*d21-d01*d20)*inv;
 float3 bb=float3(1.f-vv-ww,vv,ww);
 float3 q=bb*8.f;
 float3 ff=abs(fract(q+.5f)-.5f);
 float dd=min(ff.x,min(ff.y,ff.z));
 float aa=max(.012f,min(.095f,.32f*length(float3(fwidth(q.x),fwidth(q.y),fwidth(q.z)))));
 return 1.f-smoothstep(.004f,aa,dd);
}
float squareFaceGrid(const device float* data,float3 local,int parent){
 float r=data[3]*mix(1.f,data[4],data[56+(parent)]);
 float3 a=abs(local);float2 co=a.x>a.y&&a.x>a.z?local.yz:(a.y>a.z?local.xz:local.xy);
 float linesPerFace=3.5f;
 float2 coords=co/max(r*.805f,.001f)*linesPerFace;
 float2 dist=abs(fract(coords*.5f)-.5f);
 float fw=max(fwidth(coords.x),fwidth(coords.y))*.46f;
 return 1.f-smoothstep(.013f,max(.023f,fw),min(dist.x,dist.y));
}
fragment FinalResult np1160FinalSdfFragment(FinalRaster in [[stage_in]],constant FinalUniform &u [[buffer(0)]],const device float* data [[buffer(1)]],constant TrophyBossLights1160 &lights [[buffer(6)]]){
 // Fullscreen camera ray transformed to object space by the existing fixed
 // projection/modelview matrices; no camera teleport or screen UV workaround.
 float4 farPoint=u.inverseVP*float4(in.ndc,1.f,1.f);
 float3 camera=u.inverseView[3].xyz;
 float3 ro=camera/data[2];
 float3 rd=normalize(farPoint.xyz/farPoint.w-camera);
 float3 boundCenter=float3(data[12],data[13],data[14])*(R*.46f);
 float3 oc=ro-boundCenter;
 float qb=dot(oc,rd),qc=dot(oc,oc)-data[7]*data[7];
 float disc=qb*qb-qc;
 if(disc<=0.f)discard_fragment();
 float dd=sqrt(disc),t=max(0.f,-qb-dd),t1=-qb+dd;
 // Instead of ray-marching through the giant global bounding volume,
 // start just before the first possible planet or active-nucleus surface.
 // Once all nuclei are detached (the fight phase), the planet is an
 // almost exact sphere: its remaining small wave is <.006f world units.
 // Do not waste ray steps traversing the unused smoothing envelope.
 float planetBound=data[8]>.985f?R+.025f:R+.10f+data[10];
 float first=finalRaySphereNear(ro,rd,float3(0.f),planetBound);
 float cubeBound=data[3]*1.42f+data[10];
 bool morphRayNearCore691=false;
 for(int j=0;j<8;j++){
  bool live=j<4?data[48+(j)]>.5f:data[52+(j-4)]>.5f;
  if(!live)continue;
  float near=finalRaySphereNear(ro,rd,finalCenter1160(data,j),cubeBound);
  first=min(first,near);
  // Conservative ray-wide influence sphere.  Only rays wholly outside
  // every sphere use the planet-only path; no change to connected SDF morph.
  if(near<1.e10f || finalRaySphereNear(ro,rd,finalCenter1160(data,j),cubeBound+.45f)<1.e10f)
   morphRayNearCore691=true;
 }
 if(first>1.e10f)discard_fragment();
 t=max(t,max(0.f,first-.018f));
 float3 hit=float3(0.f);bool found=false;
 int hitPart=-1;
 float3 n=float3(0.f);
 // During the v687 one-to-two split the two implicit bodies are still
 // connected by a changing smooth-union. Never bypass that SDF morph.
 bool splitting=(data[56]>.0001f&&data[56]<.9999f)||
  (data[57]>.0001f&&data[57]<.9999f)||
  (data[58]>.0001f&&data[58]<.9999f)||
  (data[59]>.0001f&&data[59]<.9999f);
 bool fastPhase=data[8]>.99999f&&!splitting;
 if(fastPhase){
  // Only one local SDF per candidate body, no eight-way SDF per ray step.
  float best=1.e20f;
  for(int j=0;j<8;j++){
   bool live=j<4?data[48+(j)]>.5f:data[52+(j-4)]>.5f;
   if(!live)continue;
   int parent=j<4?j:j-4;
   float r=data[3]*mix(1.f,data[4],data[56+(parent)]);
   float bound=r*1.42f+.012f;
   float localNear=finalRaySphereNear(ro,rd,finalCenter1160(data,j),bound);
   if(localNear>best||localNear>1.e10f)continue;
   float tj=localNear;
   for(int k=0;k<28;k++){
    if(tj>best||tj>localNear+2.0f*bound+.01f)break;
    float sd=childSdf(data,ro+rd*tj,j);
    if(sd<.0022f){best=tj;hitPart=j;found=true;hit=ro+rd*tj;break;}
    tj+=max(sd*.77f,.0015f);
   }
  }
  // Planet remains the original slightly rippling sphere. Its local
  // distance field needs no eight-body union, even for normal estimation.
  float planetNear=finalRaySphereNear(ro,rd,float3(0.f),R+.013f);
  if(planetNear<best&&planetNear<1.e10f){
   float tp=planetNear;
   for(int k=0;k<22;k++){
    if(tp>best||tp>planetNear+.055f)break;
    float sd=finalPlanetBattleSdf(data,ro+rd*tp);
    if(sd<.0022f){best=tp;hitPart=-1;found=true;hit=ro+rd*tp;break;}
    tp+=max(sd*.72f,.001f);
   }
  }
  if(!found)discard_fragment();
  if(hitPart<0){
   float x=hit.x*16.f+data[0]*2.f,y=hit.y*18.f-data[0]*1.1f,z=hit.z*16.f+data[0]*.75f;
   float3 wave=.0034f*float3(16.f*cos(x)*sin(y),18.f*sin(x)*cos(y),.48f*16.f*cos(z));
   n=normalize(normalize(hit)+wave);
  }else{
   const float h=.0035f;
   n=normalize(float3(
    childSdf(data,hit+float3(h,0,0),hitPart)-childSdf(data,hit-float3(h,0,0),hitPart),
    childSdf(data,hit+float3(0,h,0),hitPart)-childSdf(data,hit-float3(0,h,0),hitPart),
    childSdf(data,hit+float3(0,0,h),hitPart)-childSdf(data,hit-float3(0,0,h),hitPart)));
  }
 }else{
  // Morph phase: preserve the exact original planet/offspring smooth union.
  for(int i=0;i<64;i++){
   if(t>t1)break;
   float3 p=ro+rd*t;
   float sdf=morphRayNearCore691?volumeSdf(data,p):planetOnlyMorph691(data,p);
   if(sdf<.0022f){found=true;hit=p;break;}
   t+=max(sdf*.67f,.0030f);
  }
  if(!found)discard_fragment();
  n=morphRayNearCore691?surfaceNormal(data,hit):planetNormalMorph691(data,hit);
 }
 float4 clip=u.vp*float4(hit*data[2],1.f);
 float outputDepth=clamp(clip.z/clip.w,0.f,1.f);
 float3 eye=normalize(ro-hit);
 float fres=pow(1.f-max(dot(n,eye),0.f),2.45f);
 float3 A=float3(.21f,.95f,.94f),B=float3(.32f,.50f,1.f);
 float3 planetDirection=normalize(hit);
 float parentWeight=1.f;
 float3 localDirection=planetDirection;
 int nearest=0;
 // Pure planet hits need neither the weighted eight-core direction nor
 // the cube material coordinates.  The final pixel math is unchanged.
 if(morphRayNearCore691 && !(fastPhase&&hitPart<0)){
  float3 weighted=float3(0.f);float sumw=0.f;float nearestD=1.e16f;
  for(int j=0;j<8;j++){
   if(j<4?data[48+(j)]<.5f:data[52+(j-4)]<.5f)continue;
   float3 delta=hit-finalCenter1160(data,j);
   float d2=dot(delta,delta);
   float w=1.f/(.02f+d2);
   weighted+=normalize(delta)*w;sumw+=w;
   if(d2<nearestD){nearest=j;nearestD=d2;}
  }
  float childReach=data[3]*1.42f+data[10]+.15f+max(0.f,planetSdf(data,hit));
  parentWeight=fastPhase?0.f:smoothstep(-.09f,.12f,offspringSdf(data,hit,childReach*childReach)-planetSdf(data,hit));
  float3 childDirection=normalize(weighted/max(sumw,.00001f));
  localDirection=normalize(mix(childDirection,planetDirection,parentWeight));
 }
 // A fully morphed cube has no triangular face contribution.  Avoid the
 // twenty-face icosahedron search on its pixels (no visual crossfade change).
 float orbFactor=orbMorphPart693(data,nearest);
 // A rotating spherical lattice makes the orb spin visible to the player.
 if(orbFactor>.001f&&parentWeight<.999f){
  int orbParent=nearest<4?nearest:nearest-4;
  float3 rotated=normalize(cubeLocal(data,hit-finalCenter1160(data,nearest),orbParent));
  localDirection=normalize(mix(localDirection,rotated,orbFactor));
 }
 float cubeFactor=data[8]*(1.f-parentWeight)*(1.f-orbFactor);
 float line=cubeFactor>=.99999f?0.f:triangularGrid(localDirection);
 if(data[8]>.001f && cubeFactor>0.f){
  int parent=nearest<4?nearest:nearest-4;
  float3 local=cubeLocal(data,hit-finalCenter1160(data,nearest),parent);
  float squares=squareFaceGrid(data,local,parent);
  line=cubeFactor>=.99999f?squares:mix(line,squares,cubeFactor);
 }
 float flow=sin(localDirection.x*17.f+localDirection.y*11.f+localDirection.z*8.f-data[0]*1.6f+sin(localDirection.z*13.f));
 float current=pow(max(0.f,flow),12.f);
 float lattice=pow(max(0.f,sin(localDirection.x*27.f+localDirection.y*15.f-data[0]*.9f)*sin(localDirection.y*29.f-localDirection.z*21.f+data[0]*.4f)),7.f);
 float pulse=exp(-pow((dot(localDirection,normalize(float3(.7f,.4f,.4f)))*2.5f-(1.4f-data[9])*4.f),2.f)*3.5f)*clamp(data[9],0.f,1.f);
 float3 ground=mix(float3(.004f,.019f,.043f),A*.15f,.30f+fres*.15f);
 ground+=parentWeight*float3(.001f,.009f,.019f);
 float3 wires=mix(B,A,.46f+.44f*sin(localDirection.y*9.f+data[0]*.37f));
 float power=.42f+1.05f*current+.48f*lattice+.75f*pulse+fres*.80f;
 float3 c=ground+line*wires*power*(.82f+.78f*.74f)+A*fres*(.15f+.78f*.36f);
 float swirl=sin(planetDirection.x*14.f+sin(planetDirection.z*11.f+data[0]*.29f)*2.1f+planetDirection.y*7.f-data[0]*.41f)*cos(planetDirection.y*12.f-planetDirection.z*10.f+data[0]*.23f);
 float veins=pow(max(swirl,0.f),12.f);
 float coreFlow=pow(max(0.f,sin(planetDirection.x*38.f+planetDirection.y*24.f+sin(planetDirection.z*12.f+data[0]*.1f)*2.f)),18.f);
 c+=parentWeight*(B*(veins*.17f+coreFlow*.08f)+A*fres*(.09f+.78f*.11f));
 float glow=pow(max(0.f,sin(localDirection.x*25.f+localDirection.y*22.f+data[0]*.28f)),25.f);
 c+=A*glow*.025f;
 c+=mix(A,B,.5f)*(.07f+.11f*.85f)*fres*(.6f+.4f*sin(data[0]*2.3f));
 if(lights.enabled.x>0.f){float3 e=(u.view*float4(hit*data[2],1.f)).xyz;float3 n=normalize((u.view*float4(normalize(hit),0.f)).xyz);c=c*.8f+trophyBossLight1160(e,n,c,lights);}
 FinalResult result;result.color=float4(c,1.f);result.depth=outputDepth;return result;
}
#endif
