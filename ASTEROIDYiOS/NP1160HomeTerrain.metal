#include "SourceHome290Vertex.metalh"

#if NP1160_NATIVE_CORE
#include "NP1160BurrowCut.metalh"
#include "NP1160PortalCut.metalh"
#include "NP1160RelayLight.metalh"
#include "NP1160SourceLighting.metalh"
// NP1160 MissionFilm.cs + atmos.material.frag terrain branch. These are
// the two original 4096x2048 material maps, baked once; albedo remains
// the original 4K atlas. No baked texture file is added to the app.
struct NPHomeBakeRaster { float4 position [[position]]; float2 uv; };
vertex NPHomeBakeRaster np1160HomeBakeVertex(uint id [[vertex_id]]) {
    float2 uv=float2((id<<1u)&2u,id&2u);
    return {float4(uv.x*2.f-1.f,1.f-uv.y*2.f,0,1),uv};
}
struct NPHomeBakeResult {float4 paint [[color(0)]];float4 relief [[color(1)]];};
constexpr sampler npBakeAtlas(coord::normalized,address::repeat,
                              filter::linear,mip_filter::linear);
constexpr sampler npBakeGrain(coord::normalized,address::repeat,filter::linear);
static inline float npNoise(texture2d<float> grain,float2 p) {
    return grain.sample(npBakeGrain,p/1024.f,level(0)).r;
}
static inline float npFraction(texture2d<float> grain,float2 p) {
    return .47f*npNoise(grain,p)+.28f*npNoise(grain,p*2.08f)+
           .16f*npNoise(grain,p*4.27f)+.09f*npNoise(grain,p*8.14f);
}
static inline float npValue(float3 rgb){return dot(rgb,float3(.27f,.57f,.16f));}
fragment NPHomeBakeResult np1160HomeBakeFragment(NPHomeBakeRaster in [[stage_in]],
                 texture2d<float> rock [[texture(0)]],texture2d<float> lava [[texture(1)]],
                 texture2d<float> grain [[texture(2)]]) {
    float2 uv=in.uv,p=uv*float2(2048,1024);
    float3 original=rock.sample(npBakeAtlas,uv,level(0)).rgb;
    float3 mid=rock.sample(npBakeAtlas,uv,level(1.45f)).rgb;
    float3 broad=rock.sample(npBakeAtlas,uv,level(3)).rgb;
    float3 heat=lava.sample(npBakeAtlas,uv,level(0)).rgb;
    float core=heat.g,zone=smoothstep(.15f,.83f,heat.r);
    float2 q=p+float2(npFraction(grain,p*.12f),npFraction(grain,p*.12f+78.f))*3.2f;
    float f=npFraction(grain,q*.28f),detail=npFraction(grain,q*.94f);
    float fracture=abs(npFraction(grain,q*.148f+3.f)-.5f);
    float vein=exp(-fracture*55.f)*smoothstep(.29f,.64f,detail);
    float flecks=npNoise(grain,p*2.33f)-.5f;
    float basalt=smoothstep(.43f,.64f,f+.26f*(detail-.5f)+.07f*flecks);
    float crust=basalt*(1.f-vein)*zone;
    float ridge=npValue(original-mid);
    float height=.64f*ridge+.26f*npValue(mid-broad)+.26f*f+.11f*detail+
                 .029f*flecks-.095f*vein+.17f*crust;
    // PC mission-specific 2.6 derivative multiplier and packed height.
    float2 slope=float2(dfdx(height),dfdy(height))*2.6f;
    float3 color=original+.62f*(original-mid)+.24f*(mid-broad);
    color=mix(color,float3(npValue(color)),.24f);
    color*=.99f+.46f*(f-.5f)+.37f*(detail-.5f)+.13f*flecks-.26f*vein;
    color=mix(color,float3(.135f,.102f,.105f),crust*.72f);
    float flux=(.46f*heat.r+.86f*core)*(1.f-.91f*crust)*(.88f+.56f*(detail-.5f))+.31f*vein*zone;
    NPHomeBakeResult out;
    out.paint=float4(clamp(color,0.f,1.f),clamp(flux,0.f,1.f));
    out.relief=float4(normalize(float3(-slope,1)).xy*.5f+.5f,
                      clamp((height-.02f)*2.6f,0.f,1.f),
                      clamp(.55f+.35f*(f-.5f)+.18f*flecks-.20f*zone,.29f,.88f));
    return out;
}

