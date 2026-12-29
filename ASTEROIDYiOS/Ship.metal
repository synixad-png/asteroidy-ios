#include <metal_stdlib>
using namespace metal;
struct Vertex3D { float4 position; float4 color; float4 normal; float4 material; };
struct SceneUniforms { float4x4 mvp; float4x4 model; float4 lighting; };
struct RasterOutput {
    float4 position [[position]];
    float4 color;
    float3 normal;
    float3 worldPosition;
    float3 cameraEye;
    float unlit;
    float4 material;
};
vertex RasterOutput sceneVertex(uint vid [[vertex_id]],
                               constant Vertex3D *vertices [[buffer(0)]],
                               constant SceneUniforms &scene [[buffer(1)]]) {
    RasterOutput o;
    Vertex3D v = vertices[vid];
    o.position = scene.mvp * v.position;
    o.worldPosition = (scene.model * v.position).xyz;
    o.cameraEye = scene.lighting.yzw;
    // The current renderer uses uniform scales only, hence transformed normals
    // can be normalized in the fragment stage without inverse-transpose.
    o.normal = (scene.model * float4(v.normal.xyz, 0.0)).xyz;
    o.color = v.color;
    o.unlit = scene.lighting.x;
    o.material = v.material;
    return o;
}
// Exact Windows/src/GpuAmbient37.cs:5 StarTexture() is uploaded as a
// premultiplied 64x64 BGRA texture generated at initialization. GpuIntro41
// IntroHalo draws its pixel-accurate 10px/21px additional bright-star layer
// BEFORE the normal 2*size-radius halo; both use the same source texture.
// GPU point sprites are the iOS equivalent of the original 2D halo quads.
struct SkyPointOutput {
    float4 position [[position]];
    float pointSize [[point_size]];
    float4 color;
};
// Metal Shading Language: [[point_size]] is a VERTEX output only,
// and must not appear as an input to a fragment [[stage_in]] struct.
// Fragment receives position and color, while point_coord is provided
// separately by the rasterizer.
struct SkyPointFragmentInput {
    float4 position [[position]];
    float4 color;
};
vertex SkyPointOutput skyPointVertex(
    uint vid [[vertex_id]],
    constant Vertex3D *vertices [[buffer(0)]],
    constant SceneUniforms &scene [[buffer(1)]]) {
    Vertex3D star = vertices[vid];
    SkyPointOutput out;
    out.position = scene.mvp * star.position;
    // scene.lighting.x carries drawableHeight/720 for this sky-only
    // uniform. star.material.x remains the exact C# source pixel size.
    out.pointSize = max(1.0f, star.material.x * scene.lighting.x);
    // Gpu2DRenderer.Vertex2D premultiplies tint by Color.A/255.
    // StarTexture is itself premultiplied white. Use source blend ONE,
    // ONE_MINUS_SRC_ALPHA, not the earlier sourceAlpha convention.
    out.color = float4(star.color.rgb*star.color.a,star.color.a);
    return out;
}
fragment float4 skyPointFragment(
    SkyPointFragmentInput in [[stage_in]],
    float2 uv [[point_coord]],
    texture2d<float> sourceHalo [[texture(0)]]) {
    // Exact 64x64 PArgb StarTexture from GpuAmbient37.cs. The uploaded
    // BGRA texels have B=G=R=A=the original byte alpha and use LINEAR
    // filtering like the original GL SetFilter(true). Vertex tint is
    // already premultiplied by its source Color.A.
    constexpr sampler sourceSampler(coord::normalized,
                                    address::clamp_to_edge,
                                    filter::linear);
    float4 mask=sourceHalo.sample(sourceSampler,uv);
    return in.color*mask;
}

