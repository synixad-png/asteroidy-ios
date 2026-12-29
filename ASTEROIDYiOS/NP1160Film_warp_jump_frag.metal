// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float time;
    float2 center;
    float velocity;
    float surge;
    float4 npOrientation1160;
};

struct np1160FilmWarpJumpFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmWarpJumpFragment_in
{
    float2 uv [[user(locn0)]];
};

fragment np1160FilmWarpJumpFragment_out np1160FilmWarpJumpFragment(np1160FilmWarpJumpFragment_in in [[stage_in]], constant SolarFilmU1160& _16 [[buffer(0)]], texture2d<float> env [[texture(7)]], sampler envSmplr [[sampler(7)]])
{
    np1160FilmWarpJumpFragment_out out = {};
    float2 _22 = in.uv - _16.center;
    float _31 = length(_22);
    float3 _188;
    _188 = float3(0.0);
    for (int _187 = 0; _187 < 12; )
    {
        _188 += env.sample(envSmplr, (in.uv + (((_22 * ((float(_187) - 5.5) * 0.0909090936183929443359375)) * _16.velocity) * (0.2700000107288360595703125 + _31))), level(0.4600000083446502685546875)).xyz;
        _187++;
        continue;
    }
    float2 _86 = _22 * float2(2.1333334445953369140625, 1.0);
    float _89 = length(_86);
    out.col = float4(((((_188 * float3(0.083333335816860198974609375)) + (float3(0.00014400000509340316057205200195312, 0.00045600000885315239429473876953125, 0.00112799997441470623016357421875) / float3(_89 + 0.004999999888241291046142578125))) + ((float3(1.0, 0.540000021457672119140625, 0.180000007152557373046875) * _16.surge) * ((0.006000000052154064178466796875 / ((_89 * _89) + 0.00200000009499490261077880859375)) + (0.37999999523162841796875 * exp((abs(_86.y) * (-100.0)) - (abs(_86.x) * 2.0)))))) + (((float3(0.699999988079071044921875, 0.819999992847442626953125, 1.0) * _16.surge) * exp(((-_89) * _89) * 351.0)) * 12.0)) * (1.0 - (0.38999998569488525390625 * smoothstep(0.38999998569488525390625, 1.17999994754791259765625, _89))), 1.0);
    return out;
}

