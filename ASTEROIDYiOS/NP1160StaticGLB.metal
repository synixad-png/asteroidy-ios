#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
#include "NP1160Searchlights.metalh"
#include "NP1160BurrowCut.metalh"
#include "NP1160PortalCut.metalh"
#include "NP1160RelayLight.metalh"
#include "NP1160MorphVertex.metalh"
#include "NP1160PlanetFilm.metalh"

// H55Renderer CreatePrimitive stride 8 floats. Scene GLB node transforms
// remain distinct from the authoritative NP1160 actor matrix.
struct StaticFrame {
    float4x4 view,projection,node,nodeNormal,shadowViewProjection;
    float4 sunEye,centerRadius,settings,flags,morph0,morph1,walker,materialControls,materialEnv;
};
struct StaticMaterial {
    float4 color,emission,parameters,coatPolish;
    float4 maps0,maps1;
};
struct StaticVarying {
    float4 position [[position]];
    float3 eye,normal;
    float4 shadowPosition;
    float2 uv;
    float3 localPosition,nodeOrigin;
    float localNormalZ;
};
vertex StaticVarying np1160StaticVertex(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *vertices [[buffer(0)]],
    constant StaticFrame &f [[buffer(1)]],const device float4x4 *world [[buffer(2)]],const device float *delta [[buffer(4)]],constant float* curve [[buffer(5)]]) {
    const device float *v=vertices+id*8;
    float4x4 model=world[instance];
    float3 p=float3(v[0],v[1],v[2]),n=float3(v[3],v[4],v[5]);
    np1160Morph(id,f.morph0,f.morph1,delta,p,n);
    // Exact original Walker v634 shared Hermite spine. Body sections are
    // deformed continuously, legs retain their independent native IK matrices.
    if(f.walker.x>0.5f){
        float x=p.x;int interval=0;
        for(int i=0;i<8;i++)if(x>=curve[i*4])interval=i;
        constant float *a=curve+interval*4,*b=a+4;
        constant float *ta=curve+36+interval*3,*tb=ta+3;
        float3 ca=float3(a[1],a[2],a[3]),cb=float3(b[1],b[2],b[3]);
        float3 da=float3(ta[0],ta[1],ta[2]),db=float3(tb[0],tb[1],tb[2]);
        float h=max(.001f,b[0]-a[0]),s=clamp((x-a[0])/h,0.f,1.f),s2=s*s,s3=s2*s;
        float3 center=(2.f*s3-3.f*s2+1.f)*ca+(s3-2.f*s2+s)*h*da+(-2.f*s3+3.f*s2)*cb+(s3-s2)*h*db;
        float3 der=((6.f*s2-6.f*s)/h)*ca+(3.f*s2-4.f*s+1.f)*da+((-6.f*s2+6.f*s)/h)*cb+(3.f*s2-2.f*s)*db;
        float3 axisX=normalize(der+float3(.00001f,0,0));
        float3 axisZ=normalize(cross(axisX,float3(0,1,0))),axisY=normalize(cross(axisZ,axisX));
        if(x<a[0])center+=(x-a[0])*axisX;
        if(x>b[0])center+=(x-b[0])*axisX;
        p=center+axisY*p.y+axisZ*p.z;
        n=normalize(axisX*n.x+axisY*n.y+axisZ*n.z);
    }
    float4 worldPosition=model*f.node*float4(p,1.0f);
    float4 eye=f.view*worldPosition;
    StaticVarying o;
    o.position=f.projection*eye;
    o.eye=eye.xyz;
    o.shadowPosition=f.shadowViewProjection*worldPosition;
    o.normal=normalize((f.view*model*f.nodeNormal*float4(n,0.0f)).xyz);
    o.uv=float2(v[6],v[7]);
    o.localPosition=p;o.localNormalZ=n.z;o.nodeOrigin=(f.view*model*f.node*float4(0,0,0,1)).xyz;
    return o;
}
fragment float4 np1160StaticFragment(StaticVarying in [[stage_in]],bool front [[front_facing]],
    constant StaticFrame &f [[buffer(1)]],constant StaticMaterial &m [[buffer(3)]],
    texture2d<float> tBase [[texture(0)]],texture2d<float> tOrm [[texture(1)]],
    texture2d<float> tNormal [[texture(2)]],texture2d<float> tAO [[texture(3)]],
    texture2d<float> tEmission [[texture(4)]],depth2d<float> shadowMap [[texture(5)]],
    texture2d<float> panorama [[texture(6)]],texturecube<float> mirrorCube [[texture(7)]],texture2d<float> mirrorObjects [[texture(8)]],
    texture2d<float> cargoEnvironment [[texture(9)]],texture2d<float> cargoBrdf [[texture(10)]],constant float4* relayLights [[buffer(11)]],constant float4* burrow [[buffer(12)]],constant float4* searchlights [[buffer(13)]],constant float4* portal [[buffer(14)]]) {
    if(np1160PortalCut(in.eye,portal)||burrowCut1078(in.eye,burrow))discard_fragment();
    const int planet=int(f.flags.w);
    if(planet==3 && f.settings.z>0.5f)
        {float4 c=np1160MirrorFilm(in.eye,in.normal,in.localPosition,in.uv,f.view,f.sunEye.xyz,m.maps1.y>.5f,mirrorCube,mirrorObjects,f.settings.z>1.5f,in.position.xy);c.rgb+=np1160RelayLight(relayLights,in.eye,in.normal,float3(.16f));c.rgb=burrowShade1080(in.eye,c.rgb,burrow);return c;}

    // PC H55Renderer: staticItemMode and planetMode463, solar branch.
    // The maps are linear texture reads with explicit sRGB power, as in PC.
    constexpr sampler tex(address::repeat,filter::linear,mip_filter::linear);
    float4 sampleColor=m.maps0.x>0.5f?tBase.sample(tex,in.uv):float4(1);
    float4 base=float4(m.color.rgb*pow(max(sampleColor.rgb,0.0f),float3(2.2f)),m.color.a*sampleColor.a);
    float3 albedo=base.rgb;
    float3 orm=m.maps0.y>0.5f?tOrm.sample(tex,in.uv).rgb:float3(1);
    float polish=clamp(m.coatPolish.z,0.0f,1.0f);
    float metal0=clamp(m.parameters.x*orm.b,0.0f,1.0f);
    float metallic=mix(metal0,max(0.93f,metal0),polish);
    float rough0=clamp(m.parameters.y*orm.g,f.flags.y>0.5f?0.032f:0.08f,1.0f);
    float rough=mix(rough0,max(0.055f,rough0*0.13f),polish);
    float chroma=max(sampleColor.r,max(sampleColor.g,sampleColor.b))-min(sampleColor.r,min(sampleColor.g,sampleColor.b));
    float steel=1.0f-smoothstep(.09f,.31f,chroma);
    if(planet==8){metallic=mix(metallic,max(.82f,metallic),steel);rough=mix(rough,clamp(.28f+.25f*rough,.29f,.55f),steel*.82f);}
    float3 N=normalize(in.normal);if(!front)N=-N;
    if(m.maps0.z>0.5f) {
        float3 t=normalize(-dfdx(in.eye)*dfdy(in.uv).y+dfdy(in.eye)*dfdx(in.uv).y);
        t=normalize(t-N*dot(t,N));
        float3 b=normalize(cross(N,t));
        float3 n=tNormal.sample(tex,in.uv).rgb*2.0f-1.0f;
        N=normalize(float3x3(t,b,N)*float3(n.xy*m.parameters.z,n.z));
    }
    float3 V=normalize(-in.eye),F0=mix(float3(0.04f),albedo,metallic);
    float ao=m.maps0.w>0.5f?mix(1.0f,tAO.sample(tex,in.uv).r,m.parameters.w):1.0f;
    float3 emission=m.emission.rgb*(m.maps1.x>0.5f?pow(tEmission.sample(tex,in.uv).rgb,float3(2.2f)):float3(1));
    // NewHomeRocks.NewHomeRockLavaShader: original UV-space travel.
    if(f.flags.x>0.5f&&m.maps1.x>0.5f) {
        float phase=fmod(max(f.settings.w,0.0f),12.0f)*0.5235987756f;
        float bend=sin(6.28318530718f*(2.0f*in.uv.x+in.uv.y));
        float flow=0.5f+0.5f*sin(6.28318530718f*(5.0f*in.uv.x+3.0f*in.uv.y)+1.4f*bend-3.0f*phase);
        float ripple=0.5f+0.5f*sin(6.28318530718f*(3.0f*in.uv.x-5.0f*in.uv.y)-bend+2.0f*phase);
        emission*=0.32f+2.45f*flow*flow+0.65f*ripple;
    }
    // H55Planet environment: PC source default controls 38/65/65/20/40.
    float coat=clamp(m.coatPolish.x,0.0f,1.0f),coatR=clamp(m.coatPolish.y,0.02f,1.0f);
    float3 Re=reflect(-V,N);
    float nv=clamp(dot(N,V),0.0f,1.0f),planetRough=clamp(rough+f.materialControls.w*0.35f,0.05f,1.0f);
    float cr=max(0.045f,planetRough*0.7f+coatR*0.3f);
    float strip1=exp(-pow((Re.y-0.65f)/cr,2.0f)),strip2=exp(-pow((Re.x+0.44f)/(cr*0.85f),2.0f));
    float rim=pow(1.0f-nv,4.0f),lines=pow(max(0.0f,dot(Re,normalize(float3(0.43f,0.27f,0.86f)))),max(12.0f,110.0f*(1.0f-rough)));
    float3 studio=float3(.028f,.032f,.043f)+float3(1.55f,1.63f,1.79f)*strip1+
        float3(1.10f,1.17f,1.28f)*strip2+float3(1.65f,1.72f,1.87f)*lines;
    float3 metalF=F0+(1.0f-F0)*pow(1.0f-nv,5.0f);
    float3 environment=studio*metalF*(0.3f+0.7f*metallic)*(1.0f-rough*0.72f);
    float3 coatSpec=studio*(0.04f+0.96f*rim)*coat*(1.0f-coatR*0.65f)*0.75f;
    float3 baseLit=albedo*(0.018f+0.052f*f.materialControls.x)*ao+emission;
    float3 mirror=(environment*0.62f+coatSpec*0.30f)*ao*f.materialControls.y*(0.20f+0.80f*f.materialEnv.x);
    const float fr=f.materialControls.y,env=f.materialEnv.x;
    float waveFilm=0.0f,armorFilm=0.0f,silverFilm=0.0f;
    float3 edgeLight=float3(0);
    float3 sun=normalize(f.sunEye.xyz);
    float phase=fmod(max(f.settings.w,0.0f),12.0f)*.5235987756f;
    // MissionFilm.cs approved BOREAS silver reflection, local to actual world surface.
    if(planet==2 && f.walker.y<.5f){
        float axis=dot(normalize(in.eye-f.centerRadius.xyz),sun);
        waveFilm=.5f+.5f*sin(axis*22.0f+phase);
        mirror*=1.0f+fr*(.65f+1.55f*waveFilm);
        float rimFilm=pow(1.0f-nv,3.0f),aligned=dot(Re,sun);
        float soft=pow(max(0.0f,aligned),4.0f),sharp=pow(max(0.0f,aligned),36.0f);
        float flow=.5f+.5f*sin(axis*13.0f+2.2f*sin(axis*7.0f-phase)+phase);
        float3 silver=float3(.48f,.62f,.79f)*(soft*.85f+rimFilm*.48f)+float3(1,.92f,.76f)*sharp*1.65f;
        float control=fr*env*metallic*ao;
        mirror=mirror*(1.0f+control*(1.9f+1.1f*flow))+silver*control*(.7f+.3f*flow);
    }
    const float rawMetal=m.parameters.x,rawRough=m.parameters.y;
    float sourceEmission=max(m.emission.r,max(m.emission.g,m.emission.b));
    if(planet==7){
        armorFilm=smoothstep(.50f,.64f,rawMetal)*(1.0f-smoothstep(.80f,.90f,rawMetal))*(1.0f-smoothstep(.035f,.12f,sourceEmission));
        float edge=1.0f-nv,fres=pow(edge,3.0f);
        if(armorFilm>0.0f){
            float3 R=normalize(Re);float grade=clamp(dot(albedo,float3(.2126f,.7152f,.0722f)),0.0f,1.0f);
            float soft=pow(.5f+.5f*dot(R,normalize(float3(-.44f,.68f,.58f))),5.0f);
            float strip=exp(-pow((R.y-.35f)/.29f,2.0f));
            float glint=pow(max(0.0f,dot(R,normalize(float3(.71f,.21f,.67f)))),28.0f);
            float3 tint=mix(float3(.13f,.21f,.27f),float3(.20f,.46f,.49f),smoothstep(0.0f,.30f,grade));
            float3 reflected=tint*(.20f+1.5f*soft+.80f*strip)+float3(.70f,.81f,.89f)*glint;
            float response=fr*(.25f+.75f*env);
            mirror+=armorFilm*ao*response*(reflected*(.68f+.72f*fres)+float3(.07f,.20f,.25f)*fres)*.48f;
            baseLit+=armorFilm*ao*albedo*(.025f+.055f*edge);
        }
        float3 offset=in.nodeOrigin-f.centerRadius.xyz;
        float radius=length(offset)/max(f.centerRadius.w,.001f);
        float tile=smoothstep(.72f,.86f,radius),opening=smoothstep(.921f,.982f,radius)*tile;
        float side=tile*(1.0f-smoothstep(.72f,.98f,abs(in.localNormalZ)));
        float bevel=tile*smoothstep(.16f,.42f,in.localNormalZ)*(1.0f-smoothstep(.87f,.98f,in.localNormalZ));
        float grainCoord=in.uv.x*355.0f+in.uv.y*19.0f;
        float grain=sin(grainCoord)*max(0.0f,1.0f-fwidth(grainCoord)*.65f);
        float grainMask=tile*(1.0f-side)*armorFilm;
        mirror*=1.0f+grainMask*.12f*grain;baseLit*=1.0f+grainMask*.06f*grain;
        float3 L=normalize(sun+float3(.00001f)),H=normalize(L+V+float3(.00001f));
        float spec=pow(max(0.0f,dot(N,H)),40.0f)*max(0.0f,dot(N,L));
        mirror+=float3(.34f,.48f,.56f)*bevel*(.025f+1.15f*spec);
        float3 radial=normalize(offset+float3(.00001f));
        float facingCore=.24f+.76f*max(0.0f,dot(N,-radial));
        float seam=in.uv.x*82.0f+in.uv.y*63.0f;
        float pulse=pow(.5f+.5f*sin(f.settings.w*9.0f+dot(radial,float3(21,37,13))),13.0f);
        float filament=pow(.5f+.5f*sin(seam+2.2f*sin(in.uv.y*49.0f-f.settings.w*4.0f)),12.0f);
        filament*=max(0.0f,1.0f-fwidth(seam)*.35f);
        edgeLight=float3(1,.22f,.025f)*side*opening*(.08f+facingCore*.42f)+float3(1,.48f,.06f)*side*opening*filament*pulse*.55f;
    }
    if(planet==4 && f.walker.w<.5f){
        silverFilm=(1.0f-smoothstep(.01f,.20f,sourceEmission))*(1.0f-smoothstep(.05f,.25f,rawMetal))*smoothstep(.75f,.95f,rawRough);
        float3 direction=normalize(Re);float fres=pow(1.0f-nv,3.0f);
        float material=clamp(dot(albedo,float3(.2126f,.7152f,.0722f)),0.0f,1.0f);
        float ribbon=pow(.5f+.5f*dot(direction,normalize(float3(-.25f,.78f,.57f))),5.0f);
        float ribbon2=pow(.5f+.5f*dot(direction,normalize(float3(.81f,-.32f,.48f))),12.0f);
        float sheen=pow(max(0.0f,dot(direction,normalize(float3(-.62f,-.48f,.61f)))),22.0f);
        float3 radiance=float3(.045f,.065f,.11f)+float3(.32f,.43f,.70f)*ribbon+float3(.70f,.40f,.77f)*ribbon2+float3(1.05f,1.12f,1.25f)*sheen;
        float3 silver=(.24f+.76f*material)*(radiance*(.64f+.65f*fres)+float3(.10f,.12f,.17f)*fres);
        mirror+=silverFilm*silver*(.32f+.68f*fr)*(.50f+.50f*env)*2.8f;
    }
    // NP1101: the identical panorama used for the real foreground sky,
    // reflected in authored materials. Only the exact qualifying surfaces.
    float armor1101=smoothstep(.35f,.55f,rawMetal)*(1.0f-smoothstep(.85f,.96f,rawMetal))*(1.0f-smoothstep(.04f,.18f,sourceEmission));
    if((planet==2 && f.walker.y<.5f) || (planet==7 && armor1101>0.0f) || (planet==4 && f.walker.w<.5f)){
        float edge=pow(1.0f-nv,3.0f);
        float3 reflected=np1160PanoramaReflection(Re,planet==4?3.5f:mix(.7f,3.8f,rough),f.view,f.settings.w,panorama);
        float opt=fr*(.25f+.75f*env);
        if(planet==2)mirror=mirror*.67f+reflected*metalF*opt*(1.9f+1.6f*edge);
        else if(planet==7)mirror+=armor1101*reflected*mix(float3(.20f,.33f,.41f),float3(.52f,.75f,.86f),edge)*opt*2.7f;
        else {
            float silver=(1.0f-smoothstep(.015f,.20f,sourceEmission))*(1.0f-smoothstep(.05f,.25f,rawMetal))*smoothstep(.70f,.95f,rawRough);
            float day=smoothstep(-.40f,.75f,dot(normalize(in.eye-f.centerRadius.xyz),sun));
            mirror=mirror*(1.0f-.60f*silver)+silver*reflected*opt*(4.4f+3.0f*edge);
            mirror*=mix(1.0f,.52f+1.4f*day,silver);
            baseLit=mix(baseLit,max(baseLit-emission,float3(0))*(.62f+1.0f*day)+emission,silver);
        }
    }
    float3 lit=baseLit+mirror+pow(max(albedo,0.0f),float3(0.82f))*f.settings.x*(planet==8 ? .86f:1.0f);
    lit=max(float3(0),(lit-0.15f)*(0.65f+f.materialControls.z*1.15f)+0.15f);
    if(f.walker.z>.5f){
        // Original non-solar H55 planetMode463/staticItemMode (default six
        // source eye-space lamps), active only inside v909 tunnel.
        float3 total=float3(0);float ndv=max(dot(N,V),.001f);
        float a=max(.0064f,rough*rough),a2=a*a,k=(rough+1.f)*(rough+1.f)/8.f;
        for(int i=0;i<6;i++){
            float3 lp=float3(i==0?640.f:640.f+(i%2==0?-140.f:180.f),i==0?80.f:390.f,i==0?470.f:220.f);
            float gain=i==0?2.3f:.48f;float3 lc=float3(gain,gain*.97f,gain*1.04f);
            float3 ld=lp-in.eye;float dist=length(ld);
            float attenuation=1.f/(1.f+.023f*dist+.011f*dist*dist);
            attenuation*=clamp((10000.f-dist)/2500.f,0.f,1.f);
            float3 L=ld/max(dist,.0001f),H=normalize(V+L);
            float ndl=max(dot(N,L),0.f),nh=max(dot(N,H),0.f),vh=max(dot(V,H),0.f);
            float den=nh*nh*(a2-1.f)+1.f,D=a2/(3.14159f*den*den+.0001f);
            float G=(ndv/(ndv*(1.f-k)+k))*(ndl/(ndl*(1.f-k)+k));
            float q=1.f-vh,q2=q*q;float3 F=F0+(1.f-F0)*(q2*q2*q);
            float3 spec=D*G*F/(4.f*ndv*ndl+.001f),diff=(1.f-F)*(1.f-metallic)*albedo/3.14159f;
            total+=(diff+spec)*ndl*lc*attenuation;
        }
        float3 local=(albedo*(.018f+.052f*f.materialControls.x)+total*(.12f+.25f*f.materialControls.x))*ao+emission+mirror+pow(max(albedo,0.f),float3(.82f))*f.settings.x;
        local=max(float3(0),(local-.15f)*(.65f+f.materialControls.z*1.15f)+.15f);
        local=local/(local+float3(1));
        return float4(pow(max(local,0.f),float3(1.f/2.2f)),base.a);
    }
    // Source v720/v721/v729 actual sun, opposite fill and planet occlusion.
    // PC H55 directional depth visibility, same 9 weighted comparisons.
    float3 halfway=normalize(V+sun);
    float noL=max(0.0f,dot(N,sun)),noH=max(0.0f,dot(N,halfway));
    float high=pow(noH,mix(96.0f,7.0f,rough)),mask=1.0f;
    float3 toCenter=f.centerRadius.xyz-in.eye;
    float ahead=dot(toCenter,sun),dist=length(toCenter),radius=f.centerRadius.w;
    if(ahead>0.0f&&dist>radius+1.0f) mask=smoothstep(radius*0.998f,radius*1.03f,length(toCenter-sun*ahead));
    if(dist<=radius+1.0f) mask=smoothstep(-0.06f,0.07f,dot(-normalize(toCenter),sun));
    constexpr sampler shadows(coord::normalized,address::clamp_to_edge,filter::linear,compare_func::less_equal);
    float3 ndc=in.shadowPosition.xyz/max(.0001f,in.shadowPosition.w);
    float2 uv=ndc.xy*float2(.5f,-.5f)+.5f;
    if(uv.x>.003f&&uv.x<.997f&&uv.y>.003f&&uv.y<.997f&&ndc.z>0.f&&ndc.z<1.f){
        float depth=ndc.z-(.0012f+.0012f*(1.f-noL)),visibility=0.f;
        const float spacing=.00048828125f*2.4f;
        for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
            float weight=float((x==0?2:1)*(y==0?2:1));
            visibility+=weight*shadowMap.sample_compare(shadows,uv+float2(x,y)*spacing,depth);
        }
        mask*=mix(.22f,1.f,visibility/16.f);
    }
    float hemisphere=smoothstep(-0.15f,0.18f,dot(normalize(in.eye-f.centerRadius.xyz),sun));
    float solar=hemisphere*mask;float3 reference=lit;
    float nightFloor=planet!=0?.48f:.50f;
    lit=reference*(nightFloor+(1.0f-nightFloor)*solar);
    float3 directDiffuse=albedo*(1.0f-metallic)*noL*.52f;
    float3 directSpec=F0*high*noL*(1.6f-rough*.55f);
    if(planet==2 && f.walker.y<.5f){
        float liquidR=clamp(rough*(.78f+.22f*waveFilm),.055f,1.0f);
        float glint=pow(noH,mix(150.0f,9.0f,liquidR));
        float edge=1.0f-nv,edge2=edge*edge;
        float3 fresnel=F0+(1.0f-F0)*edge2*edge2*edge;
        directSpec+=fresnel*glint*noL*metallic*fr*2.35f;
        directSpec+=fresnel*noL*metallic*fr*(2.5f*pow(noH,12.0f)+3.4f*pow(noH,65.0f));
    }
    if(planet==7&&armorFilm>0.0f){
        float grade=clamp(dot(albedo,float3(.2126f,.7152f,.0722f)),0.0f,1.0f);
        float3 tint=mix(float3(.18f,.27f,.34f),float3(.32f,.68f,.70f),smoothstep(0.0f,.35f,grade));
        directSpec+=tint*(.20f*pow(noH,5.0f)+1.20f*pow(noH,42.0f))*noL*armorFilm*fr;
        directDiffuse+=tint*(.045f+.08f*grade)*noL*armorFilm;
    }
    if(planet==4&&silverFilm>0.0f){
        float grade=clamp(dot(albedo,float3(.2126f,.7152f,.0722f)),0.0f,1.0f);
        float3 silverF=mix(float3(.28f,.35f,.48f),float3(.78f,.86f,.96f),grade);
        directSpec+=silverF*(1.9f*pow(noH,5.0f)+5.0f*pow(noH,38.0f))*noL*silverFilm*fr;
        directDiffuse+=silverF*(.65f+.65f*grade)*noL*silverFilm;
    }
    lit+=(directDiffuse+directSpec)*mask*float3(1,.94f,.85f);
    float opposing=max(0.0f,dot(N,-sun)),fillSpec=pow(max(0.0f,dot(N,normalize(V-sun))),mix(96.0f,7.0f,rough));
    lit+=(albedo*(1.0f-metallic)*opposing*0.82f+metallic*(reference*0.78f+albedo*0.22f)*opposing+
          F0*fillSpec*opposing*0.20f)*f.settings.y*float3(.86f,.94f,1);
    if(planet==8){
        // Original NP755 RGBM split-sum GGX, six authored roughness bands.
        constexpr sampler hdr(s_address::repeat,t_address::clamp_to_edge,filter::linear);
        constexpr sampler brdf(address::clamp_to_edge,filter::linear);
        float3 up=normalize(in.eye-f.centerRadius.xyz),tangent=sun-up*dot(sun,up);
        if(dot(tangent,tangent)<.003f)tangent=float3(up.z,0,-up.x);
        float3 east=normalize(tangent),north=normalize(cross(up,east));
        float3 ne=float3(dot(N,east),dot(N,up),dot(N,north)),re=float3(dot(Re,east),dot(Re,up),dot(Re,north));
        float2 uv=float2(fract(atan2(re.z,re.x)/6.28318530718f+.5f),acos(clamp(re.y,-1.f,1.f))/3.14159265359f);
        float lod=clamp(rough*5.f,0.f,4.999f),lo=floor(lod),hi=min(5.f,lo+1.f);
        float4 h0=cargoEnvironment.sample(hdr,float2(uv.x,(uv.y*127.f+.5f+lo*128.f)/768.f)),
               h1=cargoEnvironment.sample(hdr,float2(uv.x,(uv.y*127.f+.5f+hi*128.f)/768.f));
        float3 prefiltered=mix(h0.rgb*h0.a,h1.rgb*h1.a,fract(lod))*4.f;
        float2 lut=cargoBrdf.sample(brdf,float2(clamp(nv,.005f,.995f),clamp(rough,.005f,.995f))).rg;
        float3 fsteel=mix(F0,mix(F0,float3(.30f,.32f,.35f),.37f),steel);
        float3 specular=prefiltered*(fsteel*lut.x+lut.y);
        float2 irradianceUV=float2(fract(atan2(ne.z,ne.x)/6.28318530718f+.5f),(acos(clamp(ne.y,-1.f,1.f))/3.14159265359f*127.f+.5f+5.f*128.f)/768.f);
        float4 ir=cargoEnvironment.sample(hdr,irradianceUV);
        float3 ambient=ir.rgb*ir.a*4.f*albedo*(1.f-metallic)*.24f;
        float width=max(.08f,.105f+rough*.21f);
        float sa=exp(-pow((re.y-.65f)/width,2.f))*smoothstep(-.3f,.15f,re.x);
        float sb=exp(-pow((re.z+.54f)/(width*.72f),2.f))*smoothstep(-.45f,.20f,re.x);
        float sc=pow(max(0.f,dot(re,normalize(float3(.52f,.64f,.57f)))),mix(42.f,10.f,rough));
        float3 studio=float3(3.f,2.85f,2.63f)*sa+float3(.70f,1.36f,2.02f)*sb+float3(1.80f,1.77f,1.58f)*sc;
        float3 fresnel=fsteel+(1.f-fsteel)*pow(1.f-nv,5.f);
        float3 shaped=studio*fresnel*(1.f-rough*.60f)*steel*metallic*1.85f;
        lit=lit*.73f+(specular*1.25f+ambient+shaped)*ao;
    }
    lit+=emission*(1.0f-solar)*0.30f;
    if(f.flags.z>0.5f){lit*=0.30f;lit+=np1160SearchlightRadiance(searchlights,in.eye,N,V,max(albedo,float3(.13f)));}
    if(planet==7){
        bool hot=abs(rawMetal-.10f)<.005f&&m.emission.g>.8f&&m.emission.b>1.0f;
        if(hot){
            float texHeat=dot(sampleColor.rgb,float3(.2126f,.7152f,.0722f));
            float flow=.5f+.5f*sin(in.uv.x*75.3982237f+2.2f*sin(in.uv.y*39.0f-f.settings.w*.85f)+f.settings.w*1.6f);
            float heat=clamp(.17f+.62f*texHeat+.21f*flow,0.0f,1.0f);
            float3 thermal=mix(float3(.64f,.035f,.002f),float3(3.5f,1.05f,.095f),smoothstep(.15f,.78f,heat));
            lit=thermal*(.82f+.45f*heat);
        }else{
            float dark=smoothstep(.35f,.52f,rawMetal)*(1.0f-smoothstep(.82f,.92f,rawMetal))*(1.0f-smoothstep(.06f,.22f,sourceEmission));
            lit*=mix(1.0f,.34f,dark);lit+=edgeLight;
        }
    }
    if(planet==2||planet==3||planet==4||planet==7)lit+=np1160RelayLight(relayLights,in.eye,N,max(albedo,float3(.09f)));
    if(planet==2 && f.walker.y<.5f){
        float3 legacy=lit/(lit+float3(1));
        float y=max(0.0f,dot(lit,float3(.2126f,.7152f,.0722f))),x=y*.90f;
        float shoulder=clamp(x*(2.51f*x+.03f)/(x*(2.43f*x+.59f)+.14f),0.0f,1.0f);
        float3 film=lit*(shoulder/max(y,.00001f));float blend=.62f*smoothstep(.04f,.65f,y)*fr;
        lit=clamp(mix(legacy,film,blend)*(1.0f-.10f*fr*(1.0f-smoothstep(.02f,.22f,y))),0.0f,1.0f);
    }else lit=lit/(lit+float3(1));
    if(planet==8)lit*=clamp(m.coatPolish.w,.10f,1.f);
    return float4(burrowShade1080(in.eye,pow(max(lit,0.0f),float3(1.0f/2.2f)),burrow),base.a);
}
#endif
