// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float time;
    float3x3 cam;
    packed_float3 eye;
    float focal;
    float4 npOrientation1160;
};

struct np1160FilmArrivalSmokeFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmArrivalSmokeFragment_in
{
    float2 uv [[user(locn0)]];
};

fragment np1160FilmArrivalSmokeFragment_out np1160FilmArrivalSmokeFragment(np1160FilmArrivalSmokeFragment_in in [[stage_in]], constant SolarFilmU1160& _61 [[buffer(0)]], texture2d<float> grain [[texture(6)]], texture3d<float> ash [[texture(13)]], depth2d<float> depth [[texture(14)]], sampler grainSmplr [[sampler(6)]], sampler ashSmplr [[sampler(13)]], sampler depthSmplr [[sampler(14)]])
{
    np1160FilmArrivalSmokeFragment_out out = {};
    float3 _87 = transpose(_61.cam) * fast::normalize(float3((in.uv - float2(0.5)) * float2(2.1333334445953369140625, 1.0), _61.focal));
    float4 _97 = float4(depth.sample(depthSmplr, in.uv));
    float4 _117 = grain.sample(grainSmplr, (in.uv * float2(0.7799999713897705078125, 0.3650000095367431640625)), level(0.0));
    float _118 = _117.x;
    float3 _133 = float3(_61.eye) + float3(0.0, 0.0, 94.5);
    float _137 = dot(_133, _87);
    float _138 = -_137;
    float _143 = length(cross(_133, _87));
    float3 _506;
    float _508;
    if ((_138 > 0.0) && (_143 < 96.0))
    {
        float _162 = fast::max(0.0, _138 - sqrt(fast::max(0.0, 9216.0 - (_143 * _143))));
        float _172 = fast::clamp(fast::min(17.0 - _137, 0.125 / (fast::max(9.9999999747524270787835121154785e-07, 1.0 - _97.x) * (_61.cam * _87).z)) - _162, 0.0, 76.0);
        float _173 = _172 * 0.0588235296308994293212890625;
        float3 _507;
        float _509;
        _509 = 0.0;
        _507 = float3(0.0);
        for (int _505 = 0; _505 < 17; )
        {
            float3 _197 = _133 + (_87 * (_162 + ((float(_505) + _118) * _173)));
            float3 _212 = (_197 * float3(0.0240000002086162567138671875, 0.0240000002086162567138671875, 0.0439999997615814208984375)) + float3(_61.time * 0.0030000000260770320892333984375, 0.0, 0.0);
            float4 _480 = ash.sample(ashSmplr, _212, level(0.0));
            float _481 = _480.x;
            float _495 = (0.699999988079071044921875 * _481) + (0.300000011920928955078125 * ash.sample(ashSmplr, ((_212 * 3.7999999523162841796875) + float3(0.0900000035762786865234375 * _481)), level(0.0)).x);
            float _226 = (length(_197) - 89.5) * 0.3448275625705718994140625;
            float _271 = (1.0 - _509) * (1.0 - exp((_172 * (-0.0056470590643584728240966796875)) * (smoothstep(0.449999988079071044921875, 0.839999973773956298828125, _495) * exp(-(_226 * _226)))));
            _509 += _271;
            _507 += ((mix(float3(0.026000000536441802978515625, 0.02300000004470348358154296875, 0.0320000015199184417724609375), float3(0.25, 0.2750000059604644775390625, 0.314999997615814208984375), float3(smoothstep(-0.37000000476837158203125, 0.64999997615814208984375, dot(fast::normalize(_197), float3(0.441298186779022216796875, 0.702474653720855712890625, 0.558377325534820556640625))))) * (0.3499999940395355224609375 + (1.12000000476837158203125 * _495))) * _271);
            _505++;
            continue;
        }
        _508 = _509;
        _506 = _507;
    }
    else
    {
        _508 = 0.0;
        _506 = float3(0.0);
    }
    out.col = float4(fast::clamp(_506, float3(0.0), float3(2.0)), fast::clamp(_508, 0.0, 1.0));
    return out;
}

