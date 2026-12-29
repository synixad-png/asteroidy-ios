#if NP1160_NATIVE_CORE
#include <metal_stdlib>
#include "NP1160PlanetFilm.metalh"
#include "NP1160SourceLighting.metalh"
using namespace metal;
#include "NP1160BurrowCut.metalh"
struct LegacyU{float4x4 view,projection,shadowProjection,model;float4 sun,settings;};
struct LegacyV{float4 position [[position]];float3 normal,eye;float4 color,shadow;};
vertex LegacyV np1160LegacyVertex(uint id [[vertex_id]],uint inst [[instance_id]],const device float *data [[buffer(0)]],constant LegacyU &u [[buffer(1)]],const device float4x4 *world [[buffer(2)]]){
    const device float *v=data+id*10;
    float4x4 m=u.model; if(u.settings.w>0.5f) m=world[inst];
    float4 p=m*float4(v[0],v[1],v[2],1),eye=u.view*p;
    LegacyV o;o.position=u.projection*eye;o.normal=normalize((u.view*m*float4(v[3],v[4],v[5],0)).xyz);
    o.eye=eye.xyz;o.color=float4(v[6],v[7],v[8],v[9]);o.shadow=u.shadowProjection*p;return o;
}
vertex float4 np1160LegacyShadow(uint id [[vertex_id]],uint inst [[instance_id]],const device float *data [[buffer(0)]],constant float4x4 &vp [[buffer(1)]],const device float4x4 *world [[buffer(2)]]){
    const device float *v=data+id*10;return vp*world[inst]*float4(v[0],v[1],v[2],1);
}
fragment float4 np1160LegacyFragment(LegacyV v [[stage_in]],constant LegacyU &u [[buffer(1)]],depth2d<float> depthMap [[texture(5)]],texture2d<float> panorama [[texture(6)]],constant float4* burrow [[buffer(12)]],constant float4& sourceLighting [[buffer(15)]]){
    if(burrowCut1078(v.eye,burrow))discard_fragment();
    float3 n=normalize(v.normal),L=normalize(u.sun.xyz),V=normalize(-v.eye);
    float d=max(0.0f,dot(n,L)),band=.54f+.62f*d;
    float rim=.10f*smoothstep(.72f,.86f,1.0f-max(0.0f,dot(n,V)))*smoothstep(.1f,.3f,d);
    float3 ink=v.color.rgb*(band+rim)+np1160SourceExtra106(v.color.rgb,n,L,V,sourceLighting);
    float3 center=u.view[3].xyz;
    if(u.settings.y>0.5f){
        float ndv=clamp(dot(n,V),0.0f,1.0f),sheen=pow(max(0.0f,dot(n,normalize(L+V))),38.0f)*d;
        float horizon=smoothstep(-.30f,.65f,dot(normalize(v.eye-center),L));
        float3 env=np1160PanoramaReflection(reflect(-V,n),1.3f,u.view,u.settings.x,panorama);
        float fres=pow(1.0f-ndv,3.0f);
        float3 coat=env*(.32f+.58f*fres)*(.70f+.30f*v.color.rgb);
        ink=ink*(.82f+.26f*horizon)+coat+float3(.93f,.94f,1.0f)*(.48f*sheen+.07f*fres*d);
    }
    float3 ray=center-v.eye;
    float ahead=dot(ray,L);
    if(ahead>0.f && length(ray)>u.settings.z+1.5f)ink*=mix(.80f,1.0f,smoothstep(u.settings.z*.997f,u.settings.z*1.028f,length(ray-L*ahead)));
    constexpr sampler cmp(coord::normalized,address::clamp_to_edge,filter::linear,compare_func::less_equal);
    float3 ndc=v.shadow.xyz/max(.0001f,v.shadow.w);float2 uv=ndc.xy*float2(.5f,-.5f)+.5f;
    if(uv.x>.003f && uv.x<.997f && uv.y>.003f && uv.y<.997f && ndc.z>0.f && ndc.z<1.f){
        float z=ndc.z-(.00105f+.0014f*(1.f-d)),visibility=0.f;
        for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
            float weight=float((x==0?2:1)*(y==0?2:1));visibility+=weight*depthMap.sample_compare(cmp,uv+float2(x,y)*(.00048828125f*2.4f),z);
        }
        ink*=mix(.24f,1.f,visibility/16.f);
    }
    return float4(clamp(burrowShade1080(v.eye,ink,burrow),0.f,1.f),v.color.a);
}
#endif
