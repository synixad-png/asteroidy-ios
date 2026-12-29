// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct np1160FilmCompositeFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmCompositeFragment_in
{
    float2 uv [[user(locn0)]];
};

fragment np1160FilmCompositeFragment_out np1160FilmCompositeFragment(np1160FilmCompositeFragment_in in [[stage_in]], texture2d<float> env [[texture(7)]], texture2d<float> vapor [[texture(13)]], sampler envSmplr [[sampler(7)]], sampler vaporSmplr [[sampler(13)]])
{
    np1160FilmCompositeFragment_out out = {};
    float4 _19 = vapor.sample(vaporSmplr, in.uv);
    out.col = float4((env.sample(envSmplr, in.uv).xyz * (1.0 - _19.w)) + _19.xyz, 1.0);
    return out;
}

