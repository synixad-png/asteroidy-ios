#if NP1160_NATIVE_CORE
// Original GLSL optical shader: Copyright (c) 2026 sayed1145, MIT.
// This Metal port uses the user's supplied project resources and preserves the source LUT.
#include <metal_stdlib>
using namespace metal;
struct BHQuad{float4 position [[position]];float2 uv;};
struct BHU{float4 res,centerTilt;};
constexpr sampler bhNearest(address::clamp_to_edge,filter::nearest);
constexpr sampler bhLinear(address::clamp_to_edge,filter::linear);
inline float bhMod(float x,float y){return x-y*floor(x/y);}
inline float bhSq(float x){return x*x;}
constant float bh779_TAU=6.28318530718f;

float bh779_hash21(float2 p) {
    float3 q=fract(float3(p.xyx)*float3(0.1031f,0.1030f,0.0973f));
    q+=dot(q,q.yzx+33.33f);
    return fract((q.x+q.y)*q.z);
}
float bh779_noiseP(float2 p,float period) {
    float2 i=floor(p),f=fract(p);
    f=f*f*(3.0f-2.0f*f);
    float2 i0=float2(i.x,bhMod(i.y,period));
    float2 i1=float2(i.x,bhMod(i.y+1.0f,period));
    return mix(mix(bh779_hash21(i0),bh779_hash21(i0+float2(1,0)),f.x),
               mix(bh779_hash21(i1),bh779_hash21(i1+float2(1,0)),f.x),f.y);
}
float bh779_fbmP(float2 p,float period,float footprint) {
    float n=0.0f, amp=0.52f;
    for(int i=0;i<5;i++) {
        float aa=1.0f-smoothstep(0.65f,2.1f,footprint);
        n+=amp*mix(0.5f,bh779_noiseP(p,period),aa);
        p*=2.0f;period*=2.0f;footprint*=2.0f;amp*=0.49f;
    }
    return n;
}
float3 bh779_fittedRadiance(float radius,float incidence,bool upper){
if(radius<1.6f || radius>19.0f) return float3(0.0f);
float3 a,b;
if(radius<=1.8500000f){
float f=clamp((radius-1.6000000f)/(0.2500000f),0.0f,1.0f);
a=upper?mix(float3(0.255777f,0.166983f,0.130913f),float3(0.137799f,0.112648f,0.095081f),f):mix(float3(0.000000f,0.000000f,0.000000f),float3(0.233461f,0.154232f,0.134631f),f);
b=mix(float3(0.501431f,0.383656f,0.323421f),float3(0.594023f,0.435577f,0.352526f),f);
}
else if(radius<=2.1000000f){
float f=clamp((radius-1.8500000f)/(0.2500000f),0.0f,1.0f);
a=upper?mix(float3(0.137799f,0.112648f,0.095081f),float3(0.264506f,0.176011f,0.157152f),f):mix(float3(0.233461f,0.154232f,0.134631f),float3(0.392270f,0.241803f,0.181831f),f);
b=mix(float3(0.594023f,0.435577f,0.352526f),float3(0.444722f,0.360840f,0.306858f),f);
}
else if(radius<=2.4000000f){
float f=clamp((radius-2.1000000f)/(0.3000000f),0.0f,1.0f);
a=upper?mix(float3(0.264506f,0.176011f,0.157152f),float3(0.454691f,0.277004f,0.215472f),f):mix(float3(0.392270f,0.241803f,0.181831f),float3(0.553336f,0.335322f,0.237910f),f);
b=mix(float3(0.444722f,0.360840f,0.306858f),float3(0.530725f,0.417036f,0.366201f),f);
}
else if(radius<=2.7000000f){
float f=clamp((radius-2.4000000f)/(0.3000000f),0.0f,1.0f);
a=upper?mix(float3(0.454691f,0.277004f,0.215472f),float3(0.804536f,0.516623f,0.372846f),f):mix(float3(0.553336f,0.335322f,0.237910f),float3(0.720745f,0.450136f,0.316339f),f);
b=mix(float3(0.530725f,0.417036f,0.366201f),float3(0.889255f,0.628932f,0.505206f),f);
}
else if(radius<=3.0000000f){
float f=clamp((radius-2.7000000f)/(0.3000000f),0.0f,1.0f);
a=upper?mix(float3(0.804536f,0.516623f,0.372846f),float3(1.150769f,0.757494f,0.551068f),f):mix(float3(0.720745f,0.450136f,0.316339f),float3(0.930359f,0.597947f,0.426111f),f);
b=mix(float3(0.889255f,0.628932f,0.505206f),float3(1.389388f,0.980254f,0.755381f),f);
}
else if(radius<=3.4000000f){
float f=clamp((radius-3.0000000f)/(0.4000000f),0.0f,1.0f);
a=upper?mix(float3(1.150769f,0.757494f,0.551068f),float3(1.673280f,1.122596f,0.815232f),f):mix(float3(0.930359f,0.597947f,0.426111f),float3(1.302152f,0.882694f,0.646073f),f);
b=mix(float3(1.389388f,0.980254f,0.755381f),float3(1.798031f,1.323533f,1.027938f),f);
}
else if(radius<=3.8000000f){
float f=clamp((radius-3.4000000f)/(0.4000000f),0.0f,1.0f);
a=upper?mix(float3(1.673280f,1.122596f,0.815232f),float3(1.971796f,1.355241f,0.988191f),f):mix(float3(1.302152f,0.882694f,0.646073f),float3(1.496130f,1.043103f,0.770311f),f);
b=mix(float3(1.798031f,1.323533f,1.027938f),float3(2.046291f,1.551282f,1.215553f),f);
}
else if(radius<=4.3000000f){
float f=clamp((radius-3.8000000f)/(0.5000000f),0.0f,1.0f);
a=upper?mix(float3(1.971796f,1.355241f,0.988191f),float3(1.381316f,0.953994f,0.710846f),f):mix(float3(1.496130f,1.043103f,0.770311f),float3(1.466698f,1.060739f,0.801137f),f);
b=mix(float3(2.046291f,1.551282f,1.215553f),float3(2.129368f,1.670683f,1.322172f),f);
}
else if(radius<=4.9000000f){
float f=clamp((radius-4.3000000f)/(0.6000000f),0.0f,1.0f);
a=upper?mix(float3(1.381316f,0.953994f,0.710846f),float3(1.212427f,0.769973f,0.538510f),f):mix(float3(1.466698f,1.060739f,0.801137f),float3(1.110652f,0.758425f,0.554937f),f);
b=mix(float3(2.129368f,1.670683f,1.322172f),float3(1.976563f,1.561564f,1.261436f),f);
}
else if(radius<=5.6000000f){
float f=clamp((radius-4.9000000f)/(0.7000000f),0.0f,1.0f);
a=upper?mix(float3(1.212427f,0.769973f,0.538510f),float3(0.632655f,0.452315f,0.354578f),f):mix(float3(1.110652f,0.758425f,0.554937f),float3(0.974833f,0.643935f,0.452933f),f);
b=mix(float3(1.976563f,1.561564f,1.261436f),float3(1.794290f,1.370349f,1.106133f),f);
}
else if(radius<=6.5000000f){
float f=clamp((radius-5.6000000f)/(0.9000000f),0.0f,1.0f);
a=upper?mix(float3(0.632655f,0.452315f,0.354578f),float3(0.504023f,0.315987f,0.231414f),f):mix(float3(0.974833f,0.643935f,0.452933f),float3(0.489304f,0.319002f,0.232886f),f);
b=mix(float3(1.794290f,1.370349f,1.106133f),float3(1.308990f,0.979743f,0.789233f),f);
}
else if(radius<=7.6000000f){
float f=clamp((radius-6.5000000f)/(1.1000000f),0.0f,1.0f);
a=upper?mix(float3(0.504023f,0.315987f,0.231414f),float3(0.303187f,0.201846f,0.163637f),f):mix(float3(0.489304f,0.319002f,0.232886f),float3(0.459541f,0.279972f,0.193965f),f);
b=mix(float3(1.308990f,0.979743f,0.789233f),float3(0.924975f,0.641772f,0.498919f),f);
}
else if(radius<=9.0000000f){
float f=clamp((radius-7.6000000f)/(1.4000000f),0.0f,1.0f);
a=upper?mix(float3(0.303187f,0.201846f,0.163637f),float3(0.012821f,0.011026f,0.008847f),f):mix(float3(0.459541f,0.279972f,0.193965f),float3(0.207503f,0.128341f,0.098463f),f);
b=mix(float3(0.924975f,0.641772f,0.498919f),float3(0.479225f,0.351105f,0.285022f),f);
}
else if(radius<=10.7000000f){
float f=clamp((radius-9.0000000f)/(1.7000000f),0.0f,1.0f);
a=upper?mix(float3(0.012821f,0.011026f,0.008847f),float3(0.001271f,0.001093f,0.000877f),f):mix(float3(0.207503f,0.128341f,0.098463f),float3(0.019420f,0.016701f,0.013400f),f);
b=mix(float3(0.479225f,0.351105f,0.285022f),float3(0.200028f,0.149638f,0.130981f),f);
}
else if(radius<=12.8000000f){
float f=clamp((radius-10.7000000f)/(2.1000000f),0.0f,1.0f);
a=upper?mix(float3(0.001271f,0.001093f,0.000877f),float3(0.000438f,0.000377f,0.000303f),f):mix(float3(0.019420f,0.016701f,0.013400f),float3(0.006035f,0.005190f,0.004164f),f);
b=mix(float3(0.200028f,0.149638f,0.130981f),float3(0.054028f,0.046464f,0.037279f),f);
}
else if(radius<=15.5000000f){
float f=clamp((radius-12.8000000f)/(2.7000000f),0.0f,1.0f);
a=upper?mix(float3(0.000438f,0.000377f,0.000303f),float3(0.000001f,0.000000f,0.000000f),f):mix(float3(0.006035f,0.005190f,0.004164f),float3(0.002372f,0.002040f,0.001636f),f);
b=mix(float3(0.054028f,0.046464f,0.037279f),float3(0.011962f,0.010287f,0.008254f),f);
}
else if(radius<=19.0000000f){
float f=clamp((radius-15.5000000f)/(3.5000000f),0.0f,1.0f);
a=upper?mix(float3(0.000001f,0.000000f,0.000000f),float3(0.000000f,0.000000f,0.000000f),f):mix(float3(0.002372f,0.002040f,0.001636f),float3(0.000000f,0.000000f,0.000000f),f);
b=mix(float3(0.011962f,0.010287f,0.008254f),float3(0.000000f,0.000000f,0.000000f),f);
}
else {return float3(0.0f);}
float grazing=1.0f-smoothstep(0.12f,0.32f,incidence);
return mix(a,b,grazing);
}

