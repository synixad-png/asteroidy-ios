#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct TriRockU {float4x4 view,projection;float4 settings;};
struct TriRockV {float4 position [[position]];float3 normal,eye;float4 color;float facet,glimmer;};
inline float3 triLocal(const device float *v,float4 settings,thread float3 &normal,thread float &glimmer){
    float3 localVertex=float3(v[0],v[1],v[2]),center=float3(v[10],v[11],v[12]);
    float seed=v[13],s=seed*6.2831853f,t=fmod(settings.x,32.0f)*.3926990817f;
    float si=sin(t+s),co=cos(t+s),a=.095f*si+.018f*co;
    float3 axis=normalize(float3(.40f+.18f*fract(seed*7.17f),.75f,.25f+.22f*fract(seed*13.11f)));
    float3 rel=localVertex-center,spun=rel*(1.0f-.5f*a*a)+cross(axis,rel)*a;
    float pulse=1.0f+.025f*co;
    float3 dir=normalize(center+float3(.003f,.004f,.006f)),sway=dir*(.012f*si)+float3(co,si,-co)*.005f;
    float3 n=float3(v[3],v[4],v[5]);
    normal=normalize(n+cross(axis,n)*a*.20f);glimmer=.5f+.5f*co;
    return settings.y==1 ? localVertex*1.055f : settings.y==2 ? localVertex*1.065f : center+spun*pulse+sway;
}
vertex TriRockV np1160TriangleVertex(uint id [[vertex_id]],uint inst [[instance_id]],const device float *data [[buffer(0)]],constant TriRockU &u [[buffer(1)]],const device float4x4 *world [[buffer(2)]]){
    const device float *v=data+id*14;float3 n;float g;float3 local=triLocal(v,u.settings,n,g);
    float4x4 mv=u.view*world[inst];float4 eye=mv*float4(local,1);
    TriRockV o;o.position=u.projection*eye;o.normal=normalize((mv*float4(n,0)).xyz);o.eye=eye.xyz;
    o.color=float4(v[6],v[7],v[8],v[9]);o.facet=v[13];o.glimmer=g;return o;
}
vertex float4 np1160TriangleShadow(uint id [[vertex_id]],uint inst [[instance_id]],const device float *data [[buffer(0)]],constant TriRockU &u [[buffer(1)]],const device float4x4 *world [[buffer(2)]]){
    float3 n;float g;return u.projection*world[inst]*float4(triLocal(data+id*14,u.settings,n,g),1);
}
fragment float4 np1160TriangleFragment(TriRockV v [[stage_in]],constant TriRockU &u [[buffer(1)]]){
    float3 n=normalize(v.normal),key=normalize(float3(-.46f,.63f,.84f)),viewDir=normalize(-v.eye);
    if(u.settings.y==1){
        float tangent=abs(dot(n,viewDir)),width=max(.25f,min(.43f,fwidth(tangent)*2.6f));
        float ink=1.0f-smoothstep(width*.27f,width,tangent);if(ink<.025f)discard_fragment();
        float darkening=smoothstep(width*.12f,width*.72f,tangent);
        return float4(mix(float3(.76f,.82f,.87f),float3(.080f,.11f,.15f),darkening),ink*.98f);
    }
    if(u.settings.y==2){
        float facing=dot(n,viewDir);if(facing<.10f)discard_fragment();
        return float4(mix(float3(.075f,.095f,.13f),float3(.69f,.77f,.84f),clamp(v.color.r,0.0f,1.0f)),.83f+.12f*clamp(facing,0.0f,1.0f));
    }
    float diff=max(0.0f,dot(n,key)),rimFactor=1.0f-abs(dot(n,viewDir));
    float oldLight=.47f+.46f*diff,oldRim=.16f*rimFactor*rimFactor;
    float3 oldSilver=v.color.rgb*(oldLight+oldRim);
    float facetLight=.32f+.66f*diff+.085f*rimFactor*rimFactor,facetVariation=.96f+.04f*fract(v.facet*37.71f);
    float3 shaded=v.color.rgb*facetLight*facetVariation;
    float sparseFacet=step(.88f,fract(v.facet*17.71f+.31f)),specular=pow(max(0.0f,dot(n,normalize(key+viewDir))),24.0f);
    float glimmer=sparseFacet*(.085f+.34f*specular)*(.70f+.30f*v.glimmer);
    shaded+=glimmer*float3(.88f,.94f,1.0f);
    return float4(clamp(mix(oldSilver,shaded,clamp(u.settings.w,0.0f,1.0f)),0.0f,1.0f),1);
}
#endif
