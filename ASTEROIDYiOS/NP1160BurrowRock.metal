#if NP1160_NATIVE_CORE
#include <metal_stdlib>
using namespace metal;
struct BurrowU{float4x4 view,projection;float4 sun,settings;};
struct BurrowV{float4 position [[position]];float3 world,worldNormal,eye,eyeNormal;float4 material;};
vertex BurrowV np1160BurrowRockVertex(uint id [[vertex_id]],const device float* data [[buffer(0)]],constant BurrowU& u [[buffer(1)]]){
 const device float* v=data+id*10;BurrowV o;o.world=float3(v[0],v[1],v[2]);o.worldNormal=normalize(float3(v[3],v[4],v[5]));
 float4 e=u.view*float4(o.world,1);o.eye=e.xyz;o.eyeNormal=normalize((u.view*float4(o.worldNormal,0)).xyz);
 o.material=float4(v[6],v[7],v[8],v[9]);o.position=u.projection*e;return o;
}
float3 craterColour1081(float3 p,float3 n,float3 v,float3 light,float4 m,int theme){
  float key=max(0.f,dot(n,light)),fres=pow(1.f-max(0.f,dot(n,v)),3.0f),shine=pow(max(0.f,dot(n,normalize(light+v))),32.f);
  float3 R=normalize(reflect(-v,n));float band=smoothstep(-.40f,.63f,R.y+.40f*R.x);
  float streak=.5f+.5f*sin(dot(p,float3(.60f,.19f,.41f))+.53f*sin(dot(p,float3(.2f,.6f,.35f))));
  float facet=.7f+.3f*streak,deep=m.a*m.a;
  float3 col=float3(.13f,.15f,.18f);
  if(theme==1){
   // Ferrofluid: specular liquid folds and silver droplets, no molten rock.
   float3 env=mix(float3(.045f,.065f,.09f),float3(.55f,.64f,.76f),band);
   col=env*(.40f+.60f*m.r)*(.66f+.34f*key)+float3(.65f,.77f,.94f)*shine*.65f+float3(.18f,.24f,.31f)*fres*.33f;
   col=mix(col,col*.36f,deep*.70f)+float3(.055f,.10f,.15f)*deep;
  }else if(theme==2){
   // Fractured black-backed mirror glass and reflective exposed facets.
   float3 silver=mix(float3(.035f,.055f,.10f),float3(.55f,.69f,.88f),band);
   col=silver*(.42f+.58f*m.r)*facet+float3(.72f,.85f,1.f)*shine*.76f+float3(.10f,.18f,.32f)*fres*.42f;
   col=mix(col,col*.26f,deep*.8f)+float3(.038f,.085f,.16f)*deep;
  }else if(theme==3){
   // Charred layered graphite plates, torn warm power conduits.
   col=float3(.10f,.12f,.15f)*m.r*(.64f+.92f*key)*facet+float3(.25f,.33f,.41f)*shine*.5f+float3(.10f,.14f,.19f)*fres*.32f;
   float conduit=1.f-smoothstep(.055f,.19f,abs(sin(dot(p,float3(.56f,-.44f,.63f))+.52f*sin(p.z*.49f))));
   col+=float3(1.05f,.23f,.033f)*deep*conduit+float3(.09f,.022f,.005f)*deep;
  }else if(theme==4){
   // MORPH is a sparse silver shell, not a rocky world. Bright chipped
   // triangular facets and silver stardust over the dark broken opening.
   col=float3(.64f,.69f,.78f)*m.r*(.65f+.55f*key)*facet+float3(.72f,.80f,.95f)*shine*.50f+float3(.28f,.35f,.47f)*fres*.30f;
   col=mix(col,col*.23f,deep*.72f)+float3(.065f,.092f,.14f)*deep;
  }else if(theme==5){
   // AETHER: cold emissive crystal framework and angular energy ruptures.
   float3 q=p*.24f;float a=abs(fract(q.x+q.z*.5f)-.5f),b=abs(fract(q.y-q.z*.5f)-.5f),c=abs(fract(q.x+q.y*.64f)-.5f);
   float line=1.f-smoothstep(.024f,.068f,min(a,min(b,c)));
   col=float3(.022f,.065f,.14f)*m.r*(.42f+.60f*key)+float3(.15f,.55f,1.f)*(line*(.36f+.56f*deep)+.26f*fres)+float3(.10f,.45f,.78f)*shine;
   col+=float3(.025f,.19f,.32f)*deep;
  }else{
   // AMIGA's authored checkerball material continues on the split shell.
   float3 d=normalize(p);float longitude=atan2(d.z,d.x)+3.14159265f,latitude=asin(clamp(d.y,-1.f,1.f))+1.57079633f;
   float check=fmod(floor(longitude*3.8197186f)+floor(latitude*3.8197186f),2.f);
   float3 tile=mix(float3(.87f,.035f,.065f),float3(.93f,.93f,.91f),check);
   col=tile*m.r*(.48f+.65f*key)+float3(.32f)*shine*.4f;col=mix(col,float3(.075f,.085f,.11f)*(.5f+.5f*key),deep*.88f);
  }
  if(m.a>.94f&&m.r>.7f&&m.g<.40f){
   float3 spark=theme==3?float3(1.6f,.36f,.06f):theme==5?float3(.15f,1.3f,1.7f):float3(.9f,1.0f,1.2f);
   return spark*.72f;
  }
  return clamp(col,0.f,3.f);
}