struct NPHomeTerrainUniforms {
    float4x4 viewProjection,modelView,model,shadowViewProjection;
    float4 sunEye;      // XYZ real PC sun, W lava power
    float4 state;       // X phase, Y secondary fill, Z material (0 rock), W shadow active
};
struct NPHomeTerrainRaster {
    float4 position [[position]];
    float3 normal,eyePosition;
    float4 color,shadowPosition;
    float2 uv;
};
vertex NPHomeTerrainRaster np1160HomeTerrainVertex(uint id [[vertex_id]],
    device const float *mesh [[buffer(0)]],constant NPHomeTerrainUniforms& u [[buffer(1)]]) {
    uint i=id*12u;
    float4 local=float4(mesh[i],mesh[i+1],mesh[i+2],1);
    NPHomeTerrainRaster o;
    o.position=u.viewProjection*u.model*local;
    o.eyePosition=(u.modelView*local).xyz;
    o.normal=normalize(float3x3(u.modelView[0].xyz,u.modelView[1].xyz,u.modelView[2].xyz)*
                       float3(mesh[i+3],mesh[i+4],mesh[i+5]));
    o.color=float4(mesh[i+6],mesh[i+7],mesh[i+8],mesh[i+9]);
    o.uv=float2(mesh[i+10],mesh[i+11]);
    o.shadowPosition=u.shadowViewProjection*u.model*local;
    return o;
}
constexpr sampler npBase(coord::normalized,address::repeat,filter::linear,
                         mip_filter::linear,max_anisotropy(8));
constexpr sampler npDetail(coord::normalized,address::repeat,filter::linear,
                           mip_filter::linear,max_anisotropy(4));
constexpr sampler npShadow(coord::normalized,address::clamp_to_edge,
                           filter::linear,compare_func::less_equal);
