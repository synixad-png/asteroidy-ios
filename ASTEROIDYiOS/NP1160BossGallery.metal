#if NP1160_NATIVE_CORE
#include <metal_stdlib>
#include "NP1160TrophyBossLight.metalh"
using namespace metal;
struct BGUniform{float4x4 view,projection,shadowProjection;float4 sun,centerRadius,settings;};
struct BGVertex{float4 position [[position]];float3 eye,normal;float4 color,shadow;float2 uv;};
struct BGCaster{float4 sphere;uint4 part;};
float3 bgRotate(float3 v,float3 axis,float angle){return v*cos(angle)+cross(axis,v)*sin(angle)+axis*dot(axis,v)*(1.f-cos(angle));}
float3 bgSpring(const device float* data,int i){const device float* p=data+4+3*i;return float3(p[0],p[1],p[2]);}
void bgDeform(thread float3 &v,thread float3 &nn,const device float* p,const device float* data){
    int flags=int(p[18]);float time=data[0];
    if(flags&4){
        float depth=clamp((6.35f-v.z)/6.35f,0.f,1.f),fall=depth*depth*(3.f-2.f*depth),k=depth*4.f;
        float3 lag=k<1.f?mix(float3(0),bgSpring(data,0),k):k<2.f?mix(bgSpring(data,0),bgSpring(data,1),k-1.f):
                   k<3.f?mix(bgSpring(data,1),bgSpring(data,2),k-2.f):mix(bgSpring(data,2),bgSpring(data,3),clamp(k-3.f,0.f,1.f));
        float angle=atan2(v.y,v.x),phase=time*1.85f-depth*9.3f+angle*2.1f;
        float wave=sin(phase)*.47f+sin(phase*.62f+angle)*.20f;
        float2 tangent=normalize(float2(-v.y+.001f,v.x+.001f));
        v.xy+=fall*(lag.xy+tangent*wave*.76f+float2(cos(phase+.9f),sin(phase-.4f))*.22f);
        v.z+=fall*(lag.z+cos(phase-1.1f)*.36f+sin(phase*.70f)*.17f);
        nn=normalize(nn+fall*float3(-cos(phase)*.24f,-cos(phase*.62f+angle)*.19f,sin(phase-1.1f)*.17f));
    }
    float3 anchor=float3(p[28],p[29],p[30]),axis=float3(p[32],p[33],p[34]);
    float span=p[31],seed=p[35];
    if(flags&8){
        float along=clamp(dot(v-anchor,axis)/max(span,.001f),0.f,1.f);
        float3 perpendicular=abs(axis.x)>.5f?float3(0,.65f,.76f):float3(.77f,0,.64f);
        float3 side=normalize(cross(axis,perpendicular)),up=normalize(cross(axis,side));
        for(int j=3;j>=0;j--){
            float hinge=.075f+float(j)*.215f,influence=smoothstep(hinge,hinge+.115f,along);
            if(influence>0.f){
                float3 spring=bgSpring(data,j);float ph=time*1.48f-float(j)*.65f+seed;
                float pitch=influence*((.19f+float(j)*.035f)*sin(ph)+spring.x*.18f);
                float yaw=influence*((.15f+float(j)*.025f)*cos(ph*.82f+.6f)+spring.y*.16f);
                float3 pivot=anchor+axis*(span*hinge);
                v=pivot+bgRotate(bgRotate(v-pivot,side,pitch),up,yaw);
                nn=bgRotate(bgRotate(nn,side,pitch),up,yaw);
            }
        }
    }
    if(flags&16){
        float along=clamp(dot(v-anchor,axis)/max(.001f,span),0.f,1.f);
        float3 side=normalize(cross(axis,float3(0,0,1))),up=normalize(cross(axis,side));
        for(int j=3;j>=0;j--){
            float hinge=.09f+float(j)*.22f,fade=smoothstep(hinge-.07f,hinge+.11f,along);
            float ph=time*1.75f-float(j)*.62f+seed;float3 spring=bgSpring(data,j);
            float pitch=fade*(.26f*sin(ph)+spring.x*.20f),yaw=fade*(.20f*cos(ph*.81f+.45f)+spring.y*.17f);
            float3 pivot=anchor+axis*(span*hinge);
            v=pivot+bgRotate(bgRotate(v-pivot,side,pitch),up,yaw);
            nn=bgRotate(bgRotate(nn,side,pitch),up,yaw);
        }
    }
    nn=normalize(nn);
}
vertex BGVertex np1160BossGalleryVertex(uint id [[vertex_id]],const device float* vertices [[buffer(0)]],
    constant BGUniform &u [[buffer(1)]],const device float* data [[buffer(2)]],constant uint &row [[buffer(3)]]){
    const device float* p=data+16+44*row;const device float* src=vertices+id*12;
    float4x4 model=float4x4(float4(p[0],p[1],p[2],p[3]),float4(p[4],p[5],p[6],p[7]),float4(p[8],p[9],p[10],p[11]),float4(p[12],p[13],p[14],p[15]));
    float3 v=float3(src[0],src[1],src[2]),n=float3(src[3],src[4],src[5]);bgDeform(v,n,p,data);
    float4x4 mv=u.view*model;float4 world=model*float4(v,1),eye=u.view*world;
    float3 a=mv[0].xyz,b=mv[1].xyz,c=mv[2].xyz;
    float3 co=cross(b,c);float sg=sign(dot(a,co));
    BGVertex o;o.position=u.projection*eye;o.eye=eye.xyz;
    o.normal=normalize((co*n.x+cross(c,a)*n.y+cross(a,b)*n.z)*sg);
    o.color=float4(src[6],src[7],src[8],src[9]);o.uv=float2(src[10],src[11]);o.shadow=u.shadowProjection*world;return o;
}
float bgCast(float3 pos,float3 dir,constant BGCaster* casters,int count,uint row){
    float shadow=0.f;
    for(int j=0;j<count;j++){
        if(casters[j].part.x==row)continue;float4 caster=casters[j].sphere;if(caster.w<=.001f)continue;
        float3 toward=caster.xyz-pos;float ahead=dot(toward,dir),rs=caster.w,full=dot(toward,toward);
        if(ahead<=rs*.15f)continue;
        float closest=sqrt(max(0.f,full-ahead*ahead));
        shadow=max(shadow,1.f-smoothstep(rs*.66f,rs*1.18f,closest));
    }
    return clamp(shadow,0.f,1.f);
}
fragment float4 np1160BossGalleryFragment(BGVertex v [[stage_in]],constant BGUniform &u [[buffer(1)]],
    const device float* data [[buffer(2)]],constant uint &row [[buffer(3)]],constant BGCaster* casters [[buffer(4)]],
    texture2d<float> tex [[texture(0)]],depth2d<float> depthMap [[texture(5)]],constant TrophyBossLights1160 &lights [[buffer(6)]]){
    const device float* p=data+16+44*row;int flags=int(p[18]);
    constexpr sampler image(address::repeat,filter::linear,mip_filter::linear);
    float4 base=v.color;if(flags&2)base*=tex.sample(image,v.uv);
    float3 n=normalize(v.normal),L=normalize(u.sun.xyz),V=normalize(-v.eye);
    float rough=clamp(p[21],.18f,.94f),metallic=clamp(p[20],0.f,1.f),nv=max(.025f,dot(n,V)),nl=max(0.f,dot(n,L));
    float fill=max(0.f,dot(n,normalize(float3(-.62f,.39f,.66f)))),cavity=clamp(p[22],.34f,1.f);
    float3 F0=mix(float3(.045f),clamp(base.rgb,.02f,.95f),metallic),H=normalize(L+V);
    float nh=max(.001f,dot(n,H)),vh=max(.001f,dot(V,H)),a=rough*rough,aa=a*a;
    float NDF=aa/(3.14159265f*pow(nh*nh*(aa-1.f)+1.f,2.f)+.0001f),k=(rough+1.f)*(rough+1.f)/8.f;
    float G=(nl/(nl*(1.f-k)+k))*(nv/(nv*(1.f-k)+k));
    float3 F=F0+(1.f-F0)*pow(1.f-vh,5.f),spec=NDF*G*F/(4.f*nl*nv+.005f);
    float3 diffuse=base.rgb*(1.f-F)*(1.f-metallic)/3.14159265f;
    float3 paint=base.rgb*(.19f+.16f*fill+.10f*nl)*cavity;
    float cast=bgCast(v.eye,L,casters,int(u.settings.x),row);
    float visibility=1.f-.85f*cast;paint*=1.f-.55f*cast;
    float3 direct=(diffuse*1.55f+spec*1.18f)*nl*visibility*float3(1.12f,1.08f,1.02f);
    float3 fillLight=base.rgb*(.10f*fill)*float3(.58f,.77f,1.f)*cavity;
    float3 R=reflect(-V,n);float upper=smoothstep(-.4f,.85f,R.y*.68f+R.z*.32f);
    float3 environment=mix(float3(.035f,.057f,.105f),float3(.21f,.31f,.43f),upper);
    float edge=pow(1.f-nv,3.5f);
    float3 reflection=environment*F0*(.22f+.72f*(1.f-rough))*(.20f+.8f*nl)*(1.f-.30f*cast);
    float second=pow(max(0.f,dot(n,normalize(normalize(float3(.55f,-.18f,.82f))+V))),mix(12.f,48.f,1.f-rough));
    reflection+=float3(.21f,.13f,.075f)*second*metallic*(1.f-rough)*(1.f-.45f*cast);
    float3 accent=float3(p[24],p[25],p[26]);
    float3 ink=clamp(paint+direct*cavity+fillLight+reflection+accent*edge*(.055f+.18f*(1.f-rough))+accent*p[23]*(.25f+.20f*nl),0.f,1.f);
    if(flags&2){
        float3 authored=pow(clamp(base.rgb,0.f,1.f),float3(.82f));float illumination=.83f+.43f*nl+.11f*fill;
        float3 smoothSpec=float3(.18f,.21f,.24f)*pow(max(0.f,dot(n,H)),24.f)*.42f;
        ink=clamp(authored*illumination+smoothSpec,0.f,1.f);
    }
    if(lights.enabled.x>0.f)return float4(clamp(ink*.70f+trophyBossLight1160(v.eye,n,base.rgb,lights),0.f,1.f),base.a);
    float3 ray=u.centerRadius.xyz-v.eye;float ahead=dot(ray,L);
    if(ahead>0.f && length(ray)>u.centerRadius.w+1.5f)ink*=mix(.80f,1.f,smoothstep(u.centerRadius.w*.997f,u.centerRadius.w*1.028f,length(ray-L*ahead)));
    constexpr sampler cmp(coord::normalized,address::clamp_to_edge,filter::linear,compare_func::less_equal);
    float3 ndc=v.shadow.xyz/max(.0001f,v.shadow.w);float2 uv=ndc.xy*float2(.5f,-.5f)+.5f;
    if(uv.x>.003f && uv.x<.997f && uv.y>.003f && uv.y<.997f && ndc.z>0.f && ndc.z<1.f){
        float z=ndc.z-(.00105f+.0014f*(1.f-nl)),vis=0.f;
        for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
            float weight=float((x==0?2:1)*(y==0?2:1));vis+=weight*depthMap.sample_compare(cmp,uv+float2(x,y)*(.00048828125f*2.4f),z);
        }
        ink*=mix(.24f,1.f,vis/16.f);
    }
    ink+=base.rgb*float3(.85f,.94f,1.f)*u.settings.y*max(0.f,dot(n,-L));
    return float4(clamp(ink,0.f,1.f),base.a);
}
#endif
