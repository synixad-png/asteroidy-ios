#if NP1160_NATIVE_CORE
#include "SourceHome290Vertex.metalh"
struct SkyHomeU {float4x4 mvp,model;float4 sun;float4 settings;};
vertex W3Home290Output np1160SkyHomeVertex(uint id [[vertex_id]],device const float *mesh [[buffer(0)]],constant SkyHomeU& u [[buffer(1)]]){
    W3Home290Uniforms old={u.mvp,u.model,uint(u.settings.x),u.settings.y};
    return sourceHome290Vertex(id,mesh,old);
}
fragment float4 np1160SkyHomeFragment(W3Home290Output in [[stage_in]],constant SkyHomeU& u [[buffer(1)]],texture2d<float> baseMap [[texture(0)]],texture2d<float> glowMap [[texture(1)]]){
    constexpr sampler tex(coord::normalized,address::repeat,filter::linear,mip_filter::linear);
    bool rock=u.settings.x<.5f;float4 base=in.color;
    if(rock)base*=baseMap.sample(tex,in.uv);
    float3 n=normalize(in.normal),l=normalize(u.sun.xyz),v=normalize(-in.viewPosition);
    float d=max(0.f,dot(n,l));
    float rim=.10f*smoothstep(.72f,.86f,1.f-max(0.f,dot(n,v)))*smoothstep(.1f,.3f,d);
    float3 ink=base.rgb*(.54f+.62f*d+rim);
    ink+=base.rgb*float3(.85f,.94f,1.f)*.36f*max(0.f,dot(n,-l));
    if(rock)ink+=np1160HomeEmission(glowMap.sample(tex,in.uv).rgb,u.settings.y);
    return float4(clamp(ink,0.f,1.f),base.a);
}
#endif