float3 bh779_plasma(float4 data,float2 frag,constant BHU& u) {
    float r=data.x;
    if(r<0.1f) return float3(0.0f);
    float phi=data.y;
    float phase=bh779_TAU*u.centerTilt.w/8.0f;
    float a=phi/bh779_TAU;
    float t=phase/bh779_TAU;
    float inner=1.0f-smoothstep(3.5f,9.0f,r);
    float n0=bh779_noiseP(float2(r*1.7f,a*48.0f-t*12.0f),12.0f);
    float n1=bh779_noiseP(float2(r*1.7f+19.6f,a*48.0f-t*24.0f),12.0f);
    float swirl=mix(n0,n1,inner*0.65f);
    float finewarp=bh779_noiseP(float2(r*5.3f,a*64.0f-t*32.0f+r*0.3f),16.0f);
    float rw=r+(swirl-0.5f)*0.25f+(finewarp-0.5f)*0.055f;
    float footprint=abs(dfdx(r))+abs(dfdy(r));
    float filament=bh779_fbmP(float2(rw*8.0f,a*60.0f-t*15.0f+rw*0.18f),15.0f,footprint*8.0f);
    float filament2=bh779_fbmP(float2(rw*2.0f+72.0f,a*128.0f-t*64.0f),32.0f,footprint*2.0f);
    float density=pow(0.10f+1.64f*filament,2.25f);
    density*=0.65f+0.74f*filament2;
    float2 pp=(frag-u.centerTilt.xy*u.res.xy)/u.res.y;
    bool upper=(-sin(u.centerTilt.z)*pp.x+cos(u.centerTilt.z)*pp.y)>=0.0f;
    float front=pow(max(0.0f,sin(phi)),8.0f)*(1.0f-smoothstep(0.12f,0.32f,data.z));
    float frontBoost=1.0f+1.9f*front*smoothstep(6.0f,9.5f,r);
    float outerFade=1.0f-smoothstep(11.8f,15.0f,r);
    return bh779_fittedRadiance(r,data.z,upper)*(density/0.84f)*frontBoost*outerFade;

}
fragment float4 np1160BlackEmission(BHQuad in [[stage_in]],constant BHU& u [[buffer(1)]],texture2d<float> map0 [[texture(0)]],texture2d<float> map1 [[texture(1)]],texture2d<float> map2 [[texture(2)]]) {
 float2 frag=float2(in.position.x,u.res.y-in.position.y);
    float2 uv=frag/u.res.xy;
    float4 a=map0.sample(bhNearest,uv),b=map1.sample(bhNearest,uv),c=map2.sample(bhNearest,uv);
    // Grazing, cooler foreground bh779_plasma also absorbs the secondary image.
    float opacity=0.72f*exp(-bhSq((a.x-13.0f)/5.0f))*(1.0f-smoothstep(0.12f,0.32f,a.z));
    float transmission=exp(-opacity);
    float3 col=bh779_plasma(a,frag,u)+transmission*(bh779_plasma(b,frag,u)*0.86f+bh779_plasma(c,frag,u)*0.55f);
    float2 p=(frag-u.centerTilt.xy*u.res.xy)/u.res.y;
    float radius=length(p)*27.5f;
    float2 q=float2x2(float2(cos(u.centerTilt.z),-sin(u.centerTilt.z)),float2(sin(u.centerTilt.z),cos(u.centerTilt.z)))*p;
    col*=max(smoothstep(2.61f,2.68f,radius),1.0f-smoothstep(0.040f,0.058f,abs(q.y)));
    float az=atan2(q.y,q.x)/bh779_TAU;
    float stream=bh779_noiseP(float2(radius*2.2f,az*20.0f-u.centerTilt.w/8.0f*5.0f),5.0f);
    float silk=bh779_fbmP(float2(radius*12.0f+(stream-0.5f)*0.6f,az*32.0f-u.centerTilt.w/8.0f*8.0f),8.0f,27.5f/u.res.y*12.0f);
    float arcMask=smoothstep(0.018f,0.055f,abs(q.y));
    col*=mix(1.0f,0.58f+0.84f*silk,arcMask);
    float px=27.5f/u.res.y;
    float d=abs(radius-2.598f);
    float ring=(1.0f-smoothstep(px*0.08f,px*0.76f,d))*0.54f;
    ring+=0.055f*exp(-pow(d/(px*2.5f),2.0f));
    float upper=smoothstep(-0.01f,0.03f,p.y);
    ring*=mix(0.42f,1.0f,upper);
    col+=ring*float3(1.0f,0.64f,0.46f);
    return float4(col,1.0f);
}
fragment float4 np1160BlackBlur(BHQuad in [[stage_in]],constant float2& direction [[buffer(1)]],texture2d<float> tex [[texture(0)]]) {
    float2 uv=in.uv;
    float3 c=tex.sample(bhLinear,uv).rgb*0.14446445f;
    c+=(tex.sample(bhLinear,uv+direction*1.411765f).rgb+tex.sample(bhLinear,uv-direction*1.411765f).rgb)*0.235176f;
    c+=(tex.sample(bhLinear,uv+direction*3.294118f).rgb+tex.sample(bhLinear,uv-direction*3.294118f).rgb)*0.141176f;
    c+=(tex.sample(bhLinear,uv+direction*5.176471f).rgb+tex.sample(bhLinear,uv-direction*5.176471f).rgb)*0.057647f;
    c+=(tex.sample(bhLinear,uv+direction*7.058824f).rgb+tex.sample(bhLinear,uv-direction*7.058824f).rgb)*0.014117f;
    return float4(c,1.0f);
}
fragment float4 np1160BlackComposite(BHQuad in [[stage_in]],constant BHU& u [[buffer(1)]],texture2d<float> emission [[texture(0)]],texture2d<float> bloom0 [[texture(1)]],texture2d<float> bloom1 [[texture(2)]],texture2d<float> bloom2 [[texture(3)]],texture2d<float> bloom3 [[texture(4)]]) {
 float2 frag=float2(in.position.x,u.res.y-in.position.y);
    float2 uv=in.uv;
    float3 base=emission.sample(bhLinear,uv).rgb;
    float3 b0=bloom0.sample(bhLinear,uv).rgb;
    float3 b1=bloom1.sample(bhLinear,uv).rgb;
    float3 b2=bloom2.sample(bhLinear,uv).rgb;
    float3 b3=bloom3.sample(bhLinear,uv).rgb;
    float3 hdr=base*0.96f+0.13f*b0+0.035f*b1;
    float3 col=1.0f-exp(-hdr*1.45f);
    float2 p=(frag-u.centerTilt.xy*u.res.xy)/u.res.y;
    float co=cos(u.centerTilt.z),si=sin(u.centerTilt.z);
    float2 q=float2x2(float2(co,-si),float2(si,co))*p;
    float blue=dot(b2,float3(0.3f,0.5f,0.2f))*0.085f+dot(b3,float3(0.3f,0.5f,0.2f))*0.18f;
    blue+=0.205f*exp(-dot(q/float2(0.235f,0.16f),q/float2(0.235f,0.16f)));
    float planeHaze=0.35f*exp(-bhSq(bhSq(q.x/0.35f))-bhSq(q.y/0.068f));
    planeHaze*=(1.0f-exp(-bhSq(q.x/0.14f)))*(0.7f+0.4f*(2.0f/(1.0f+exp(-12.0f*q.x))-1.0f));
    blue+=planeHaze;
    col+=float3(0.26f,0.59f,0.83f)*blue*pow(max(0.0f,1.0f-max(col.r,max(col.g,col.b))),0.8f);
    float holeMask=smoothstep(0.093f,0.102f,length(p));
    // Existing game sky supplies bh779_stars.
    col*=1.0f-0.16f*smoothstep(0.48f,0.78f,length(uv-0.5f));
    // Premultiplied optical sprite, preserving surrounding game sky;
    // black event horizon remains opaque and bends the source's accretion image.
    float scaledRadius=length(p)*27.5f;
    float horizon=1.0f-smoothstep(2.57f,2.68f,scaledRadius);
    float emissionCoverage=clamp(max(col.r,max(col.g,col.b))*1.25f,0.0f,1.0f);
    float halo=0.32f*exp(-pow(length(q)/0.20f,2.0f));
    float alpha=max(horizon,max(emissionCoverage,halo));
    float edge=1.0f-smoothstep(0.48f,0.72f,length(p));
    // Preserve the foreground disk and original blue halo even inside the
    // projected horizon. RGB is already radiance over black; do not multiply
    // a second time by alpha when compositing over the game sky.
    return float4(clamp(col,0.0f,1.0f)*edge,alpha*edge);
}

struct BHSprite{float4 position [[position]];float2 uv;};
vertex BHSprite np1160SkySpriteVertex(uint id [[vertex_id]],constant float4& rect [[buffer(0)]]){
 const float2 uv[6]={float2(0,0),float2(1,0),float2(1,1),float2(0,0),float2(1,1),float2(0,1)};
 float2 q=uv[id];return {float4(rect.xy+(q*float2(2,-2)+float2(-1,1))*rect.zw,0,1),q};
}
fragment float4 np1160SkySpriteFragment(BHSprite in [[stage_in]],texture2d<float> tex [[texture(0)]]){return tex.sample(bhLinear,in.uv);}
#endif