// Original GpuCosmos39.NebulaTexture (two 256px array slices) and
// GpuIntro41 IntroSky clouds. Each of 36 quads carries its original
// 3D sky direction and 2D UVs; shader projects SkyProject55 at draw
// time, preserving camera-only orientation and exact per-layer bounds.
// Color RGB is white with source CloudLayer alpha, PArgb premultiplied.
struct NebulaOverlayUniforms {
    float4 right;
    float4 up;
    float4 back;
    float4 ndc; // 2/(720*aspect), -2/720, optional source cull scale, unused
};
struct NebulaOverlayRaster {
    float4 position [[position]];
    float4 color;
    float2 uv;
    float theme;
};
vertex NebulaOverlayRaster nebulaOverlayVertex(
    uint vid [[vertex_id]],
    constant Vertex3D *vertices [[buffer(0)]],
    constant NebulaOverlayUniforms &camera [[buffer(1)]]) {
    Vertex3D v=vertices[vid];
    NebulaOverlayRaster out;
    out.uv=v.normal.xy;
    out.color=float4(v.color.rgb*v.color.a,v.color.a);
    out.theme=v.material.y;
    bool nearLayer=v.material.x>0.5f;
    float3 d=v.position.xyz;
    float depth=-dot(camera.back.xyz,d);
    float sourceX=dot(camera.right.xyz,d)*720.0f/max(0.01f,depth);
    float sourceY=-dot(camera.up.xyz,d)*720.0f/max(0.01f,depth);
    bool visible=depth>0.4f;
    float cullScale=camera.ndc.z>0.0f ? camera.ndc.z:1.0f;
    float x=sourceX*cullScale+640.0f;
    float y=sourceY*cullScale+360.0f;
    if (nearLayer) {
        visible = visible && x>-900.0f && x<2180.0f &&
                  y>-600.0f && y<1320.0f;
    } else {
        visible = visible && x>-500.0f && x<1780.0f &&
                  y>-400.0f && y<1120.0f;
    }
    if (!visible) {
        out.position=float4(2.0f,2.0f,0.0f,1.0f);
        return out;
    }
    float size=nearLayer
        ? 720.0f*220.0f/depth
        : min(650.0f,720.0f*190.0f/depth);
    float px=sourceX+(v.normal.x*2.0f-1.0f)*size;
    float py=sourceY+(v.normal.y*2.0f-1.0f)*size*
                     (nearLayer ? 0.55f : 0.24f);
    out.position=float4(px*camera.ndc.x,py*camera.ndc.y,0.0f,1.0f);
    return out;
}
fragment float4 nebulaOverlayFragment(
    NebulaOverlayRaster in [[stage_in]],
    texture2d_array<float> sourceClouds [[texture(0)]]) {
    constexpr sampler sourceSampler(coord::normalized,
                                    address::clamp_to_edge,
                                    filter::linear);
    uint slice=uint(in.theme+0.5f);
    // Original GpuCosmos39 uses PArgb BGRA. Multiply the stored
    // premultiplied cloud alpha/color by source white-layer alpha.
    return in.color * sourceClouds.sample(sourceSampler,in.uv,slice);
}

// Windows/src/GpuIntro41.cs DrawSkyBlackHole55: three real 640px
// PArgb image slices (back/core/front) plus 3 IntroHalo and 4 DrawRay55
// quads. Original painter order is 10 quads / 60 vertices for glow on.
// All dynamic ray rotation/scales are passed as one tiny uniform array:
// 1 float4 screen projection, then 3 float4 per source layer:
// (radiusX,radiusY,cos,sin), premultiplied tint, (textureSlice,-,-,-).
// textureSlice=-1 uses original 64px StarTexture; 0-2 use the 640px
// disk/core/front array. No per-frame mesh or texture regeneration.
struct BlackHoleRaster55 {
    float4 position [[position]];
    float4 color;
    float2 uv;
    float textureSlice;
};
vertex BlackHoleRaster55 blackHoleVertex55(
    uint vid [[vertex_id]],
    constant float4 *data [[buffer(0)]]) {
    uint layer=vid/6;
    uint corner=vid%6;
    const float2 unit[6]={
        float2(-1,-1),float2(1,-1),float2(1,1),
        float2(-1,-1),float2(1,1),float2(-1,1)
    };
    const float2 uv[6]={
        float2(0,0),float2(1,0),float2(1,1),
        float2(0,0),float2(1,1),float2(0,1)
    };
    float4 frame=data[0];
    float4 shape=data[1+layer*3];
    float4 color=data[2+layer*3];
    float slice=data[3+layer*3].x;
    float2 scaled=unit[corner]*shape.xy;
    float2 rotated=float2(
        scaled.x*shape.z-scaled.y*shape.w,
        scaled.x*shape.w+scaled.y*shape.z);
    BlackHoleRaster55 out;
    out.position=float4(
        frame.x+rotated.x*frame.z,
        frame.y+rotated.y*frame.w,
        0,1);
    out.color=color;
    out.uv=uv[corner];
    out.textureSlice=slice;
    return out;
}
fragment float4 blackHoleFragment55(
    BlackHoleRaster55 in [[stage_in]],
    texture2d_array<float> diskCoreFront [[texture(0)]],
    texture2d<float> originalHalo [[texture(1)]]) {
    constexpr sampler originalSampler(coord::normalized,
                                      address::clamp_to_edge,
                                      filter::linear);
    float4 sampled=in.textureSlice<0
       ? originalHalo.sample(originalSampler,in.uv)
       : diskCoreFront.sample(originalSampler,in.uv,
                              uint(in.textureSlice+0.5f));
    return sampled*in.color;
}

