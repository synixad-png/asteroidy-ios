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
    float4 npOrientation1160;
};

struct np1160FilmCanyonVertex_out
{
    float3 X [[user(locn0)]];
    float3 N [[user(locn1)]];
    float3 D [[user(locn2)]];
    float3 P [[user(locn3)]];
    float4 gl_Position [[position]];
};

struct np1160FilmCanyonVertex_in
{
    float3 pos [[attribute(0)]];
    float3 nor [[attribute(1)]];
    float3 data [[attribute(2)]];
};

vertex np1160FilmCanyonVertex_out np1160FilmCanyonVertex(np1160FilmCanyonVertex_in in [[stage_in]], constant SolarFilmU1160& _24 [[buffer(0)]])
{
    np1160FilmCanyonVertex_out out = {};
    out.X = in.pos;
    out.N = in.nor;
    out.D = in.data;
    out.P = (_24.R * in.pos) + float3(_24.loc);
    out.gl_Position = float4(((out.P.xy * 2.0) * _24.focal) * float2(0.4687499701976776123046875, 1.0), out.P.z - 0.25, out.P.z);
    if (_24.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    return out;
}

