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
#define NP_STATIC_NODE f.node
#define NP_STATIC_NODE_NORMAL f.nodeNormal
#define NP_STATIC_VARYING StaticVarying
#define NP_STATIC_SLOT 
#include "NP1160StaticGLBVertexBody.metalh"
#undef NP_STATIC_SLOT
#undef NP_STATIC_VARYING
#undef NP_STATIC_NODE_NORMAL
#undef NP_STATIC_NODE
}
fragment float4 np1160StaticFragment(StaticVarying in [[stage_in]],bool front [[front_facing]],
    constant StaticFrame &f [[buffer(1)]],constant StaticMaterial &m [[buffer(3)]],
    texture2d<float> tBase [[texture(0)]],texture2d<float> tOrm [[texture(1)]],
    texture2d<float> tNormal [[texture(2)]],texture2d<float> tAO [[texture(3)]],
    texture2d<float> tEmission [[texture(4)]],depth2d<float> shadowMap [[texture(5)]],
    texture2d<float> panorama [[texture(6)]],texturecube<float> mirrorCube [[texture(7)]],texture2d<float> mirrorObjects [[texture(8)]],
    texture2d<float> cargoEnvironment [[texture(9)]],texture2d<float> cargoBrdf [[texture(10)]],constant float4* relayLights [[buffer(11)]],constant float4* burrow [[buffer(12)]],constant float4* searchlights [[buffer(13)]],constant float4* portal [[buffer(14)]]) {
#include "NP1160StaticGLBFragmentBody.metalh"
}

// Ordered armor-tile palette over the original shared shader bodies.
struct EclipseBatchPose { float4x4 node,nodeNormal; };
struct EclipseBatchVarying {
    float4 position [[position]];
    float3 eye,normal;
    float4 shadowPosition;
    float2 uv;
    float3 localPosition,nodeOrigin;
    float localNormalZ;
    uint slot [[flat]];
};
vertex EclipseBatchVarying np1160EclipseBatchVertex(uint id [[vertex_id]],uint instance [[instance_id]],
    const device float *vertices [[buffer(0)]],
    constant StaticFrame &f [[buffer(1)]],const device float4x4 *world [[buffer(2)]],const device float *delta [[buffer(4)]],constant float* curve [[buffer(5)]], const device EclipseBatchPose* poses [[buffer(6)]], const device ushort* slots [[buffer(7)]]) {
#define NP_STATIC_NODE poses[slot].node
#define NP_STATIC_NODE_NORMAL poses[slot].nodeNormal
#define NP_STATIC_VARYING EclipseBatchVarying
#define NP_STATIC_SLOT o.slot=slot;
    uint slot=uint(slots[id]);
#include "NP1160StaticGLBVertexBody.metalh"
#undef NP_STATIC_SLOT
#undef NP_STATIC_VARYING
#undef NP_STATIC_NODE_NORMAL
#undef NP_STATIC_NODE
}
fragment float4 np1160EclipseBatchFragment(EclipseBatchVarying in [[stage_in]],bool front [[front_facing]],
    constant StaticFrame &f [[buffer(1)]],const device StaticMaterial *materials [[buffer(3)]],
    texture2d<float> tBase [[texture(0)]],texture2d<float> tOrm [[texture(1)]],
    texture2d<float> tNormal [[texture(2)]],texture2d<float> tAO [[texture(3)]],
    texture2d<float> tEmission [[texture(4)]],depth2d<float> shadowMap [[texture(5)]],
    texture2d<float> panorama [[texture(6)]],texturecube<float> mirrorCube [[texture(7)]],texture2d<float> mirrorObjects [[texture(8)]],
    texture2d<float> cargoEnvironment [[texture(9)]],texture2d<float> cargoBrdf [[texture(10)]],constant float4* relayLights [[buffer(11)]],constant float4* burrow [[buffer(12)]],constant float4* searchlights [[buffer(13)]],constant float4* portal [[buffer(14)]]) {
    StaticMaterial m=materials[in.slot];
#include "NP1160StaticGLBFragmentBody.metalh"
}
#endif