// Windows GpuIntro41.cs:454 solar flare/rays are 2D AFTER SkyProject55.
// Offset vertices were generated once by GpuCosmos39.RayVertex in source
// 1280x720 pixel coordinates. Only the 2D solar center changes with the
// sphere camera; no GPU model-space approximation or per-frame rebuild.
// centerScale=(sun NDC x, sun NDC y, 2/(720*aspect), -2/720).
struct SolarOverlayUniforms { float4 centerScale; };
struct SolarOverlayRaster {
    float4 position [[position]];
    float4 color;
    float2 uv;
    float textured;
};
vertex SolarOverlayRaster solarOverlayVertex(
    uint vid [[vertex_id]],
    constant Vertex3D *vertices [[buffer(0)]],
    constant SolarOverlayUniforms &info [[buffer(1)]]) {
    Vertex3D v=vertices[vid];
    SolarOverlayRaster out;
    out.position=float4(
        info.centerScale.x+v.position.x*info.centerScale.z,
        info.centerScale.y+v.position.y*info.centerScale.w,
        0.0,1.0);
    // C# Gpu2DRenderer.Vertex2D premultiplies all RGB by source alpha.
    out.color=float4(v.color.rgb*v.color.a,v.color.a);
    out.uv=v.normal.xy;
    out.textured=v.material.x;
    return out;
}
fragment float4 solarOverlayFragment(
    SolarOverlayRaster in [[stage_in]],
    texture2d<float> sourceHalo [[texture(0)]]) {
    if (in.textured < 0.5) return in.color;
    constexpr sampler originalHalo(coord::normalized,
                                   address::clamp_to_edge,
                                   filter::linear);
    return in.color*sourceHalo.sample(originalHalo,in.uv);
}

// Single directional-light Cook-Torrance GGX BRDF, without environment IBL or
// texture maps. Metallic/roughness values are sourced from original glTF factors.
fragment float4 sceneFragment(RasterOutput in [[stage_in]]) {
    if (in.unlit > 0.5) return in.color;
    const float3 L = normalize(float3(0.48, 0.68, 0.56));
    // v556 SphereCombat67/GpuSphere67 orbits the combat planet. The
    // fragment view vector must use the same camera as MetalRenderer's MVP.
    const float3 V = normalize(in.cameraEye - in.worldPosition);
    const float3 N = normalize(in.normal);
    // When V and L oppose one another, normalize(V+L) is undefined.
    // The halfway vector only affects the specular term; with
    // NdotL==0 that term must be zero, not NaN/Inf GPU pixels.
    const float3 sumVL = V + L;
    const float sumVL2 = dot(sumVL,sumVL);
    const float3 H = sumVL2 > 1.0e-10f
        ? sumVL * rsqrt(sumVL2) : N;
    const float metallic = clamp(in.material.x, 0.0, 1.0);
    const float roughness = clamp(in.material.y, 0.04, 1.0);
    const float alpha = roughness * roughness;
    const float a2 = alpha * alpha;
    const float NdotL = max(dot(N,L), 0.0);
    const float NdotV = max(dot(N,V), 0.001);
    const float NdotH = max(dot(N,H), 0.0);
    const float HdotV = max(dot(H,V), 0.0);
    const float denom = NdotH * NdotH * (a2 - 1.0) + 1.0;
    const float D = a2 / max(M_PI_F * denom * denom, 0.00001);
    const float k = (roughness + 1.0) * (roughness + 1.0) / 8.0;
    const float Gv = NdotV / (NdotV * (1.0 - k) + k);
    const float Gl = NdotL / (NdotL * (1.0 - k) + k);
    const float3 baseColor = clamp(in.color.rgb, 0.0, 1.0);
    const float3 F0 = mix(float3(0.04), baseColor, metallic);
    const float3 F = F0 + (1.0 - F0) * pow(1.0 - HdotV, 5.0);
    const float3 specular = (D * Gv * Gl * F) / max(4.0 * NdotV * NdotL, 0.001);
    const float3 diffuse = (1.0 - F) * (1.0 - metallic) * baseColor / M_PI_F;
    const float hemi = 0.5 + 0.5 * N.y;
    const float3 ambient = baseColor * (1.0 - metallic * 0.85) * (0.045 + hemi * 0.09);
    const float3 radiance = float3(1.5, 1.4, 1.25);
    // Simplified direct-light clearcoat lobe. Clearcoat is dielectric and
    // does not change base metallic. Not yet full KHR_materials_clearcoat:
    // no independent clearcoat normal texture or environment reflections.
    const float coat = clamp(in.material.z, 0.0, 1.0);
    const float coatRoughness = clamp(in.material.w, 0.04, 1.0);
    const float coatAlpha = coatRoughness * coatRoughness;
    const float coatA2 = coatAlpha * coatAlpha;
    const float coatDenom = NdotH * NdotH * (coatA2 - 1.0) + 1.0;
    const float coatD = coatA2 / max(M_PI_F * coatDenom * coatDenom, 0.00001);
    const float coatK = (coatRoughness + 1.0) * (coatRoughness + 1.0) / 8.0;
    const float coatGv = NdotV / (NdotV * (1.0 - coatK) + coatK);
    const float coatGl = NdotL / (NdotL * (1.0 - coatK) + coatK);
    const float coatF = 0.04 + 0.96 * pow(1.0 - HdotV, 5.0);
    const float coatSpecular = coat * coatD * coatGv * coatGl * coatF / max(4.0 * NdotV * NdotL, 0.001);
    const float coatAttenuation = 1.0 - coat * coatF;
    const float3 shaded = ambient + (diffuse + specular) * radiance * NdotL;
    return float4(clamp(shaded * coatAttenuation + coatSpecular * radiance * NdotL, 0.0, 1.0), in.color.a);
}


