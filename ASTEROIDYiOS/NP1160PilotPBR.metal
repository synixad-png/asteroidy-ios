#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
// Source atmos.material.frag hull branch + ShipMetalVisual1096 replacements.
struct PilotBakeV{float4 position [[position]];float2 uv;};
struct PilotBakeOut{float4 paint [[color(0)]];float4 relief [[color(1)]];};
constexpr sampler pbrAtlas(s_address::repeat,t_address::clamp_to_edge,filter::linear,mip_filter::linear);
constexpr sampler pbrGrain(address::repeat,filter::linear);
inline float pbN(texture2d<float> grain,float2 p){return grain.sample(pbrGrain,p/1024.f,level(0)).r;}
inline float pbF(texture2d<float> grain,float2 p){return .47f*pbN(grain,p)+.28f*pbN(grain,p*2.08f)+.16f*pbN(grain,p*4.27f)+.09f*pbN(grain,p*8.14f);}
inline float pbVal(float3 a){return dot(a,float3(.27f,.57f,.16f));}
fragment PilotBakeOut np1160PilotBakeFragment(PilotBakeV v [[stage_in]],constant int& packed [[buffer(1)]],
    texture2d<float> hull [[texture(0)]],texture2d<float> normalTex [[texture(1)]],texture2d<float> rough [[texture(2)]],texture2d<float> grain [[texture(3)]]){
    float2 uv=v.uv,p=uv*2048.f;
    float3 b=hull.sample(pbrAtlas,uv,level(0)).rgb,mid=hull.sample(pbrAtlas,uv,level(1.35f)).rgb,broad=hull.sample(pbrAtlas,uv,level(3.f)).rgb;
    float4 rawPbr=rough.sample(pbrAtlas,uv,level(0));float2 rm=packed!=0?rawPbr.ba:rawPbr.gb;
    float y=pbVal(b),mask=smoothstep(.55f,.93f,y);
    float dirt=pbF(grain,p*.081f)-.5f,grainy=pbN(grain,p*1.71f)-.5f;
    float seam=smoothstep(.026f,.32f,pbVal(broad)-y)*smoothstep(.24f,.76f,pbVal(broad)),rim=smoothstep(.036f,.4f,y-pbVal(mid));
    float wear=smoothstep(.38f,.74f,pbF(grain,p*.47f)+.10f*grainy);
    float scratch=smoothstep(.78f,.97f,pbN(grain,float2(p.x*.081f+p.y*.038f,p.y*1.8f)))*smoothstep(.49f,.74f,pbF(grain,p*.12f));
    float stripe=pbN(grain,float2(p.x*.047f,p.y*1.94f))-.5f,pits=smoothstep(.79f,.99f,pbN(grain,p*1.23f))*smoothstep(.52f,.7f,pbF(grain,p*.28f));
    float3 colour=b+.51f*(b-mid)+.145f*(mid-broad);
    colour*=float3(.97f,.982f,1.f)*(1.f+dirt*.23f+grainy*.048f+stripe*.046f);
    colour*=1.f-.41f*seam-.25f*pits-.045f*mask;
    colour+=float3(.24f,.226f,.194f)*rim*wear+.074f*scratch;
    colour=mix(colour,float3(.25f,.263f,.278f),mask*rim*wear*.34f);
    float2 normalXY=rawPbr.rg*2.f-1.f;
    float3 normal=packed!=0?float3(normalXY,sqrt(max(0.f,1.f-dot(normalXY,normalXY)))):normalTex.sample(pbrAtlas,uv,level(0)).rgb*2.f-1.f;
    float dh=(y-pbVal(mid))*.23f-.1f*seam+.03f*rim+.006f*grainy+.018f*scratch-.028f*pits;
    float2 slope=float2(dfdx(dh),dfdy(dh)),xy=normal.xy*1.08f-slope*1.6f;
    PilotBakeOut out;
    out.paint=float4(clamp(colour,0.f,1.f),clamp(.035f+.84f*rm.x+.17f*dirt+.096f*stripe+.12f*seam-.19f*rim*wear,.15f,.86f));
    out.relief=float4(normalize(float3(xy,1.f))*.5f+.5f,clamp(rm.y+rim*wear*.49f,0.f,1.f));
    return out;
}
// Exact Solar Flare GGX, source normal mapping, selected hull material bake,
// directional terrain reflection, canopy horizon, engine radiance and ACES.
// Original PBR shader always sets ship=1 in gameplay (all three craft).
struct PilotU{float4x4 mv,mvp;float4 sun,powerBoostScaleHit,e1,e2;};
struct PilotV{float4 position [[position]];float3 eye,n;float2 uv;};
vertex PilotV np1160PilotVertex(uint id [[vertex_id]],const device float* data [[buffer(0)]],constant PilotU& u [[buffer(1)]]){
    const device float* p=data+id*12;
    float4 local=float4(p[0],p[1],p[2],1.f);
    return {u.mvp*local,(u.mv*local).xyz,normalize((u.mv*float4(p[3],p[4],p[5],0.f)).xyz),float2(p[10],p[11])};
}
inline float pbSat(float v){return clamp(v,0.f,1.f);}
inline float pbSq(float v){return v*v;}
inline float3 pbAces(float3 x){return clamp(x*(2.51f*x+.03f)/(x*(2.43f*x+.59f)+.14f),0.f,1.f);}
inline float3 pbAC(float3 n,float2 st,float3 detail,float3 P){
    float3 dx=dfdx(P),dy=-dfdy(P);
    float2 s=dfdx(st),u=-dfdy(st);
    float3 X=cross(dy,n),Y=cross(n,dx);
    float3 T=X*s.x+Y*u.x,B=X*s.y+Y*u.y;
    return normalize(n*detail.z+(detail.x*T+detail.y*B)*rsqrt(max(1.e-19f,max(dot(T,T),dot(B,B)))));
}
fragment float4 np1160PilotFragment(PilotV in [[stage_in]],constant PilotU& u [[buffer(1)]],
    texture2d<float> paint [[texture(0)]],texture2d<float> detailMap [[texture(1)]],texture2d<float> rock [[texture(2)]],texture2d<float> lava [[texture(3)]]){
    float3x3 R=float3x3(normalize(u.mv[0].xyz),normalize(u.mv[1].xyz),normalize(u.mv[2].xyz));
    float3 n=normalize(in.n),v=normalize(-in.eye),l=normalize(u.sun.xyz);
    float4 body=paint.sample(pbrAtlas,in.uv,bias(-.35f)),detail=detailMap.sample(pbrAtlas,in.uv,bias(-.27f));
    float3 base=body.rgb*mix(float3(.71f,.64f,.59f),float3(1),smoothstep(.13f,.91f,.92f));
    float neutral=1.f-smoothstep(.10f,.30f,max(base.r,max(base.g,base.b))-min(base.r,min(base.g,base.b)));
    float steel=neutral*smoothstep(.055f,.24f,max(base.r,max(base.g,base.b)));
    float metal=mix(detail.a,max(.64f,detail.a),steel*.78f),roughness=clamp(body.a,.22f,.86f);
    n=pbAC(n,in.uv,float3((detail.xy*2.f-1.f)*1.12f,1.f),in.eye);
    base=pow(max(base,float3(0)),float3(2.2f));
    float nl=pbSat(dot(n,l)),nv=pbSat(dot(n,v)),ao=pow(.92f,1.6f);
    float3 hv=normalize(v+l);
    float alpha=pbSq(roughness),D=pbSq(alpha)/(3.14159f*pbSq(1.f+pbSq(pbSat(dot(n,hv)))*(pbSq(alpha)-1.f)));
    float3 F0=mix(float3(.047f),base,metal),F=F0+(1.f-F0)*pow(1.f-pbSat(dot(v,hv)),5.f);
    float k=pbSq(roughness+1.f)*.125f;
    float3 spec=D*F/(4.f*mix(nv,1.f,k)*mix(nl,1.f,k)+.0001f);
    float3 sun=float3(1.f,.845f,.66f)*nl,lit=(base*(1.f-metal*.65f)+spec*2.7f)*sun*.72f;
    float3 refl=reflect(-v,n);float edge=pow(1.f-nv,4.f);
    float3 rr=transpose(R)*refl;
    float2 uv=float2(atan2(rr.x,rr.y)/6.283f+.5f,asin(clamp(rr.z,-1.f,1.f))/3.14159f+.5f);
    float3 ground=rock.sample(pbrAtlas,uv,level(max(2.5f,roughness*5.f))).rgb;
    float3 reflected=float3(.018f,.032f,.058f)+(1.f-smoothstep(-.43f,.15f,rr.z))*ground*float3(.7f,.44f,.28f);
    // GLSL pow(x,2) is undefined when x<0; use x*x for the same analytic square.
    float h=(rr.z+.12f)/(.11f+roughness*.18f);float horizonBand=exp(-h*h);
    reflected+=float3(.24f,.40f,.65f)*horizonBand*(.45f+.55f*pbSat(rr.y));
    float3 sky=float3(.079f,.12f,.17f)*(.5f+.5f*dot(n,R*float3(0,0,1)));
    lit+=ao*(base*(sky+float3(.082f,.045f,.03f))+reflected*(F0+.65f*edge));
    float glass=smoothstep(.014f,.066f,base.b-base.r+.042f)*(1.f-smoothstep(.05f,.24f,base.r));
    float3 horizon=lava.sample(pbrAtlas,uv,level(3.f)).rgb;
    lit+=glass*(.70f*horizon+float3(.16f,.23f,.33f)*exp(-abs(rr.z+.13f)*8.f))*(.36f+edge);
    lit+=float3(.52f,.28f,.12f)*pow(pbSat(dot(refl,normalize(float3(-.72f,.38f,-.22f)))),105.f)*.38f;
    float d=min(length(in.eye-u.e1.xyz),length(in.eye-u.e2.xyz))*u.powerBoostScaleHit.z;
    float power=u.powerBoostScaleHit.x,boost=u.powerBoostScaleHit.y;
    float3 em=float3(.17f,.61f,1.f)*(boost+.014f)*(exp(-d*5.f)*.12f+exp(-d*d*30.f)*2.f);
    float blue=pbSat(dot(n,normalize(R*float3(0,1,.04f))));
    lit+=float3(.024f,.27f,.68f)*power*(base*.61f+.28f*edge)*blue;
    lit+=float3(.7f,.44f,.2f)*pow(pbSat(dot(normalize(R*float3(-.25f,.78f,.26f)),refl)),65.f)*(.09f+edge);
    lit+=float3(.84f,.24f,.051f)*(.035f+.34f*boost)*max(0.f,dot(n,R*float3(0,0,-1)))*(base+.11f);
    lit+=float3(.4f,.13f,.025f)*pow(max(0.f,dot(refl,R*normalize(float3(.44f,.64f,-.42f)))),18.f)*.46f;
    return float4(pow(pbAces(max(float3(0),lit+em+u.powerBoostScaleHit.w*float3(.36f,.025f,.01f))*1.03f),float3(.4545f)),1.f);
}
// Source ShipEngineVisual1095 projects a depth-tested bounded quad for each
// actual nozzle, using the SolarFlare atmos.finish jet function.
struct PilotGlowU{float4x4 mv,projection;float4 engine0,engine1,scalePower;};
struct PilotGlowV{float4 position [[position]];float2 nozzle;float strength;};
vertex PilotGlowV np1160PilotGlowVertex(uint id [[vertex_id]],constant PilotGlowU& u [[buffer(0)]]){
    const float2 corners[6]={float2(-1,-1),float2(1,-1),float2(1,1),float2(-1,-1),float2(1,1),float2(-1,1)};
    float4 local=id<6?u.engine0:u.engine1;local.y-=.08f;local.w=1.f;
    float4 p=u.projection*u.mv*local;float2 q=corners[id%6]*2.65f;
    float2 delta=abs(float2(u.projection[0].x,u.projection[1].y))*u.scalePower.x*q;
    if(p.w<=.0001f || p.z<0.f || p.z>p.w)return {float4(2,2,2,1),q,0};
    p.xy+=delta;
    return {p,q,u.scalePower.y};
}
fragment float4 np1160PilotGlowFragment(PilotGlowV in [[stage_in]]){
    float2 d=in.nozzle;float r=length(d),edge=1.f-smoothstep(2.35f,2.65f,max(abs(d.x),abs(d.y)));
    float3 jet=float3(.115f,.443f,1.f)*(.46f*exp(-r*3.1f)+.33f*exp(-abs(d.y)*95.f-abs(d.x)*2.1f)+1.85f*exp(-r*r*22.f))+float3(.94f,1.f,1.f)*exp(-r*r*45.f)*2.f;
    return float4(in.strength*edge*jet,0);
}
#endif
