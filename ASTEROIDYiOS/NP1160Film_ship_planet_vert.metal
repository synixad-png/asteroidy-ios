// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float3x3 R;
    packed_float3 loc;
    float focal;
    float portalStrength1065;
    float portalFront1065;
    float3 portalRootA1065;
    packed_float3 portalRootB1065;
    int ship;
    float time;
    float boost;
    float power;
    float3 e1;
    float3 e2;
    float4 npOrientation1160;
};

struct np1160FilmShipPlanetVertex_out
{
    float3 W [[user(locn0)]];
    float3 N [[user(locn1)]];
    float3 P [[user(locn2)]];
    float3 C [[user(locn3)]];
    float2 U [[user(locn4)]];
    float2 O [[user(locn5)]];
    float3 portalRootViewA1065 [[user(locn6)]];
    float3 portalRootViewB1065 [[user(locn7)]];
    float4 gl_Position [[position]];
};

struct np1160FilmShipPlanetVertex_in
{
    float3 pos [[attribute(0)]];
    float3 nor [[attribute(1)]];
    float3 colour [[attribute(2)]];
    float2 st [[attribute(3)]];
    float2 occ [[attribute(4)]];
};

vertex np1160FilmShipPlanetVertex_out np1160FilmShipPlanetVertex(np1160FilmShipPlanetVertex_in in [[stage_in]], constant SolarFilmU1160& _37 [[buffer(0)]])
{
    np1160FilmShipPlanetVertex_out out = {};
    out.W = in.pos;
    out.P = (_37.R * in.pos) + float3(_37.loc);
    out.N = _37.R * in.nor;
    bool _249 = _37.ship == 1;
    bool _255;
    if (_249)
    {
        _255 = _37.portalStrength1065 > 0.0;
    }
    else
    {
        _255 = _249;
    }
    if (_255)
    {
        float _414 = in.pos.y - _37.portalFront1065;
        float _418 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_414));
        float _425 = _37.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _414)));
        float _430 = 0.310000002384185791015625 * _37.portalStrength1065;
        float _433 = (0.689999997615814208984375 * _425) - (_430 * _418);
        float _439 = _37.portalStrength1065 * _418;
        float _446 = cos(_433);
        float _448 = sin(_433);
        float _375 = 1.0 - (0.4099999964237213134765625 * _425);
        float2 _384 = (float2((_446 * in.pos.x) - (_448 * in.pos.z), (_448 * in.pos.x) + (_446 * in.pos.z)) * _375) + float2(0.310000002384185791015625 * _439, 0.25 * _425);
        float _391 = 0.38999998569488525390625 * _425;
        out.P = (_37.R * float3(_384.x, ((in.pos.y * (1.0 + _391)) + _391) + (0.100000001490116119384765625 * _439), _384.y)) + float3(_37.loc);
        float2 _491 = float2((_446 * in.nor.x) - (_448 * in.nor.z), (_448 * in.nor.x) + (_446 * in.nor.z)) / float2(_375);
        float3 _493 = in.pos + float3(0.0, 0.01200000010430812835693359375, 0.0);
        float _589 = _493.y;
        float _638 = _589 - _37.portalFront1065;
        float _642 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_638));
        float _649 = _37.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _638)));
        float _657 = (0.689999997615814208984375 * _649) - (_430 * _642);
        float _663 = _37.portalStrength1065 * _642;
        float _670 = cos(_657);
        float _672 = sin(_657);
        float _675 = _493.x;
        float _679 = _493.z;
        float2 _608 = (float2((_670 * _675) - (_672 * _679), (_672 * _675) + (_670 * _679)) * (1.0 - (0.4099999964237213134765625 * _649))) + float2(0.310000002384185791015625 * _663, 0.25 * _649);
        float _615 = 0.38999998569488525390625 * _649;
        float3 _496 = in.pos - float3(0.0, 0.01200000010430812835693359375, 0.0);
        float _700 = _496.y;
        float _749 = _700 - _37.portalFront1065;
        float _753 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_749));
        float _760 = _37.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _749)));
        float _768 = (0.689999997615814208984375 * _760) - (_430 * _753);
        float _774 = _37.portalStrength1065 * _753;
        float _781 = cos(_768);
        float _783 = sin(_768);
        float _786 = _496.x;
        float _790 = _496.z;
        float2 _719 = (float2((_781 * _786) - (_783 * _790), (_783 * _786) + (_781 * _790)) * (1.0 - (0.4099999964237213134765625 * _760))) + float2(0.310000002384185791015625 * _774, 0.25 * _760);
        float _726 = 0.38999998569488525390625 * _760;
        float3 _500 = (float3(_608.x, ((_589 * (1.0 + _615)) + _615) + (0.100000001490116119384765625 * _663), _608.y) - float3(_719.x, ((_700 * (1.0 + _726)) + _726) + (0.100000001490116119384765625 * _774), _719.y)) * float3(41.666667938232421875);
        out.N = _37.R * fast::normalize(float3(_491.x, (in.nor.y - dot(_491, _500.xz)) / fast::max(0.20000000298023223876953125, _500.y), _491.y));
        float _860 = _37.portalRootA1065.y - _37.portalFront1065;
        float _864 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_860));
        float _871 = _37.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _860)));
        float _879 = (0.689999997615814208984375 * _871) - (_430 * _864);
        float _885 = _37.portalStrength1065 * _864;
        float _892 = cos(_879);
        float _894 = sin(_879);
        float2 _830 = (float2((_892 * _37.portalRootA1065.x) - (_894 * _37.portalRootA1065.z), (_894 * _37.portalRootA1065.x) + (_892 * _37.portalRootA1065.z)) * (1.0 - (0.4099999964237213134765625 * _871))) + float2(0.310000002384185791015625 * _885, 0.25 * _871);
        float _837 = 0.38999998569488525390625 * _871;
        out.portalRootViewA1065 = (_37.R * float3(_830.x, ((_37.portalRootA1065.y * (1.0 + _837)) + _837) + (0.100000001490116119384765625 * _885), _830.y)) + float3(_37.loc);
        float _971 = _37.portalRootB1065[1] - _37.portalFront1065;
        float _975 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_971));
        float _982 = _37.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _971)));
        float _990 = (0.689999997615814208984375 * _982) - (_430 * _975);
        float _996 = _37.portalStrength1065 * _975;
        float _1003 = cos(_990);
        float _1005 = sin(_990);
        float2 _941 = (float2((_1003 * _37.portalRootB1065[0]) - (_1005 * _37.portalRootB1065[2]), (_1005 * _37.portalRootB1065[0]) + (_1003 * _37.portalRootB1065[2])) * (1.0 - (0.4099999964237213134765625 * _982))) + float2(0.310000002384185791015625 * _996, 0.25 * _982);
        float _948 = 0.38999998569488525390625 * _982;
        out.portalRootViewB1065 = (_37.R * float3(_941.x, ((_37.portalRootB1065[1] * (1.0 + _948)) + _948) + (0.100000001490116119384765625 * _996), _941.y)) + float3(_37.loc);
    }
    else
    {
        out.portalRootViewA1065 = float3(0.0);
        out.portalRootViewB1065 = float3(0.0);
    }
    out.U = in.st;
    out.O = in.occ;
    out.C = in.colour;
    out.gl_Position = float4(((out.P.xy * 2.0) * _37.focal) * float2(0.4687499701976776123046875, 1.0), out.P.z - 0.25, out.P.z);
    if (_37.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    return out;
}