// Windows/src/GpuShip.cs:19-63, v491 sustained 3D twin-engine
// plasma, rendered AFTER fighter with additive src-alpha/ONE blending.
// Original source produces 2*3*3*16*6 = 1728 triangle vertices.
// Positions, opacity, warm-white/orange/ember RGB and traveling sine
// waves are calculated directly by GPU vertex_id: zero transient
// per-frame CPU meshes or buffers, no inaccurate v490 blue wedges.
struct FighterPlasmaUniform491 {
    float4x4 mvp;
    float4 engine0;
    float4 engine1;
    float4 frame; // time, thrust (0..1), visualSize172=1.06, unused
};
struct FighterPlasmaRaster491 {
    float4 position [[position]];
    float4 color;
};

vertex FighterPlasmaRaster491 fighterPlasmaVertex491(
    uint vertexID [[vertex_id]],
    constant FighterPlasmaUniform491 &source [[buffer(0)]]) {
    uint engineIndex=vertexID/(3u*3u*16u*6u);
    uint layer=(vertexID/(3u*16u*6u))%3u;
    uint plane=(vertexID/(16u*6u))%3u;
    uint i=(vertexID/6u)%16u;
    uint corner=vertexID%6u;
    bool atStart=(corner==0u||corner==1u||corner==4u);
    bool positive=(corner==0u||corner==2u||corner==3u);
    float u=float(atStart ? i : i+1u)/16.0f;
    float3 engine=engineIndex==0u
        ? source.engine0.xyz : source.engine1.xyz;
    float x=engine.x,ey=engine.y,z=engine.z;
    float t=source.frame.x;
    float power=clamp(source.frame.y,0.0f,1.0f);
    float sz=source.frame.z;
    float plume=0.17f+power*1.47f;
    float radial=layer==0u ? 0.12f : layer==1u ? 0.072f : 0.030f;
    float alpha=layer==0u ? 0.21f : layer==1u ? 0.48f : 0.82f;
    float angle=float(plane)*M_PI_F/3.0f;
    float dx=cos(angle),dz=sin(angle);
    float off=sin(u*11.0f-t*11.0f+float(plane)*1.9f+x*2.0f) *
        u*u*0.075f*power;
    float spread=pow(max(0.035f,1.0f-u),0.58f) *
        (1.0f+0.11f*sin(u*28.0f-t*21.0f+float(plane)));
    float width=sz*radial*spread;
    float fade=alpha*(1.0f-u*u) *
        (0.83f+0.17f*sin(t*19.0f-u*37.0f+float(plane)));
    float side=positive ? 1.0f : -1.0f;
    float3 pos=float3(x+off+side*dx*width,
                      ey-plume*u,z+side*dz*width);
    float g=layer==2u ? 0.96f-0.19f*u :
        layer==1u ? 0.65f-0.27f*u : 0.27f-0.14f*u;
    float b=layer==2u ? 0.49f*(1.0f-u) : 0.035f;
    FighterPlasmaRaster491 out;
    out.position=source.mvp*float4(pos,1.0f);
    out.color=float4(1.0f,g,b,fade);
    return out;
}