static inline float4 npReliefSample(texture2d<float> map,float2 uv,float2 dx,float2 dy,float b) {
    float scale=exp2(b);
    return map.sample(npDetail,uv,gradient2d(dx*scale,dy*scale));
}
static inline float2 npReliefUV(texture2d<float> map,float2 uv,float2 dx,float2 dy,
                                float3 n,float3 v,float3 T,float3 B,float det) {
    float2 size=float2(4096,2048);
    float footprint=max(length(dx*size),length(dy*size));
    float nv=max(0.f,dot(n,v));
    float strength=(1.f-smoothstep(2.5f,6.f,footprint))*smoothstep(.14f,.36f,nv);
    if(strength<.001f||abs(det)<1.e-10f||min(dot(T,T),dot(B,B))<1.e-18f)return uv;
    float2 tangential=float2(dot(v,normalize(T)),dot(v,normalize(B)))*sign(det);
    float2 ray=tangential*float2(.004f,.008f)/max(nv,.27f);
    ray*=strength*min(1.f,12.f/max(length(ray*size),.001f));
    float screenShift=length(ray*size)/max(footprint,.5f);
    if(screenShift<=.40f)return uv;
    ray*=smoothstep(.40f,.85f,screenShift);
    float before=1.f-map.sample(npDetail,uv,gradient2d(dx,dy)).b;
    if(before<.0001f)return uv;
    for(int j=1;j<=3;j++){
        float t=float(j)/3.f;
        float after=1.f-map.sample(npDetail,uv-ray*t,gradient2d(dx,dy)).b-t;
        if(after<=0.f)return uv-ray*(t-(1.f-clamp(before/max(before-after,.0001f),0.f,1.f))/3.f);
        before=after;
    }
    return uv-ray;
}
fragment float4 np1160HomeTerrainFragment(NPHomeTerrainRaster in [[stage_in]],
    constant NPHomeTerrainUniforms& u [[buffer(1)]],
    texture2d<float> baseMap [[texture(0)]],texture2d<float> glowMap [[texture(1)]],
    texture2d<float> stoneMap [[texture(2)]],texture2d<float> normalMap [[texture(3)]],
    depth2d<float> shadowMap [[texture(4)]],constant float4* relayLights [[buffer(11)]],constant float4* burrow [[buffer(12)]],constant float4* portal [[buffer(14)]],constant float4& sourceLighting [[buffer(15)]]) {
    if(np1160PortalCut(in.eyePosition,portal)||burrowCut1078(in.eyePosition,burrow))discard_fragment();
    bool rock=u.state.z<.5f;
    float4 base=in.color;
    if(rock)base*=baseMap.sample(npBase,in.uv);
    float3 n=normalize(in.normal),l=normalize(u.sunEye.xyz),v=normalize(-in.eyePosition);
    float d=max(0.f,dot(n,l));
    float band=.54f+.62f*d;
    float rim=.10f*smoothstep(.72f,.86f,1.f-max(0.f,dot(n,v)))*smoothstep(.1f,.3f,d);
    float3 ink=base.rgb*(band+rim)+np1160SourceExtra106(base.rgb,n,l,v,sourceLighting);
    float3 emission=float3(0);
    if(rock) {
        float3 dx=dfdx(in.eyePosition),dy=-dfdy(in.eyePosition),X=cross(dy,n),Y=cross(n,dx);
        float det=dot(dx,X);
        float2 stx=dfdx(in.uv),sty=-dfdy(in.uv);
        float3 T=X*stx.x+Y*sty.x,B=X*stx.y+Y*sty.y;
        float2 uv=npReliefUV(normalMap,in.uv,stx,sty,n,v,T,B,det);
        float4 stone=npReliefSample(stoneMap,uv,stx,sty,-.37f);
        float4 detail=npReliefSample(normalMap,uv,stx,sty,-.23f);
        float2 slope=detail.xy*2.f-1.f,xy=slope*.65f;
        float3 rockN=normalize(n+(xy.x*T+xy.y*B)*rsqrt(max(1.e-19f,max(dot(T,T),dot(B,B)))));
        float reliefSun=max(0.f,dot(rockN,l));
        float ridge=smoothstep(.22f,.74f,detail.b);
        float spec=pow(max(0.f,dot(rockN,normalize(l+v))),mix(10.f,32.f,1.f-detail.a));
        ink*=clamp(1.f+.26f*(reliefSun-d)+.11f*(ridge-.5f)+.07f*spec,.86f,1.18f);
        float3 lava=glowMap.sample(npDetail,in.uv).rgb;
        emission=np1160HomeEmission(lava,u.sunEye.w);
        float zone=smoothstep(.24f,.58f,lava.r);
        if(u.state.x>=0.f&&zone>.001f){
            float2 direction=normalize(float2(.64f,.77f)+slope*.48f);
            float phase=fract(u.state.x+in.uv.x*7.f+in.uv.y*3.f);
            float weight=smoothstep(0.f,.20f,phase)*(1.f-smoothstep(.80f,1.f,phase));
            float2 wave=float2(in.uv.y*43.f+in.uv.x*19.f,in.uv.x*57.f-in.uv.y*23.f)
                        +u.state.x*float2(3,-4);
            float2 warp=sin(6.2831853f*wave)*float2(.0011f,.0022f)*zone;
            float moving=npReliefSample(stoneMap,uv-direction*float2(.008f,.016f)*phase+warp,stx,sty,-.37f).a;
            float flux=mix(stone.a,moving,weight);
            float front=sin(6.2831853f*(in.uv.x*19.f+in.uv.y*11.f-u.state.x*3.f+flux*.65f));
            float pulse=sin(6.2831853f*(in.uv.x*7.f-in.uv.y*5.f-u.state.x*2.f));
            float gain=clamp(1.f+1.55f*front+.40f*pulse+2.6f*(flux-stone.a),.18f,3.2f);
            emission*=mix(1.f,gain,zone);
        }
    }
    if(u.state.w>.5f){
        float3 ndc=in.shadowPosition.xyz/max(.0001f,in.shadowPosition.w);
        float2 s=ndc.xy*float2(.5f,-.5f)+.5f;
        if(s.x>.003f&&s.x<.997f&&s.y>.003f&&s.y<.997f&&ndc.z>0.f&&ndc.z<1.f){
            float z=ndc.z-(.00105f+.0014f*(1.f-d)),visible=0.f;
            const float stride=.00048828125f*2.4f;
            for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
                float weight=float((x==0?2:1)*(y==0?2:1));
                visible+=weight*shadowMap.sample_compare(npShadow,s+float2(x,y)*stride,z);
            }
            ink*=mix(.24f,1.f,visible/16.f);
        }
    }
    ink+=base.rgb*float3(.85f,.94f,1.f)*u.state.y*max(0.f,dot(n,-l));
    if(rock) {
        float3 center=u.modelView[3].xyz;
        float3 radial=normalize(in.eyePosition-center);
        float hemisphere=smoothstep(-.30f,.66f,dot(radial,l));
        float nearHeat=glowMap.sample(npDetail,in.uv,bias(3.8f)).r;
        float localHeat=glowMap.sample(npDetail,in.uv).r;
        float bounce=smoothstep(.04f,.44f,nearHeat)*(1.f-smoothstep(.26f,.64f,localHeat));
        // NP1102 corrected gain (no artificially overexposed hemisphere).
        ink=ink*(.66f+.20f*hemisphere+.10f*d*hemisphere)+base.rgb*float3(1,.38f,.095f)*bounce*.55f;
    }
    float limit=rock ? 8.f:1.f;
    float3 c=clamp(ink+emission,0.f,limit);
    return float4(clamp(burrowShade1080(in.eyePosition,c+np1160RelayLight(relayLights,in.eyePosition,n,c),burrow),0.f,limit),base.a);
}
#endif
