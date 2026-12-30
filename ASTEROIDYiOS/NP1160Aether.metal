#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
#include "NP1160BurrowCut.metalh"
#include "NP1160PortalCut.metalh"
#include "NP1160RelayLight.metalh"
struct AetherU{float4x4 view,projection,shadowProjection,model;float4 sun,rootProgress,settings;};
struct AetherV{float4 position [[position]];float3 bary,direction,normal,ray,eye;float4 shadow,data;float seed;};
float npAetherHash(float n){return fract(sin(n*127.14f)*43758.5453f);}
vertex AetherV np1160AetherVertex(uint id [[vertex_id]],const device float *data [[buffer(0)]],constant AetherU &u [[buffer(1)]],constant float4* filmPoses [[buffer(3)]]){
    const device float *v=data+id*9;
    float3 p=float3(v[0],v[1],v[2]),q=normalize(p);
    int kind=int(u.settings.y);float time=u.settings.x,seed=0;
    if(kind==0){
        float waves=sin(q.x*15.0f+q.y*5.0f)*sin(q.y*12.0f-q.z*7.0f);
        float ridges=pow(abs(sin(q.x*16.0f+q.y*11.0f)*cos(q.z*13.0f-q.y*10.0f)),3.0f);
        float noise=sin(q.x*19.0f+q.y*13.0f)*cos(q.z*17.0f+q.x*5.0f);
        float rippleA=sin(q.x*8.0f+q.y*5.5f-time*.58f)*cos(q.z*7.5f-q.x*2.6f+time*.31f);
        float rippleB=sin(q.y*10.5f+q.z*8.8f+time*.43f)*cos(q.x*6.4f-time*.24f);
        float waveOffset=rippleA*.0055f+rippleB*.0025f;
        float progress=u.rootProgress.w;
        float swell=smoothstep(.94f,1.0f,max(0.0f,dot(q,normalize(u.rootProgress.xyz))))*smoothstep(.02f,.22f,progress)*(1.0f-smoothstep(.54f,.72f,progress));
        p=q*(1.0f+waves*.023f+ridges*.025f+noise*.018f+waveOffset+swell*.14f);
    }else if(kind==1){
        float i=v[3],h=npAetherHash(i*2.31f+17.7f),h2=npAetherHash(i*7.19f+3.4f),h3=npAetherHash(i*5.78f+28.1f);
        float phase=6.2831853f*npAetherHash(i*.618f+2.4f);
        float angle=phase+time*(.055f+.045f*h2)*(h3>.77f?-1.0f:1.0f);
        float radius=1.59f+1.02f*h,tilt=(h3-.5f)*.85f;
        float3 center=float3(radius*cos(angle),sin(angle*1.3f+i*.65f)*.15f+sin(angle)*radius*sin(tilt)*.34f+(h2-.5f)*.22f,radius*sin(angle));
        float size=(.029f+.042f*h)*(h3>.91f?1.4f:1.0f),spin=time*(.10f+.21f*h)+i*.37f;
        float cs=cos(spin),sn=sin(spin);float3 rotated=float3(p.x*cs-p.z*sn,p.y,p.x*sn+p.z*cs);
        if(u.rootProgress.y>0.5f){float4 pos=filmPoses[int(i)];center=pos.xyz;size=pos.w;}
        p=center+rotated*size;seed=h;
    }
    float4 world=u.model*float4(p,1),eye=u.view*world;
    AetherV o;o.position=u.projection*eye;o.eye=eye.xyz;o.direction=q;o.normal=normalize((u.view*u.model*float4(q,0)).xyz);
    o.ray=normalize(-eye.xyz);o.bary=float3(v[7],v[8],1.0f-v[7]-v[8]);o.data=float4(v[3],v[4],v[5],v[6]);o.seed=seed;o.shadow=u.shadowProjection*world;return o;
}
float npAetherShadow(float4 projected,depth2d<float> map){
    constexpr sampler shadows(coord::normalized,address::clamp_to_edge,filter::linear,compare_func::less_equal);
    float3 ndc=projected.xyz/max(.0001f,projected.w);
    float2 uv=ndc.xy*float2(.5f,-.5f)+.5f;
    if(uv.x<=.003f||uv.x>=.997f||uv.y<=.003f||uv.y>=.997f||ndc.z<=0.f||ndc.z>=1.f)return 1.f;
    float z=ndc.z-.0016f,visibility=0.f;
    for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
        float w=float((x==0?2:1)*(y==0?2:1));
        visibility+=w*map.sample_compare(shadows,uv+float2(x,y)*(.00048828125f*2.4f),z);
    }
    return mix(.20f,1.f,visibility/16.f);
}
fragment float4 np1160AetherFragment(AetherV v [[stage_in]],constant AetherU &u [[buffer(1)]],depth2d<float> shadowMap [[texture(5)]],constant float4* relayLights [[buffer(11)]],constant float4* burrow [[buffer(12)]],constant float4* portal [[buffer(14)]]){
    int kind=int(u.settings.y),pass=int(u.settings.z);float time=u.settings.x,energy=u.settings.w;
    if(kind==0 && (np1160PortalCut(v.eye,portal)||burrowCut1078(v.eye,burrow)))discard_fragment();
    if(kind==2){float brightness=.38f+.36f*pow(max(0.0f,sin(v.data.a*24.0f-time*1.1f)),9.0f);return float4(v.data.rgb*(.43f+brightness*energy),.40f);}
    float edge=min(min(v.bary.x,v.bary.y),v.bary.z);
    float pixel=max(fwidth(edge),.0005f),line=1.0f-smoothstep(0.0f,pixel*1.5f+.006f,edge),aura=1.0f-smoothstep(0.0f,pixel*5.5f+.020f,edge);
    float3 cyan=float3(.20f,.95f,.94f),blue=float3(.32f,.50f,1.0f),q=v.direction;
    float3 wires=kind==1?mix(cyan,blue,v.seed):mix(blue,cyan,.48f+.38f*sin(q.y*9.0f+time*.37f));
    float visibility=kind==0?npAetherShadow(v.shadow,shadowMap):1.0f;
    float wireVisibility=mix(.34f,1.0f,visibility);
    // Fringe never consumes normal, Fresnel or flux; crystal solid
    // never consumes the terrain wave. Preserve every used equation.
    if(pass==1){float glow=(aura*.22f*energy+line*.10f)*wireVisibility;return float4(wires*glow,glow*.56f);}
    float3 radial=normalize(v.normal),V=normalize(v.ray),L=normalize(u.sun.xyz);
    float fres=pow(1.0f-max(0.0f,dot(radial,V)),2.4f);
    float flux;
    if(kind==1){flux=.48f+.26f*v.seed+fres*.50f;}
    else{
        float wave=sin(q.x*17.0f+q.y*11.0f+q.z*8.0f-time*1.6f+sin(q.z*13.0f));
        float current=pow(max(0.0f,wave),12.0f);
        float lattice=pow(max(0.0f,sin(q.x*27.0f+q.y*15.0f-time*.9f)*sin(q.y*29.0f-q.z*21.0f+time*.4f)),7.0f);
        flux=.43f+1.05f*current+.48f*lattice+fres*.80f;
    }
    float3 bed=kind==0?float3(.005f,.018f,.045f):float3(.013f,.035f,.060f);
    float soft=max(0.0f,dot(radial,L)),fill=max(0.0f,dot(radial,-L))*.36f;
    bed*=.17f+.83f*soft*visibility;
    if(kind==0)bed+=float3(.095f,.13f,.185f)*fill;
    if(kind==0 && u.rootProgress.w>=0.f){
        // Exact approved NP1030 layered plasma + NP1101 film mode 3.
        float3 f=cross(dfdx(v.eye),dfdy(v.eye));f*=rsqrt(max(dot(f,f),1.e-12f));
        if(dot(f,radial)<0.0f)f=-f;
        float3 N=normalize(mix(radial,f,.85f)),H=normalize(L+V+float3(1.e-8f));
        float nl=max(0.0f,dot(N,L)),nv=clamp(dot(N,V),0.0f,1.0f),grazing=pow(1.0f-nv,2.4f),lit=nl*visibility;
        float3 p=normalize(q);
        float phase=dot(p,float3(6.6f,10.8f,-5.7f))+1.25f*sin(dot(p,float3(8.7f,-3.3f,5.1f)))-time*.68f;
        float band=pow(.5f+.5f*sin(phase),5.0f),core=pow(.5f+.5f*sin(phase),24.0f);
        float phase2=dot(p,float3(-12.2f,6.1f,9.3f))+1.1f*sin(p.y*11.7f+p.z*4.4f)+time*.43f;
        float filament=pow(.5f+.5f*sin(phase2),15.0f);
        float phase3=dot(p,float3(4.3f,-9.6f,7.4f))+1.6f*sin(dot(p,float3(-7.2f,5.4f,3.1f))+time*.31f)-time*.23f;
        float under=pow(.5f+.5f*sin(phase3),4.0f),underCore=pow(.5f+.5f*sin(phase3+1.2f*sin(phase2)),11.0f);
        float inner=1.0f-line,wireNear=exp(-edge*38.0f),wireFar=exp(-edge*10.5f)*inner,bevel=exp(-edge*24.0f)*inner,trench=exp(-edge*78.0f)*inner;
        float panel=smoothstep(.018f,.11f,edge),variation=.82f+.18f*sin(dot(p,float3(29,47,41))+1.4f);
        float3 ink=float3(.010f,.026f,.066f),glass=float3(.024f,.11f,.22f),deep=float3(.038f,.20f,.53f),teal=float3(.06f,.68f,.85f),hot=float3(.35f,.96f,1.0f);
        float spec=pow(max(0.0f,dot(N,H)),24.0f)*lit,broad=pow(max(0.0f,dot(N,H)),5.0f)*lit;
        float3 local=ink+glass*(.24f+1.18f*lit+1.15f*grazing)*variation;
        local+=float3(.12f,.29f,.45f)*(.58f*broad+1.52f*spec);
        local+=mix(float3(.015f,.05f,.10f),deep,.45f+.35f*under)*energy*(.22f+.38f*under+.18f*grazing)*inner;
        local+=mix(deep,teal,.35f+.35f*sin(phase2*.47f))*energy*(.16f+.82f*band+.34f*filament)*(.45f+.55f*panel);
        local+=mix(float3(.05f,.20f,.65f),hot,core)*energy*(.26f*core+.25f*filament*band+.16f*underCore)*panel;
        local+=mix(deep,teal,.52f)*wireFar*(.22f+.60f*band+.34f*filament+.22f*grazing)*energy*wireVisibility;
        local+=hot*wireNear*(.06f+.24f*core+.12f*underCore)*energy*wireVisibility;
        local=mix(local,ink*.82f,trench*.26f);
        local+=mix(deep,teal,.46f)*bevel*(.28f+.52f*band+.24f*grazing)*energy*wireVisibility;
        local+=hot*trench*(.10f+.34f*core+.14f*filament)*energy*wireVisibility;
        local=local*(.66f+.54f*lit)+float3(.72f,.48f,.21f)*pow(max(0.0f,dot(N,H)),36.0f)*lit*.72f;
        local+=float3(.025f,.25f,.37f)*wireNear*band*energy*.65f;
        local=local/(float3(1)+.48f*local);bed=mix(bed,local,inner);
    }
    float3 base=bed+wires*line*flux*(.54f+.34f*energy)*wireVisibility+cyan*fres*(.08f+.20f*energy);
    if(kind==0)base+=blue*pow(max(0.0f,sin(q.x*14.0f+q.y*11.0f+time*.26f)),18.0f)*.07f;
    return float4(kind==0?burrowShade1080(v.eye,base+np1160RelayLight(relayLights,v.eye,radial,max(base,float3(.09f))),burrow):base,1);
}
// CombatCrystal674 uses exactly the 66 orbit meshes, with actual actor
// stamp and radial normals. The orbit-only shader never moves a combat rock.
vertex AetherV np1160CombatCrystalVertex(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *data [[buffer(0)]],constant AetherU &u [[buffer(1)]],const device float4x4 *world [[buffer(2)]]){
    const device float *v=data+id*9;float3 p=float3(v[0],v[1],v[2]),q=normalize(p);
    float4x4 mv=u.view*world[instance];float4 eye=mv*float4(p,1);
    AetherV o;o.position=u.projection*eye;o.eye=eye.xyz;o.direction=q;o.normal=normalize((mv*float4(q,0)).xyz);o.ray=normalize(-eye.xyz);
    o.bary=float3(v[7],v[8],1.0f-v[7]-v[8]);o.shadow=float4(0);o.data=float4(0);o.seed=u.settings.y;return o;
}
fragment float4 np1160CombatCrystalFragment(AetherV v [[stage_in]],constant AetherU &u [[buffer(1)]]){
    float edge=min(min(v.bary.x,v.bary.y),v.bary.z),pixel=max(fwidth(edge),.0005f);
    float line=1.0f-smoothstep(0.0f,pixel*1.5f+.006f,edge),aura=1.0f-smoothstep(0.0f,pixel*5.5f+.020f,edge);
    float3 cyan=float3(.20f,.95f,.94f),blue=float3(.32f,.50f,1.0f);float h=npAetherHash(v.seed*2.31f+17.7f);
    float3 wires=mix(cyan,blue,h);
    if(u.settings.z>.5f){float glow=aura*.22f*u.settings.w+line*.10f;return float4(wires*glow,glow*.56f);}
    float fres=pow(1.0f-max(0.0f,dot(normalize(v.normal),normalize(v.ray))),2.4f);
    float soft=clamp(.48f+.52f*dot(normalize(v.normal),normalize(float3(-.4f,.7f,1))),.10f,1.0f);
    float3 bed=float3(.013f,.035f,.060f)*(.48f+.52f*soft);
    float flux=.48f+.26f*h+fres*.50f;
    return float4(bed+wires*line*flux*(.54f+.34f*u.settings.w)+cyan*fres*(.08f+.20f*u.settings.w),1);
}
vertex float4 np1160CombatCrystalShadow(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *v [[buffer(0)]],constant float4x4 &vp [[buffer(1)]],const device float4x4 *world [[buffer(2)]]){
    const device float *p=v+id*9;return vp*world[instance]*float4(p[0],p[1],p[2],1.0f);
}
#endif