fragment float4 fighterPlasmaFragment491(
    FighterPlasmaRaster491 in [[stage_in]]) {
    // The GL GpuShip.cs line 22 uses Blend(SRC_ALPHA,ONE), no premul.
    return in.color;
}

// Original GpuShip.cs:FighterLight(false) + GpuToon60.cs:64,279.
// For the actual Vanguard431 slot 0, ToonEnabled60 defaults true:
// BeginToon60(true,true) binds this 3-step key-lit toon response.
// The actual source uses gl_LightSource[0].position (-.6,.8,1.4,0)
// in CAMERA space; pass the real IntroScene41.View to reproduce it.
// Source UV + baseColor textures are still absent from AS3D v1.
// IMPORTANT: this pipeline is ONLY for the cinematic Vanguard; the
// existing sphere-combat PBR, planets, sky and atmosphere are unchanged.
fragment float4 sourceFighterToonFragment60(
    RasterOutput in [[stage_in]],
    constant float4x4 &cameraView [[buffer(0)]]) {
    if (in.unlit > 0.5f) return in.color;
    float3 eyeNormal=normalize(
        (cameraView*float4(in.normal,0.0f)).xyz);
    float3 eyePosition=(
        cameraView*float4(in.worldPosition,1.0f)).xyz;
    const float3 key=normalize(float3(-0.6f,0.8f,1.4f));
    float d=max(0.0f,dot(eyeNormal,key));
    float band=0.25f+
        0.33f*smoothstep(0.30f,0.32f,d)+
        0.40f*smoothstep(0.70f,0.72f,d);
    // Original source local view, GpuToon60.fs:
    // view=normalize(-position60); rim=.10*edge*lightingMask.
    float3 viewDir=normalize(-eyePosition);
    float edge=1.0f-max(0.0f,dot(eyeNormal,viewDir));
    float rim=0.10f*smoothstep(0.72f,0.86f,edge)*
              smoothstep(0.10f,0.30f,d);
    return float4(clamp(in.color.rgb*(band+rim),0.0f,1.0f),
                  in.color.a);
}


