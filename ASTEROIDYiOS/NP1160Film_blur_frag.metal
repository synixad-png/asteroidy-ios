// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float time;
    float blur;
    float4 npOrientation1160;
};

struct np1160FilmBlurFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmBlurFragment_in
{
    float2 uv [[user(locn0)]];
};

fragment np1160FilmBlurFragment_out np1160FilmBlurFragment(np1160FilmBlurFragment_in in [[stage_in]], constant SolarFilmU1160& _21 [[buffer(0)]], texture2d<float> env [[texture(7)]], sampler envSmplr [[sampler(7)]])
{
    np1160FilmBlurFragment_out out = {};
    out.col = float4(env.sample(envSmplr, in.uv, level(_21.blur)).xyz, 1.0);
    return out;
}

