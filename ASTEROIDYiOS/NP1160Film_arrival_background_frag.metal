// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float time;
    float3 eye;
    float3x3 cam;
    float focal;
    float4 npOrientation1160;
};

struct np1160FilmArrivalBackgroundFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmArrivalBackgroundFragment_in
{
    float2 uv [[user(locn0)]];
};

fragment np1160FilmArrivalBackgroundFragment_out np1160FilmArrivalBackgroundFragment(np1160FilmArrivalBackgroundFragment_in in [[stage_in]], constant SolarFilmU1160& _14 [[buffer(0)]], texture2d<float> grain [[texture(6)]], sampler grainSmplr [[sampler(6)]])
{
    np1160FilmArrivalBackgroundFragment_out out = {};
    float3 _40 = transpose(_14.cam) * fast::normalize(float3((in.uv - float2(0.5)) * float2(2.1333334445953369140625, 1.0), _14.focal));
    float _47 = _40.y;
    float _50 = _40.x;
    float _54 = _40.z;
    float2 _56 = float2(precise::atan2(_47, _50), asin(_54));
    float2 _60 = _56 * 139.0;
    float4 _75 = grain.sample(grainSmplr, ((floor(_60) + float2(0.5)) * float2(0.0009765625)), level(0.0));
    float2 _87 = (fract(_60) - float2(0.14000000059604644775390625)) - (_75.xy * 0.7200000286102294921875);
    float _141 = ((grain.sample(grainSmplr, (_56 * 0.0529999993741512298583984375), level(0.0)).x * 0.550000011920928955078125) + (grain.sample(grainSmplr, (_56 * 0.143999993801116943359375), level(0.0)).x * 0.2700000107288360595703125)) + (grain.sample(grainSmplr, (_56 * 0.449999988079071044921875), level(0.0)).x * 0.180000007152557373046875);
    out.col = float4((float3(0.000600000028498470783233642578125, 0.0010999999940395355224609375, 0.00260000000707805156707763671875) + (((float3(0.007000000216066837310791015625, 0.01600000075995922088623046875, 0.0280000008642673492431640625) * exp(abs((_54 - (0.3300000131130218505859375 * _50)) + (0.12999999523162841796875 * _47)) * (-4.0))) * _141) * _141)) + ((float3(0.7400000095367431640625, 0.819999992847442626953125, 1.0) * (smoothstep(0.87999999523162841796875, 1.0, _75.z) * exp(dot(_87, _87) * (-77.0)))) * 0.14000000059604644775390625), 1.0);
    return out;
}

