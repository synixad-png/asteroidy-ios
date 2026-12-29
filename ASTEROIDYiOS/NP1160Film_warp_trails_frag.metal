// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct np1160FilmWarpTrailsFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmWarpTrailsFragment_in
{
    float2 u [[user(locn0)]];
    float3 color [[user(locn1)]];
};

fragment np1160FilmWarpTrailsFragment_out np1160FilmWarpTrailsFragment(np1160FilmWarpTrailsFragment_in in [[stage_in]])
{
    np1160FilmWarpTrailsFragment_out out = {};
    out.col = float4((in.color * (1.0 - abs(in.u.y))) * sin(in.u.x * 3.141592502593994140625), 1.0);
    return out;
}