// Original Windows/src/Vanguard431.cs 4311 GPU vertex stream
// (x,y,z,nx,ny,nz,r,g,b,a,u,v), 12 float32 per triangle corner,
// with original 2048x2048 BaseColor JPEG, not generated vertex colour.
// Positions are already in native PC scene units (unlike old AS3D
// with *0.32 factor), so apply only source 1/144.19674 world scale.
// This renderer is selected ONLY when both authentic resource files
// are present; preexisting v556 AS3D/toon pipeline remains the fallback.
struct FighterSourceUniform431 {
    float4x4 mvp;
    float4x4 model;
    float4x4 eyeView;
};
struct FighterSourceRaster431 {
    float4 position [[position]];
    float3 localPosition;
    float3 eyePosition;
    float3 eyeNormal;
    float2 uv;
    float4 color;
};
vertex FighterSourceRaster431 sourceVanguardVertex431(
    uint vertexID [[vertex_id]],
    device const float *packed [[buffer(0)]],
    constant FighterSourceUniform431 &scene [[buffer(1)]]) {
    uint i=vertexID*12u;
    float4 p=float4(packed[i],packed[i+1u],packed[i+2u],1.0f);
    float3 n=float3(packed[i+3u],packed[i+4u],packed[i+5u]);
    FighterSourceRaster431 out;
    out.position=scene.mvp*p;out.localPosition=p.xyz;
    out.eyePosition=(scene.eyeView*scene.model*p).xyz;
    out.eyeNormal=normalize(
        (scene.eyeView*scene.model*float4(n,0.0f)).xyz);
    out.color=float4(packed[i+6u],packed[i+7u],
                     packed[i+8u],packed[i+9u]);
    out.uv=float2(packed[i+10u],packed[i+11u]);
    return out;
}
inline float4 np1160SourceFighterShade(FighterSourceRaster431 in,texture2d<float> originalBaseColor) {
    // Actual Windows/src/GpuRenderer.cs:144-146 sets
    // GL_TEXTURE_WRAP_S/T=GL_CLAMP_TO_EDGE and GL_MIN/MAG_FILTER=GL_LINEAR
    // without mipmaps; glTexImage2D(...GL_RGBA8,...GL_BGRA) does not
    // sRGB-decode the original 32-bit Bitmap. Do not reinterpret
    // glTF sampler defaults: game runtime settings are authoritative.
    // No UV V-flip: the original OpenGL uploads the top-down bitmap.
    constexpr sampler sourceUV(address::clamp_to_edge,filter::linear);
    float4 base=in.color*originalBaseColor.sample(sourceUV,in.uv);
    const float3 key=normalize(float3(-0.6f,0.8f,1.4f));
    float3 n=normalize(in.eyeNormal);
    float d=max(0.0f,dot(n,key));
    float band=0.25f+
        0.33f*smoothstep(0.30f,0.32f,d)+
        0.40f*smoothstep(0.70f,0.72f,d);
    float3 v=normalize(-in.eyePosition);
    float edge=1.0f-max(0.0f,dot(n,v));
    float rim=0.10f*smoothstep(0.72f,0.86f,edge)*
              smoothstep(0.10f,0.30f,d);
    return float4(clamp(base.rgb*(band+rim),0.0f,1.0f),base.a);
}

fragment float4 sourceVanguardTexturedToonFragment431(FighterSourceRaster431 in [[stage_in]],
    texture2d<float> originalBaseColor [[texture(0)]]){
    return np1160SourceFighterShade(in,originalBaseColor);
}


// v568 W3 HOME's actual default ShipType=1 source Vanguard431 preview.
// Reuse the EXACT sourceVanguardVertex431 geometry/UV pipeline above.
// GpuW3HomeReal333.cs draws source fighter material group 0;
// GpuShip.cs calls BeginToon60(true,true) for that group, i.e. SMOOTH
// band=0.25+0.78*d, not the 3-step fighter diagnostic toon branch.
// Engine plume / custom modules are not claimed as ported here.
fragment float4 w3HomeVanguardFragment431(
    FighterSourceRaster431 in [[stage_in]],
    texture2d<float> originalBaseColor [[texture(0)]]) {
    constexpr sampler sourceUV(address::clamp_to_edge,filter::linear);
    float4 base=in.color*originalBaseColor.sample(sourceUV,in.uv);
    float3 n=normalize(in.eyeNormal);
    const float3 key=normalize(float3(-0.6f,0.8f,1.4f));
    float d=max(0.0f,dot(n,key));
    float band=0.25f+0.78f*d;
    float3 view=normalize(-in.eyePosition);
    float rim=0.10f*smoothstep(0.72f,0.86f,
                    1.0f-max(0.0f,dot(n,view)))*
                    smoothstep(0.10f,0.30f,d);
    return float4(clamp(base.rgb*(band+rim),0.0f,1.0f),base.a);
}

#if NP1160_NATIVE_CORE
#include "NP1160Searchlights.metalh"
// Same baked hull layout and existing material fragment as the legacy port.
// Instance transforms are the original PC-renderer interpolated matrices.
struct NP1160EnemyUniform {float4x4 view,projection;};
vertex FighterSourceRaster431 np1160EnemyHullVertex(
    uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *packed [[buffer(0)]],
    constant NP1160EnemyUniform &scene [[buffer(1)]],
    const device float4x4 *model [[buffer(2)]]) {
    uint i=id*12u;
    float4x4 mv=scene.view*model[instance];
    float4 eye=mv*float4(packed[i],packed[i+1],packed[i+2],1.0f);
    FighterSourceRaster431 o;
    o.position=scene.projection*eye;o.eyePosition=eye.xyz;o.localPosition=float3(packed[i],packed[i+1],packed[i+2]);
    o.eyeNormal=normalize((mv*float4(packed[i+3],packed[i+4],packed[i+5],0.0f)).xyz);
    o.color=float4(packed[i+6],packed[i+7],packed[i+8],packed[i+9]);
    o.uv=float2(packed[i+10],packed[i+11]);return o;
}

