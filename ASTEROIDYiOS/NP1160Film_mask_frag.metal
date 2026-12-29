// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct np1160FilmMaskFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmMaskFragment_in
{
    float2 uv [[user(locn0)]];
};

fragment np1160FilmMaskFragment_out np1160FilmMaskFragment(np1160FilmMaskFragment_in in [[stage_in]], depth2d<float> depthTex [[texture(1)]], sampler depthTexSmplr [[sampler(1)]])
{
    np1160FilmMaskFragment_out out = {};
    float _24 = step(0.99999988079071044921875, float4(depthTex.sample(depthTexSmplr, in.uv)).x);
    out.col = float4(_24, _24, _24, 1.0);
    return out;
}

