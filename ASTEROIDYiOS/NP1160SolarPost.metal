#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
#include "NP1160FilmFinish.metalh"
// A compatible no-write pipeline is used ONLY to safely abort an invalid
// sample-variant frame. The command owner checks the error before committing.
struct MSAAAbortV{float4 position [[position]];float pointSize [[point_size]];};
vertex MSAAAbortV np1160MSAAAbortVertex(uint id [[vertex_id]]){return {float4(2.f,2.f,2.f,1.f),1.f};}
fragment float4 np1160MSAAAbortFragment(){discard_fragment();return float4(0.f);}
struct SolarQuad{float4 position [[position]];float2 uv;};
vertex SolarQuad np1160SolarQuad(uint id [[vertex_id]]){
    float2 uv=float2((id<<1u)&2u,id&2u);
    return {float4(uv.x*2.f-1.f,1.f-uv.y*2.f,0,1),uv};
}
// Copy the actual source sky into the 2x world target before tunnel geometry.
// All samples retain the exact single-sample background pixel, no second grade.
fragment float4 np1160MSAABackgroundFragment(SolarQuad in [[stage_in]],texture2d<float> source [[texture(0)]]){
    return source.read(uint2(in.position.xy));
}
struct SolarDiscU{float4 viewportSun,style;float4 clockSize;};
inline float sunHash21(float2 p){p=fract(p*float2(123.34f,345.45f));p+=dot(p,p+34.345f);return fract(p.x*p.y);}
inline float sunMod(float a,float b){return a-b*floor(a/b);}
inline float3 sunRays(float2 p,float d,float r,float t,float quality,float gain){
    const float PI=3.14159265359f,TAU=6.28318530718f;
    float theta=atan2(p.y,p.x),beams=0.f,fineBeams=0.f,fromEdge=max(d-r,0.f);
    int samples=int(clamp(ceil(24.f*quality),12.f,24.f));
    for(int i=0;i<24;i++){
        if(i>=samples)break;
        float k=float(i)*24.f/float(samples),seed=sunHash21(float2(k,13.7f)),seed2=sunHash21(float2(k,71.2f));
        float center=-PI+(k+.30f*(seed-.5f))*(TAU/24.f);
        float bend=.042f*sin(t*.37f+k*1.91f+fromEdge*10.5f)+.023f*sin(t*.23f-k*2.29f+fromEdge*16.f),drift=.013f*sin(t*.45f+k*1.43f);
        float delta=abs(sunMod(theta-center-bend-drift+PI,TAU)-PI),width=mix(.065f,.115f,seed);
        float soft=exp(-pow(delta/width,2.f)*1.15f),sharp=exp(-pow(delta/(width*.42f),2.f));
        float len=mix(1.42f,2.95f,seed2)*(1.f+.075f*sin(t*.29f+k*2.1f));
        float tail=exp(-pow(fromEdge/(r*len),1.6f)),pulse=.82f+.18f*sin(t*.61f+k*1.27f);
        float intensity=mix(.075f,.145f,seed2)*pulse*tail*(24.f/float(samples));
        beams+=soft*intensity;fineBeams+=sharp*intensity*.32f;
    }
    float emerge=smoothstep(r*.72f,r*1.18f,d),diffuse=exp(-pow(fromEdge/(r*2.2f),1.7f))*.024f;
    return (float3(1,.58f,.39f)*beams+float3(1,.76f,.60f)*fineBeams+float3(1,.47f,.32f)*diffuse)*emerge*gain;
}
fragment float4 np1160SolarDisc(SolarQuad v [[stage_in]],constant SolarDiscU& u [[buffer(1)]]){
    float2 uv=float2(v.uv.x,1.f-v.uv.y),p=(uv-u.viewportSun.zw)*float2(u.viewportSun.x/u.viewportSun.y,1);
    float d=length(p),t=u.clockSize.x,r=.097f*u.clockSize.y*(1.f+.0075f*sin(t*.91f)+.0040f*sin(t*1.33f));
    float3 rays=sunRays(p,d,r,t,u.style.w,u.style.y);
    float pulse=1.f+.075f*sin(t*.64f)+.038f*sin(t*.93f);
    float outer=exp(-pow(d/(r*2.85f),2.f))*.18f*u.style.z,ambient=exp(-pow(d/(r*2.1f),2.f))*.22f*u.style.z;
    float amber=exp(-pow(max(d-r*.65f,0.f)/(r*.60f),1.55f))*.58f,gold=exp(-pow(max(d-r*.77f,0.f)/(r*.30f),1.55f))*.60f;
    float3 bloom=(float3(1,.38f,.25f)*outer+float3(1,.44f,.30f)*ambient+float3(1,.46f,.24f)*amber+float3(1,.67f,.33f)*gold)*u.style.x*pulse;
    float edge=max(.0014f,1.7f/u.viewportSun.y),disc=1.f-smoothstep(r-edge,r+edge,d);
    return float4(rays+bloom+float3(1,.994f,.969f)*disc,disc);
}
// Source v739 mask, v738 shafts, NP1131 dust volume and depth-aware upsample.
// Pixel UVs are Metal top-left; ray reconstruction explicitly inverts Y.
struct SolarPostU{float4x4 view,projection,shadowVP;float4 resolutionSun,eyeTime,rightLens,upLens,forwardNear,sunRadius,postSwitches;};
constexpr sampler depthNearest(address::clamp_to_edge,filter::nearest);
constexpr sampler postLinear(address::clamp_to_edge,filter::linear);
constexpr sampler solarCompare(address::clamp_to_edge,filter::linear,compare_func::less_equal);
inline float sky739(depth2d<float> depth,float2 uv){return step(.999985f,depth.sample(depthNearest,clamp(uv,.00001f,.99999f)));}
fragment float4 np1160SolarMask(SolarQuad in [[stage_in]],constant SolarPostU& u [[buffer(1)]],depth2d<float> depths [[texture(0)]]){
    float2 uv=in.uv,texel=1.f/u.resolutionSun.xy,halfPx=texel*.5f;
    float open=.25f*(sky739(depths,uv+float2(halfPx.x,halfPx.y))+sky739(depths,uv+float2(-halfPx.x,halfPx.y))+sky739(depths,uv+float2(halfPx.x,-halfPx.y))+sky739(depths,uv-halfPx));
    if(open<.001f)return float4(0);
    float adjacent=.25f*(sky739(depths,uv+float2(texel.x,0))+sky739(depths,uv-float2(texel.x,0))+sky739(depths,uv+float2(0,texel.y))+sky739(depths,uv-float2(0,texel.y)));
    float edge=open*clamp((1.f-adjacent)*2.35f,0.f,1.f);
    float dist=length((uv-u.resolutionSun.zw)*float2(u.resolutionSun.x/u.resolutionSun.y,1));
    float sunlight=exp(-3.2f*dist*dist)*(.010f*open+.52f*edge);
    return float4(float3(sunlight),1);
}
inline float hash1131(float3 p){p=fract(p*.1031f);p+=dot(p,p.yzx+33.33f);return fract((p.x+p.y)*p.z);}
inline float noise1131(float3 p){
    float3 i=floor(p),f=fract(p);f=f*f*(3.f-2.f*f);
    float a=mix(hash1131(i),hash1131(i+float3(1,0,0)),f.x),b=mix(hash1131(i+float3(0,1,0)),hash1131(i+float3(1,1,0)),f.x);
    float c=mix(hash1131(i+float3(0,0,1)),hash1131(i+float3(1,0,1)),f.x),d=mix(hash1131(i+float3(0,1,1)),hash1131(i+float3(1,1,1)),f.x);
    return mix(mix(a,b,f.y),mix(c,d,f.y),f.z);
}
inline float density1131(float3 p,float time){
    p=(p-float3(.95f,.36f,-.62f)*time)*.048f;
    float coarse=noise1131(p*.57f);if(coarse<=.33f)return 0.f;
    float3 q=p+float3(sin(p.y*.82f+p.z*.51f),sin(p.z*.73f+p.x*.39f),sin(p.x*.62f-p.y*.46f))*1.18f;
    float fold=1.f-abs(2.f*noise1131(q*float3(.71f,1.9f,1.2f))-1.f);if(fold<=.38f)return 0.f;
    float detail=noise1131(q*3.4f),veil=smoothstep(.33f,.74f,coarse)*smoothstep(.38f,.93f,fold);
    return veil*veil*(.16f+.84f*detail);
}
inline float viewDepth1131(float dep,float near){return near*1600.f/(1600.f-dep*(1600.f-near));}
inline float3 integrateDust1131(float2 uv,float shaft,constant SolarPostU& u,depth2d<float> depths,depth2d<float> shadow){
    float viewed=viewDepth1131(depths.sample(depthNearest,uv),u.forwardNear.w);
    float2 screen=float2(uv.x*2.f-1.f,1.f-uv.y*2.f);
    float3 ray=normalize(u.forwardNear.xyz+u.rightLens.xyz*screen.x*u.rightLens.w+u.upLens.xyz*screen.y*u.upLens.w);
    float cosView=max(.1f,dot(ray,u.forwardNear.xyz)),farD=min(190.f,viewed/cosView),stepLen=max(0.f,farD-2.f)/10.f;
    if(stepLen<=0.f)return float3(0,0,min(viewed,190.f)/190.f);
    float mu=dot(ray,u.sunRadius.xyz);const float g=.72f;
    float phase=(1.f-g*g)/pow(max(.025f,1.f+g*g-2.f*g*mu),1.5f),phaseGain=clamp(.07f+.19f*phase,.06f,1.15f);
    float trans=1.f,scatter=0.f;
    for(int k=0;k<10;k++){
        float t=2.f+(float(k)+.5f)*stepLen;float3 p=u.eyeTime.xyz+ray*t;
        float dens=density1131(p,u.eyeTime.w);if(dens<=0.f)continue;
        float h=dot(p,u.sunRadius.xyz),limb=length(p-u.sunRadius.xyz*min(0.f,h));
        float lit=smoothstep(u.sunRadius.w-1.4f,u.sunRadius.w+3.8f,limb);
        if(lit>.01f){
            float4 sc=u.shadowVP*float4(p,1);float3 c=sc.xyz/max(.0001f,sc.w);float2 suv=c.xy*float2(.5f,-.5f)+.5f;
            if(all(suv>0.f)&&all(suv<1.f)&&c.z>0.f&&c.z<1.f)lit*=shadow.sample_compare(solarCompare,suv,c.z-.0005f);
        }
        float alpha=1.f-exp(-dens*stepLen*.034f),beam=clamp(.32f+shaft*2.35f,0.f,1.f);
        scatter+=trans*alpha*lit*phaseGain*beam;trans*=1.f-alpha;
    }
    return float3(clamp(scatter*1.15f,0.f,.45f),clamp((1.f-trans)*.13f,0.f,.16f),min(viewed,190.f)/190.f);
}
fragment float4 np1160SolarShaft(SolarQuad in [[stage_in]],constant SolarPostU& u [[buffer(1)]],
    texture2d<float> mask [[texture(0)]],depth2d<float> depths [[texture(1)]],depth2d<float> shadow [[texture(2)]]){
    float2 uv=in.uv,delta=u.resolutionSun.zw-uv;float ang=length(delta*float2(u.resolutionSun.x/u.resolutionSun.y,1));
    if(ang>1.40f)return float4(0);
    float2 stepUV=delta*(.96f/64.f);
    float2 halfRes=ceil(u.resolutionSun.xy*.5f),glFrag=float2(in.position.x,halfRes.y-in.position.y);
    float jitter=fract(sin(dot(glFrag,float2(12.9898f,78.233f)))*43758.5453f);
    float2 q=uv+stepUV*jitter;float energy=0.f,decay=1.f;
    for(int i=0;i<64;i++){q+=stepUV;if(all(q>=0.f)&&all(q<=1.f))energy+=mask.sample(postLinear,q).r*decay;decay*=.962f;}
    float fade=1.f-smoothstep(.60f,1.35f,ang),glow=clamp(energy*.145f*fade,0.f,.26f);
    if(u.postSwitches.x<.5f)return float4(glow,0.f,0.f,min(viewDepth1131(depths.sample(depthNearest,uv),u.forwardNear.w),190.f)/190.f);
    float3 dust=integrateDust1131(uv,glow,u,depths,shadow);dust.xy*=1.f-smoothstep(.78f,1.40f,ang);
    return float4(glow,dust);
}
struct DustPointV{float4 position [[position]];float size [[point_size]];float4 tint;float2 optics;};
vertex DustPointV np1160DustPointVertex(uint id [[vertex_id]],const device float* data [[buffer(0)]],constant SolarPostU& u [[buffer(1)]]){
    const device float* a=data+id*9;float4 eye=u.view*float4(a[0],a[1],a[2],1);
    float size=(1.35f+180.f/max(1.f,-eye.z))*mix(.65f,1.7f,a[7]);
    return {u.projection*eye,clamp(size*u.resolutionSun.y/720.f,1.2f,6.f),float4(a[3],a[4],a[5],a[6]),float2(a[7],a[8])};
}
fragment float4 np1160DustPointFragment(DustPointV in [[stage_in]],float2 coord [[point_coord]],constant SolarPostU& u [[buffer(1)]],texture2d<float> shaft [[texture(0)]]){
    float2 p=coord*2.f-1.f;float seed=in.optics.x,a=seed*6.2831853f,ca=cos(a),sa=sin(a);
    float2 q=float2(ca*p.x-sa*p.y,sa*p.x+ca*p.y);float r=length(q*float2(1,1.4f+seed*.5f));
    float spec=1.f-smoothstep(.04f,.40f,r+q.x*q.y*.2f),scatter=pow(max(0.f,1.f-r),1.8f);
    float4 light=shaft.sample(postLinear,in.position.xy/u.resolutionSun.xy);
    float lit=clamp(light.r*8.f+light.g*2.6f,0.f,1.f),energy=in.tint.a*lit*in.optics.y*(spec*.58f+scatter*.42f);
    if(energy<.004f)discard_fragment();return float4(in.tint.rgb*energy,energy);
}
inline float2 dustBilateral1131(texture2d<float> shaft,float2 uv,float z){
    float2 texel=1.f/float2(shaft.get_width(),shaft.get_height()),p=uv/texel-.5f,f=fract(p),base=floor(p);
    float2 sum=float2(0),nearest=float2(0);float wsum=0.f,best=10000.f,nearestZ=0.f;
    for(int y=0;y<2;y++)for(int x=0;x<2;x++){
        float2 i=float2(x,y);float4 d=shaft.sample(postLinear,clamp((base+i+.5f)*texel,texel*.5f,1.f-texel*.5f));
        float dz=abs(d.a*190.f-min(190.f,z));if(dz<best){best=dz;nearest=d.gb;nearestZ=d.a*190.f;}
        float w=mix(1.f-f.x,f.x,i.x)*mix(1.f-f.y,f.y,i.y)*exp(-dz*.25f);sum+=d.gb*w;wsum+=w;
    }
    if(wsum>.025f)return sum/wsum;return nearest*clamp(min(190.f,z)/max(1.f,nearestZ),0.f,1.f);
}
fragment float4 np1160FilmBright(SolarQuad in [[stage_in]],constant NP1160FinishU& u [[buffer(2)]],texture2d<float> scene [[texture(0)]]){
    float2 p=in.uv,pixel=1.f/float2(scene.get_width(),scene.get_height()),sx=float2(pixel.x*13.f,0),sy=float2(0,pixel.y*13.f);
    float3 c=scene.sample(npFilmLinear,p).rgb,neighbor=(scene.sample(npFilmLinear,p+sx).rgb+scene.sample(npFilmLinear,p-sx).rgb+scene.sample(npFilmLinear,p+sy).rgb+scene.sample(npFilmLinear,p-sy).rgb)*.25f;
    float lum=npFilmLuma(c),peak=npFilmPeak(c),contrast=max(0.f,lum-npFilmLuma(neighbor)),pc=max(0.f,peak-npFilmPeak(neighbor));
    float mask=max(smoothstep(.43f,.82f,lum)*smoothstep(.022f,.22f,contrast),.63f*smoothstep(.72f,.97f,peak)*smoothstep(.05f,.23f,pc));
    if(u.settings.x>.5f)mask=max(mask*.55f,smoothstep(.92f,1.55f,peak));
    return float4(c*mask,1);
}
fragment float4 np1160FilmBlur(SolarQuad in [[stage_in]],constant float2& delta [[buffer(1)]],texture2d<float> source [[texture(0)]]){
    float2 p=in.uv;
    float3 c=source.sample(npFilmLinear,p).rgb*.227027f;
    c+=(source.sample(npFilmLinear,p+delta*1.384615f).rgb+source.sample(npFilmLinear,p-delta*1.384615f).rgb)*.316216f;
    c+=(source.sample(npFilmLinear,p+delta*3.230769f).rgb+source.sample(npFilmLinear,p-delta*3.230769f).rgb)*.070270f;
    return float4(c,1);
}
// Source profile 4 HOME orbit: use the common non-HDR film grade; no mission shafts, fog or lens atlas.
fragment float4 np1160OrbitBloomComposite(SolarQuad in [[stage_in]],constant NP1160FinishU& finish [[buffer(2)]],texture2d<float> scene [[texture(0)]],texture2d<float> bloom [[texture(3)]]){
    return float4(clamp(npFilmGrade(scene.sample(npFilmLinear,in.uv).rgb,bloom.sample(npFilmLinear,in.uv).rgb,finish),0.f,1.f),1.f);
}
fragment float4 np1160SolarComposite(SolarQuad in [[stage_in]],constant SolarPostU& u [[buffer(1)]],texture2d<float> scene [[texture(0)]],depth2d<float> depths [[texture(1)]],texture2d<float> shaft [[texture(2)]],constant NP1160FinishU& finish [[buffer(2)]],texture2d<float> bloom [[texture(3)]],texture2d<float> atlas [[texture(4)]]){
    float2 uv=in.uv,pixel=1.f/u.resolutionSun.xy;float3 c=scene.sample(postLinear,uv).rgb;float dep=depths.sample(depthNearest,uv);
    float focus=finish.settings.z;
    if(focus>.001f){
        float2 stepUV=pixel*(3.25f*focus);float3 blur=float3(0);
        for(int iy=-2;iy<=2;iy++){float wy=iy==0?6.f:(abs(iy)==1?4.f:1.f);for(int ix=-2;ix<=2;ix++){float wx=ix==0?6.f:(abs(ix)==1?4.f:1.f);blur+=scene.sample(postLinear,uv+float2(ix,iy)*stepUV).rgb*wx*wy;}}
        c=mix(c,blur/256.f,focus)*(1.f-.12f*focus);
    }
    c=npFilmGrade(c,bloom.sample(postLinear,uv).rgb,finish);
    if(u.postSwitches.y>.5f&&dep>.999985f){
        float s=shaft.sample(postLinear,uv).r;
        float edge=.25f*(4.f-sky739(depths,uv+float2(pixel.x,0))-sky739(depths,uv-float2(pixel.x,0))-sky739(depths,uv+float2(0,pixel.y))-sky739(depths,uv-float2(0,pixel.y)));
        s=min(.32f,s*(1.f+.20f*clamp(edge*2.f,0.f,1.f)));c=1.f-(1.f-c)*(1.f-float3(s*.95f,s*.88f,s*.74f));
    }
    float2 dust=u.postSwitches.x>.5f&&u.postSwitches.y>.5f?dustBilateral1131(shaft,uv,viewDepth1131(dep,u.forwardNear.w)):float2(0);
    c=c*(1.f-dust.y)+float3(1,.89f,.69f)*dust.x;
    if(finish.settings.w>.5f)c=1.f-(1.f-c)*(1.f-npLensOptics(uv,finish,scene,depths,bloom,atlas));
    return float4(clamp(c,0.f,1.f),1.f);
}
#endif