// Portal approach calls DrawCraftHull (metallic1096=false), NOT
// DrawPlayerFighter1095. Reuse the same authored mesh, original texture and
// source default GpuToon60 material branches with TrophyBossFill893 lights.
#include "NP1160SourceLighting.metalh"
struct PortalCraftU1160{float4x4 shadowModel;float4 centerRadius,settings;};
constexpr sampler portalCraftCompare1160(address::clamp_to_edge,filter::linear,compare_func::less_equal);
fragment float4 np1160PortalCraftFragment(FighterSourceRaster431 in [[stage_in]],
  texture2d<float> originalBaseColor [[texture(0)]],depth2d<float> shadowMap [[texture(1)]],
  constant PortalCraftU1160& u [[buffer(2)]],constant float4* searchlights [[buffer(13)]],constant float4& sourceLighting [[buffer(15)]]){
    constexpr sampler tex(address::clamp_to_edge,filter::linear);
    float4 base=in.color*originalBaseColor.sample(tex,in.uv);float3 n=normalize(in.eyeNormal),view=normalize(-in.eyePosition);
    float3 l=normalize(float3(-.38f,.62f,1.f)),fill=normalize(float3(.65f,-.2f,.8f));
    float ndl=max(0.f,dot(n,l)),ndv=max(.001f,dot(n,view));
    float band=np1160SourceBand60(ndl,u.settings.x>0.f,sourceLighting);
    float rim=.10f*smoothstep(.72f,.86f,1.f-max(0.f,dot(n,view)))*smoothstep(.10f,.30f,ndl);
    float3 ink=base.rgb*(band+rim)+float3(.36f,.025f,.01f)*u.settings.w;
    ink+=np1160SourceExtra106(base.rgb,n,l,view,sourceLighting);
    if(u.settings.x>0.f){
        float3 delta=u.centerRadius.xyz-in.eyePosition;float ahead=dot(delta,l),radius=u.centerRadius.w;
        if(ahead>0.f&&length(delta)>radius+1.5f){
            float visibility=smoothstep(radius*.997f,radius*1.028f,length(delta-l*ahead));ink*=mix(.80f,1.f,visibility);
        }
    }
    if(u.settings.y>0.f){
        float4 shadowPosition=u.shadowModel*float4(in.localPosition,1.f);float3 ndc=shadowPosition.xyz/max(.0001f,shadowPosition.w);
        float2 s=ndc.xy*float2(.5f,-.5f)+.5f;
        if(s.x>.003f&&s.x<.997f&&s.y>.003f&&s.y<.997f&&ndc.z>0.f&&ndc.z<1.f){
            float z=ndc.z-(.00105f+.0014f*(1.f-ndl)),visible=0.f;
            const float stride=.00048828125f*2.4f;
            for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
                float weight=float((x==0?2:1)*(y==0?2:1));
                visible+=weight*shadowMap.sample_compare(portalCraftCompare1160,s+float2(x,y)*stride,z);
            }
            ink*=mix(.24f,1.f,visible/16.f);
        }
    }
    if(u.settings.x>0.f)ink+=base.rgb*float3(.85f,.94f,1.f)*u.settings.z*max(0.f,dot(n,fill));
    if(searchlights[0].w>.5f)ink+=np1160SearchlightRadiance(searchlights,in.eyePosition,n,view,max(base.rgb,float3(.13f)));
    return float4(clamp(ink,0.f,1.f),base.a);
}

