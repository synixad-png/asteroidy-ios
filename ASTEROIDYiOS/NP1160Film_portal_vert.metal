// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float3x3 R;
    packed_float3 loc;
    float focal;
    float time;
    float power;
    float surface;
    float4 npOrientation1160;
};

struct np1160FilmPortalVertex_out
{
    float3 N [[user(locn0)]];
    float3 P [[user(locn1)]];
    float2 uv [[user(locn2)]];
    float4 gl_Position [[position]];
};

struct np1160FilmPortalVertex_in
{
    float3 pos [[attribute(0)]];
    float3 nor [[attribute(1)]];
    float2 st [[attribute(2)]];
};

vertex np1160FilmPortalVertex_out np1160FilmPortalVertex(np1160FilmPortalVertex_in in [[stage_in]], constant SolarFilmU1160& _14 [[buffer(0)]])
{
    np1160FilmPortalVertex_out out = {};
    out.P = (_14.R * in.pos) + float3(_14.loc);
    out.N = _14.R * in.nor;
    out.uv = in.st;
    out.gl_Position = float4(((out.P.xy * 2.0) * _14.focal) * float2(0.4687499701976776123046875, 1.0), out.P.z - 0.25, out.P.z);
    if (_14.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    return out;
}

