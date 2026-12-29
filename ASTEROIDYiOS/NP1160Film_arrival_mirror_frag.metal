// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float3x3 faceBasis;
    float4 npOrientation1160;
};

struct np1160FilmArrivalMirrorFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmArrivalMirrorFragment_in
{
    float2 uv [[user(locn0)]];
};

fragment np1160FilmArrivalMirrorFragment_out np1160FilmArrivalMirrorFragment(np1160FilmArrivalMirrorFragment_in in [[stage_in]], constant SolarFilmU1160& _53 [[buffer(0)]], texture2d<float> space [[texture(1)]], sampler spaceSmplr [[sampler(1)]])
{
    np1160FilmArrivalMirrorFragment_out out = {};
    float3 _71 = fast::normalize(_53.faceBasis * float3((in.uv * 2.0) - float2(1.0), 1.0));
    float _90 = length(_71 - float3(-0.24956534802913665771484375, 0.952539503574371337890625, -0.17431472241878509521484375));
    out.col = float4(fast::clamp(((space.sample(spaceSmplr, float2(0.5 + (precise::atan2(_71.x, _71.y) * 0.15915493667125701904296875), 0.310000002384185791015625 - (asin(_71.z) * 0.63661992549896240234375))).xyz * float3(0.87000000476837158203125, 0.910000026226043701171875, 0.980000019073486328125)) * 1.2799999713897705078125) + (float3(1.0, 0.709999978542327880859375, 0.4600000083446502685546875) * ((0.319999992847442626953125 * exp(_90 * (-27.0))) + (1.10000002384185791015625 * (1.0 - smoothstep(0.0170000009238719940185546875, 0.0199999995529651641845703125, _90))))), float3(0.0), float3(1.0)), 1.0);
    return out;
}