// NP1160 source relay dissolve; local mesh coordinates, no screen-space fade.
float np1160RelayHash(float3 p){p=fract(p*0.1031f);p+=dot(p,p.yzx+33.33f);return fract((p.x+p.y)*p.z);}
float np1160RelayNoise(float3 p){
    float3 i=floor(p),f=fract(p);f=f*f*(3.0f-2.0f*f);
    return mix(mix(mix(np1160RelayHash(i),np1160RelayHash(i+float3(1,0,0)),f.x),
        mix(np1160RelayHash(i+float3(0,1,0)),np1160RelayHash(i+float3(1,1,0)),f.x),f.y),
        mix(mix(np1160RelayHash(i+float3(0,0,1)),np1160RelayHash(i+float3(1,0,1)),f.x),
        mix(np1160RelayHash(i+float3(0,1,1)),np1160RelayHash(i+float3(1,1,1)),f.x),f.y),f.z);
}
fragment float4 np1160EnemyHullFragment(FighterSourceRaster431 in [[stage_in]],
    texture2d<float> originalBaseColor [[texture(0)]],constant float &relayProgress [[buffer(3)]],constant float4* searchlights [[buffer(13)]],constant float4& sourceLighting [[buffer(15)]],constant float4& sourceSun [[buffer(16)]]){
    constexpr sampler originalSampler(address::clamp_to_edge,filter::linear);
    float4 base=in.color*originalBaseColor.sample(originalSampler,in.uv);float3 n=normalize(in.eyeNormal),view=normalize(-in.eyePosition);
    float3 light=length(sourceSun.xyz)>.001f?normalize(sourceSun.xyz):normalize(float3(-.6f,.8f,1.4f));
    float d=max(0.f,dot(n,light)),band=np1160SourceBand60(d,sourceSun.w>.5f,sourceLighting);
    float rim=.10f*smoothstep(.72f,.86f,1.f-max(0.f,dot(n,view)))*smoothstep(.10f,.30f,d);
    float4 color=float4(clamp(base.rgb*(band+rim)+np1160SourceExtra106(base.rgb,n,light,view,sourceLighting),0.f,1.f),base.a);
    if(searchlights[0].w>.5f){constexpr sampler smp(address::clamp_to_edge,filter::linear);
        float3 material=max((in.color*originalBaseColor.sample(smp,in.uv)).rgb,float3(.13f));
        color.rgb=clamp(color.rgb+np1160SearchlightRadiance(searchlights,in.eyePosition,normalize(in.eyeNormal),normalize(-in.eyePosition),material),0.f,1.f);}

    if(relayProgress>0.0f){
        float u=clamp(relayProgress-1.0f,0.0f,1.0f),f=np1160RelayNoise(in.localPosition*10.0f)*0.65f+np1160RelayNoise(in.localPosition*27.0f)*0.35f;
        float threshold=mix(.94f,-.16f,smoothstep(0.0f,.95f,u));
        if(f<threshold)discard_fragment();
        float edge=(1.0f-smoothstep(0.0f,.105f,f-threshold))*(1.0f-smoothstep(.82f,1.0f,u));
        color.rgb=clamp(color.rgb+edge*float3(.42f,1.7f,3.8f)*1.45f,0.0f,1.0f);
    }
    return color;
}
#endif

#if NP1160_NATIVE_CORE
struct StartupCraftV1160{float4 position [[position]];float2 uv;float4 lit;};
vertex StartupCraftV1160 np1160StartupCraftVertex(uint id [[vertex_id]],device const float* packed [[buffer(0)]],
    constant FighterSourceUniform431& scene [[buffer(1)]],constant float4& key [[buffer(2)]]){
    uint i=id*12u;float4 p=float4(packed[i],packed[i+1],packed[i+2],1.f);
    float3 n=normalize((scene.eyeView*scene.model*float4(packed[i+3],packed[i+4],packed[i+5],0.f)).xyz);
    float3 eye=(scene.eyeView*scene.model*p).xyz;
    float4 color=float4(packed[i+6],packed[i+7],packed[i+8],packed[i+9]);
    float3 l=normalize(key.xyz),fill=normalize(float3(1.f,-.3f,.45f)),v=normalize(-eye);
    float ndl=max(0.f,dot(n,l)),ndf=max(0.f,dot(n,fill)),ndh=max(0.f,dot(n,normalize(l+v)));
    float3 lit=color.rgb*(float3(.2f)+float3(.17f,.18f,.21f)+float3(.90f,.95f,1.f)*ndl+float3(.3f,.21f,.15f)*ndf);
    if(ndl>0.f)lit+=float3(.16f,.19f,.21f)*float3(.82f,.88f,1.f)*pow(ndh,24.f);
    StartupCraftV1160 out;out.position=scene.mvp*p;out.uv=float2(packed[i+10],packed[i+11]);out.lit=float4(clamp(lit,0.f,1.f),color.a);return out;
}
fragment float4 np1160StartupCraftFragment(StartupCraftV1160 in [[stage_in]],texture2d<float> skin [[texture(0)]]){
    constexpr sampler tex(address::clamp_to_edge,filter::linear);
    return in.lit*skin.sample(tex,in.uv);
}
#endif
