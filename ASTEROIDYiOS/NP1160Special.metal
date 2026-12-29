#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct SpecialU{float4x4 view,projection,model,shadow;float4 sunRadius,clockKind;};
struct SpecialV{float4 position [[position]];float3 world,normal,eye;float4 color,shadow;float unlit;};
SpecialV specialTransform(float3 p,float3 n,float4 color,float unlit,constant SpecialU &u){
    SpecialV o;float4 w=u.model*float4(p,1),eye=u.view*w;
    o.position=u.projection*eye;o.world=w.xyz;o.eye=eye.xyz;
    o.normal=normalize((u.model*float4(n,0)).xyz);
    o.color=color;o.shadow=u.shadow*w;o.unlit=unlit;return o;
}
vertex SpecialV np1160SpecialBodyVertex(uint id [[vertex_id]],device const float *data [[buffer(0)]],constant SpecialU &u [[buffer(1)]]){
    bool crab=u.clockKind.y==2.f;const device float *p=data+id*(crab?7:10);
    int color=crab?3:6;
    return specialTransform(float3(p[0],p[1],p[2]),crab?float3(0,0,1):float3(p[3],p[4],p[5]),float4(p[color],p[color+1],p[color+2],p[color+3]),crab?1.f:0.f,u);
}
vertex SpecialV np1160GuardianRotorVertex(uint id [[vertex_id]],constant SpecialU &u [[buffer(1)]]){
    uint rotor=id/18u,blade=(id%18u)/6u,corner=id%6u;
    const uint order[6]={0,1,2,0,2,3};uint q=order[corner];
    float phase=u.clockKind.x*(rotor%2u==0u?27.f:-27.f)+float(rotor)*1.41f;
    float a=phase+float(blade)*2.f*3.14159265358979323846f/3.f;
    float angle=a+(q>=2u?.24f:0.f),radius=(q==0u||q==3u)?.095f:.288f;
    float2 center=float2(rotor%2u==0u?-1.17f:1.17f,rotor<2u?-.83f:.83f);
    return specialTransform(float3(center+float2(cos(angle),sin(angle))*radius,(q==0u||q==3u)?.075f:.077f),
                            float3(0,0,1),float4(.42f,.53f,.61f,1),1.f,u);
}
fragment float4 np1160SpecialFragment(SpecialV in [[stage_in]],constant SpecialU &u [[buffer(1)]],depth2d<float> depthMap [[texture(0)]]){
    if(in.unlit>.5f)return clamp(in.color,0.f,1.f);
    float3 light=normalize(u.sunRadius.xyz),n=normalize(in.normal);
    float d=max(0.f,dot(n,light));
    float3 eyeNormal=normalize((u.view*float4(n,0)).xyz),view=normalize(-in.eye);
    float rim=.10f*smoothstep(.72f,.86f,1.f-max(0.f,dot(eyeNormal,view)))*smoothstep(.1f,.3f,d);
    float3 ink=in.color.rgb*(.54f+.62f*d+rim);
    float ahead=dot(-in.world,light),radius=u.sunRadius.w;
    if(ahead>0.f && length(in.world)>radius+1.5f){
        float offAxis=length(-in.world-light*ahead);
        ink*=mix(.80f,1.f,smoothstep(radius*.997f,radius*1.028f,offAxis));
    }
    float3 s=in.shadow.xyz/max(.0001f,in.shadow.w);float2 uv=s.xy*float2(.5f,-.5f)+.5f;
    if(all(uv>.003f)&&all(uv<.997f)&&s.z>0.f&&s.z<1.f){
        constexpr sampler sample(address::clamp_to_edge,filter::linear,compare_func::less_equal);
        float z=s.z-(.00105f+.0014f*(1.f-d)),v=0.f;
        for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
            float weight=float((x==0?2:1)*(y==0?2:1));
            v+=weight*depthMap.sample_compare(sample,uv+float2(x,y)*(2.4f/2048.f),z);
        }
        ink*=mix(.24f,1.f,v/16.f);
    }
    return float4(clamp(ink,0.f,1.f),in.color.a);
}
#endif
