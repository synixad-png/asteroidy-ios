#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
#include "NP1160PlanetFilm.metalh"
struct MirrorRockUniforms {float4x4 view,projection;float4 settings;};
struct MirrorRockRaster {float4 position [[position]];float3 eye,normal;float panel;};
vertex MirrorRockRaster np1160MirrorRockVertex(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *data [[buffer(0)]],constant MirrorRockUniforms &f [[buffer(1)]],const device float4x4 *world [[buffer(2)]]){
    const device float *v=data+id*10;
    float4x4 model=f.view*world[instance];float4 eye=model*float4(v[0],v[1],v[2],1.0f);
    MirrorRockRaster o;o.position=f.projection*eye;o.eye=eye.xyz;
    o.normal=(model*float4(v[3],v[4],v[5],0.0f)).xyz;o.panel=v[6];return o;
}
fragment float4 np1160MirrorRockFragment(MirrorRockRaster in [[stage_in]],constant MirrorRockUniforms &f [[buffer(1)]],
    texturecube<float> cube [[texture(7)]]){
    if(in.panel<.5f)return float4(0,0,0,1);
    constexpr sampler tex(address::clamp_to_edge,filter::linear);
    float3 r=reflect(normalize(in.eye),normalize(in.normal)),w=normalize(np1160ToWorld(r,f.view));
    float3 c=f.settings.x>.5f?np1160MirrorRadiance(cube.sample(tex,w).rgb)*.982f:float3(.11f,.14f,.18f)*(.6f+.4f*abs(w.y));
    return float4(clamp(c+f.settings.y,0.0f,1.0f),1);
}
vertex float4 np1160MirrorRockShadow(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *data [[buffer(0)]],constant float4x4 &vp [[buffer(1)]],const device float4x4 *world [[buffer(2)]]){
    const device float *v=data+id*10;return vp*world[instance]*float4(v[0],v[1],v[2],1.0f);
}
#endif