fragment float4 np1160BurrowRockFragment(BurrowV in [[stage_in]],constant BurrowU& u [[buffer(1)]],texture2d<float> rock [[texture(0)]]){
 int theme=int(u.settings.x);constexpr sampler rockSampler(s_address::repeat,t_address::clamp_to_edge,filter::linear,mip_filter::linear);

 if(theme!=0){
  float3 p=in.world/max(1.0f,.01f),n=normalize(in.eyeNormal),v=normalize(-in.eye);if(dot(n,v)<0.f)n=-n;
  float3 l=normalize(u.sun.xyz);
  return float4(craterColour1081(p,n,v,l,in.material,theme),1.f);
 }
 if(in.material.a>.94f && in.material.r>.70f && in.material.g<.40f){
  return float4(float3(2.4f, .45f,.065f)*in.material.r,1.f);
 }
 float3 p=in.world/max(1.0f,.01f);
 float3 w=pow(abs(normalize(in.worldNormal)),float3(3.0f));w/=max(.001f,w.x+w.y+w.z);
 float3 tex=float3(.15f,.13f,.14f);
 if(theme==0){
  float3 x=rock.sample(rockSampler,fract(p.zy*float2(.020f,.038f)+float2(.27f,.12f))).rgb;
  float3 y=rock.sample(rockSampler,fract(p.xz*float2(.020f,.038f)+float2(.49f,.31f))).rgb;
  float3 z=rock.sample(rockSampler,fract(p.xy*float2(.020f,.038f)+float2(.14f,.68f))).rgb;
  tex=x*w.x+y*w.y+z*w.z;
 }
 float3 n=normalize(in.eyeNormal),v=normalize(-in.eye);
 if(dot(n,v)<0.f)n=-n;
 float3 light=normalize(u.sun.xyz);
 float ndl=max(0.f,dot(n,light));
 float lum=dot(tex,float3(.299f,.587f,.114f));
 float grain=sin(dot(p,float3(1.9f,2.4f,2.1f))+.7f*sin(dot(p,float3(.61f,.48f,.75f))));
 float rough=.88f+.16f*grain;
 float incandescent=smoothstep(.075f,.35f,tex.r-tex.b)*smoothstep(.20f,.58f,tex.r);
 float3 stone=mix(tex,float3(lum)*float3(1.02f,.92f,1.12f),.36f+incandescent*.52f);
 stone=pow(max(stone,float3(.012f)),float3(.68f));
 float3 lit=stone*in.material.rgb*rough*(.54f+.92f*ndl);
 float glint=pow(max(0.f,dot(n,normalize(light+v))),18.f)*.072f;
 lit+=float3(.45f,.44f,.49f)*glint*in.material.r;
 // Warm light comes from narrow molten fissures in the rock, not from an
 // untextured orange ring. Outer crust stays mostly cool; the deep basalt glows.
 float heat=in.material.a;
 // Secondary illumination emitted by the molten interior makes the
 // fractured layers legible; the hottest light is deep in the fissure.
 float cavity=heat*heat;
 lit+=float3(.52f,.105f,.021f)*cavity*(.62f+.38f*max(0.f,dot(n,v)));
 lit+=float3(2.2f,.56f,.052f)*incandescent*(.06f+heat*1.6f);
 // A connected, meandering network of hotter channels deep in the
 // crater floor, between cool solid crust. No radial decorative ring.
 float3 q=p*.53f;
 float ripple=sin(q.x*.74f+q.z*.50f+1.22f*sin(q.y*.69f+q.z*.44f));
 float branch=sin(q.y*.91f-q.z*.72f+1.15f*sin(q.x*.48f+q.z*.61f));
 float magma=(1.f-smoothstep(.09f,.32f,abs(ripple)))*(.50f+.50f*smoothstep(-.4f,.7f,branch));
 magma=max(magma,(1.f-smoothstep(.05f,.20f,abs(branch)))*.44f);
 float deep=smoothstep(.52f,.88f,heat);
 lit+=float3(1.95f,.36f,.026f)*magma*deep;
 lit+=float3(.29f,.060f,.007f)*deep*(.35f+.65f*abs(ripple));
 return float4(clamp(lit,0.f,4.f),1.f);

}
#endif
