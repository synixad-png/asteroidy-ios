#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct FilmSky {float4x4 inverseView,view;float4 focalMotion,settings,starExposure;};
struct FilmRaster {float4 position [[position]];float2 xy;};
vertex FilmRaster np1160FilmSkyVertex(uint id [[vertex_id]]){
    float2 xy=float2((id==1)?3.0f:-1.0f,(id==2)?3.0f:-1.0f);
    FilmRaster o;o.position=float4(xy,0,1);o.xy=xy;return o;
}
fragment float4 np1160FilmSkyFragment(FilmRaster in [[stage_in]],constant FilmSky &u [[buffer(1)]],texture2d<float> panorama [[texture(0)]]){
    if(u.settings.x<=0.0f)return float4(.012f,.021f,.040f,1.0f);
    constexpr sampler tex(s_address::repeat,t_address::clamp_to_edge,filter::linear,mip_filter::linear);
    float3 world=normalize((u.inverseView*float4(in.xy/u.focalMotion.xy,-1.0f,0.0f)).xyz);
    float cs=u.focalMotion.z,sn=u.focalMotion.w;
    float3 d=float3(world.x*cs-world.z*sn,-world.x*sn-world.z*cs,world.y);
    float2 st=float2(.5f+atan2(d.x,d.y)/6.2831853f,.31f-asin(clamp(d.z,-1.0f,1.0f))/1.570796f);
    float3 neb=panorama.sample(tex,st).rgb*float3(.87f,.91f,.98f);
    float3 rgb=1.0f-(1.0f-float3(.012f,.021f,.040f))*exp(-neb*u.settings.x);
    return float4(rgb,1.0f);
}
// NP1035 / StartupSpaceShaders: original packed stars and point shader.
struct MissionStarRaster {float4 position [[position]];float pointSize [[point_size]];float3 color;float lum,halo;};
vertex MissionStarRaster np1160MissionStarVertex(uint id [[vertex_id]],const device float *stars [[buffer(0)]],
    constant FilmSky &u [[buffer(1)]],constant float &clock [[buffer(2)]]){
    const device float *s=stars+id*10;
    float3 p=float3(s[0],s[1],s[2]);float4 meta=float4(s[3],s[4],s[5],s[6]);float3 color=float3(s[7],s[8],s[9]);
    float cs=u.focalMotion.z,sn=u.focalMotion.w;
    float3 rotated=float3(p.x*cs+p.z*sn,p.y,p.z*cs-p.x*sn);
    float3 eye=(u.view*float4(rotated,0)).xyz;
    float z=-eye.z;
    MissionStarRaster o;o.position=float4(eye.xy*u.focalMotion.xy,.5f*z,z);
    float size=meta.x*(1.0f+(meta.w-.43f)*.62f*u.settings.y);
    o.pointSize=clamp((2.3f+size*2.7f)*u.settings.w,1.0f,24.0f*u.settings.w);
    o.color=clamp(mix(float3(dot(color,float3(.2126f,.7152f,.0722f))),color,u.settings.z),0.0f,1.0f);
    float pulse=1.0f+.065f*smoothstep(.72f,1.0f,meta.w)*sin(clock*.49f+dot(p,float3(73,29,51)));
    o.lum=min(2.35f,pow(max(.001f,meta.y),.72f)*2.45f*u.starExposure.x)*pulse*mix(.65f,1.0f,u.starExposure.y);o.halo=meta.w*u.starExposure.y;
    return o;
}
fragment float4 np1160MissionStarFragment(MissionStarRaster in [[stage_in]],float2 pc [[point_coord]]){
    float2 p=(pc-.5f)*2.0f;float r2=dot(p,p);
    float core=exp(-r2*18.0f),halo=exp(-r2*(2.4f+3.2f*(1.0f-in.halo)));
    float value=(core*.81f+halo*(.13f+.22f*in.halo))*in.lum;
    if(value<.004f)discard_fragment();
    return float4(in.color*value,1.0f);
}
#endif
