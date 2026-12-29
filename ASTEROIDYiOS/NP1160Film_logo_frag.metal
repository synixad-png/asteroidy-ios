// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float white;
    float opacity;
    float4 npOrientation1160;
    float4 npViewport1160;
};

struct np1160FilmLogoFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmLogoFragment_in
{
    float2 uv [[user(locn0)]];
};

fragment np1160FilmLogoFragment_out np1160FilmLogoFragment(np1160FilmLogoFragment_in in [[stage_in]], constant SolarFilmU1160& _74 [[buffer(0)]], texture2d<float> logo [[texture(1)]], sampler logoSmplr [[sampler(1)]])
{
    np1160FilmLogoFragment_out out = {};
    bool _16 = any(in.uv < float2(0.0));
    bool _25;
    if (!_16)
    {
        _25 = any(in.uv > float2(1.0));
    }
    else
    {
        _25 = _16;
    }
    if (_25)
    {
        discard_fragment();
    }
    float2 _40 = ((in.uv - float2(0.5)) * float2(2.01680660247802734375, 3.260869503021240234375)) + float2(0.5);
    _40.y = 1.0 - _40.y;
    bool _54 = all(_40 >= float2(0.0));
    bool _60;
    if (_54)
    {
        _60 = all(_40 <= float2(1.0));
    }
    else
    {
        _60 = _54;
    }
    float4 _105;
    if (_60)
    {
        _105 = logo.sample(logoSmplr, _40);
    }
    else
    {
        _105 = float4(0.0);
    }
    out.col = float4(mix(float3(_74.white), _105.xyz, float3(_105.w * _74.opacity)), 1.0);
    return out;
}

