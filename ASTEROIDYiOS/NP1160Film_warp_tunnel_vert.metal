// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float3x3 cam;
    packed_float3 eye;
    float focal;
    float time;
    float surge;
    float4 npOrientation1160;
};

struct np1160FilmWarpTunnelVertex_out
{
    float3 Q [[user(locn0)]];
    float3 P [[user(locn1)]];
    float2 uv [[user(locn2)]];
    float4 gl_Position [[position]];
};

struct np1160FilmWarpTunnelVertex_in
{
    float3 pos [[attribute(0)]];
    float2 ring [[attribute(1)]];
};

vertex np1160FilmWarpTunnelVertex_out np1160FilmWarpTunnelVertex(np1160FilmWarpTunnelVertex_in in [[stage_in]], constant SolarFilmU1160& _14 [[buffer(0)]])
{
    np1160FilmWarpTunnelVertex_out out = {};
    out.P = _14.cam * (in.pos - float3(_14.eye));
    out.Q = in.pos;
    out.uv = in.ring;
    out.gl_Position = float4(((out.P.xy * 2.0) * _14.focal) * float2(0.4687499701976776123046875, 1.0), out.P.z - 0.25, out.P.z);
    if (_14.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    return out;
}

