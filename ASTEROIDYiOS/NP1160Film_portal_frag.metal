// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float3x3 R;
    packed_float3 loc;
    float focal;
    float time;
    float power;
    float surface;
    float4 npOrientation1160;
};

struct np1160FilmPortalFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmPortalFragment_in
{
    float3 N [[user(locn0)]];
    float3 P [[user(locn1)]];
    float2 uv [[user(locn2)]];
};

fragment np1160FilmPortalFragment_out np1160FilmPortalFragment(np1160FilmPortalFragment_in in [[stage_in]], constant SolarFilmU1160& _63 [[buffer(0)]], texture2d<float> grain [[texture(6)]], texture2d<float> clr [[texture(13)]], texture2d<float> nm [[texture(15)]], sampler grainSmplr [[sampler(6)]], sampler clrSmplr [[sampler(13)]], sampler nmSmplr [[sampler(15)]])
{
    np1160FilmPortalFragment_out out = {};
    do
    {
        if (_63.surface > 0.5)
        {
            float _80 = length(in.uv);
            if (_80 > 1.01499998569488525390625)
            {
                discard_fragment();
            }
            float _93 = precise::atan2(in.uv.y, in.uv.x);
            float _113 = ((4.0 * _80) - (1.13999998569488525390625 * _63.time)) + (0.23000000417232513427734375 * sin((4.0 * _93) + (5.0 * _80)));
            float _411 = cos(_113);
            float _413 = sin(_113);
            float2 _117 = float2x2(float2(_411, _413), float2(-_413, _411)) * in.uv;
            float _159 = (((grain.sample(grainSmplr, (((_117 * 8.0) + float2(_63.time * 0.7400000095367431640625)) * float2(0.0009765625)), level(0.0)).x * 0.5099999904632568359375) + (grain.sample(grainSmplr, (((_117 * 22.0) - float2(_63.time)) * float2(0.0009765625)), level(0.0)).x * 0.2899999916553497314453125)) + (grain.sample(grainSmplr, ((_117 * 47.0) * float2(0.0009765625)), level(0.0)).x * 0.14000000059604644775390625)) + (grain.sample(grainSmplr, ((_117 * 127.0) * float2(0.0009765625)), level(0.0)).x * 0.0599999986588954925537109375);
            out.col = float4(float3(0.0007999999797903001308441162109375, 0.0030000000260770320892333984375, 0.0089999996125698089599609375) + (((((float3(0.0030000000260770320892333984375, 0.083999998867511749267578125, 0.416999995708465576171875) * ((powr(0.5 + (0.5 * sin((((26.0 * _80) + (5.0 * sin((_93 * 3.0) + (_80 * 7.0)))) + (12.0 * _159)) - (4.0 * _63.time))), 5.0) * _159) + (powr(_159, 4.0) * 2.0))) * (0.20999999344348907470703125 + _80)) + (float3(0.02700000070035457611083984375, 0.319999992847442626953125, 0.939999997615814208984375) * exp(abs(_80 - 0.949999988079071044921875) * (-28.0)))) + (float3(0.5, 0.829999983310699462890625, 1.0) * (((2.0 * exp(_80 * (-41.0))) + (0.0040000001899898052215576171875 / (_80 + 0.014999999664723873138427734375))) + (0.4000000059604644775390625 * powr(_159, 9.0))))) * _63.power), 1.0);
            break;
        }
        float4 _264 = clr.sample(clrSmplr, in.uv);
        float3 _285 = fast::normalize(in.N + ((_63.R * (nm.sample(nmSmplr, in.uv).xyz - float3(0.5))) * 0.4900000095367431640625));
        float3 _293 = _63.R * float3(0.441298186779022216796875, 0.558377325534820556640625, -0.702474653720855712890625);
        float3 _298 = fast::normalize(-in.P);
        float _342 = _264.z;
        float _344 = _264.x;
        out.col = float4((((powr(_264.xyz, float3(2.46000003814697265625)) * (0.23999999463558197021484375 + (1.32000005245208740234375 * fast::clamp(dot(_285, _293), 0.0, 1.0)))) + (float3(0.579999983310699462890625, 0.4639999866485595703125, 0.3016000092029571533203125) * powr(fast::clamp(dot(fast::normalize(_293 + _298), _285), 0.0, 1.0), 32.0))) + ((((float3(0.034000001847743988037109375, 0.319999992847442626953125, 1.0) * (_63.power + 0.23000000417232513427734375)) * smoothstep(0.189999997615814208984375, 0.62000000476837158203125, _342 - _344)) * 1.7000000476837158203125) + ((float3(1.0, 0.23999999463558197021484375, 0.017999999225139617919921875) * smoothstep(0.2800000011920928955078125, 0.64999997615814208984375, _344 - _342)) * 0.670000016689300537109375))) + ((float3(0.01400000043213367462158203125, 0.119999997317790985107421875, 0.430000007152557373046875) * _63.power) * powr(1.0 - fast::clamp(dot(_285, _298), 0.0, 1.0), 3.0)), 1.0);
        break;
    } while(false);
    return out;
}

