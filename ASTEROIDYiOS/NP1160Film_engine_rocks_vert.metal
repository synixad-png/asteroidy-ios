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
    float time;
    float boost;
    float4 npOrientation1160;
};

struct np1160FilmEngineRocksVertex_out
{
    float3 N [[user(locn0)]];
    float3 P [[user(locn1)]];
    float3 U [[user(locn2)]];
    int K [[user(locn3)]];
    float4 gl_Position [[position]];
};

struct np1160FilmEngineRocksVertex_in
{
    float3 pos [[attribute(0)]];
    float3 nor [[attribute(1)]];
    float kind [[attribute(2)]];
};

vertex np1160FilmEngineRocksVertex_out np1160FilmEngineRocksVertex(np1160FilmEngineRocksVertex_in in [[stage_in]], constant SolarFilmU1160& _36 [[buffer(0)]])
{
    np1160FilmEngineRocksVertex_out out = {};
    out.P = (_36.R * in.pos) + float3(_36.loc);
    out.N = _36.R * in.nor;
    out.K = int(in.kind);
    out.U = in.pos;
    bool _253 = out.K < 2;
    bool _259;
    if (_253)
    {
        _259 = _36.portalStrength1065 > 0.0;
    }
    else
    {
        _259 = _253;
    }
    if (_259)
    {
        float _380 = in.pos.y - _36.portalFront1065;
        float _384 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_380));
        float _391 = _36.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _380)));
        float _396 = 0.310000002384185791015625 * _36.portalStrength1065;
        float _399 = (0.689999997615814208984375 * _391) - (_396 * _384);
        float _405 = _36.portalStrength1065 * _384;
        float _412 = cos(_399);
        float _414 = sin(_399);
        float _341 = 1.0 - (0.4099999964237213134765625 * _391);
        float2 _350 = (float2((_412 * in.pos.x) - (_414 * in.pos.z), (_414 * in.pos.x) + (_412 * in.pos.z)) * _341) + float2(0.310000002384185791015625 * _405, 0.25 * _391);
        float _357 = 0.38999998569488525390625 * _391;
        out.P = (_36.R * float3(_350.x, ((in.pos.y * (1.0 + _357)) + _357) + (0.100000001490116119384765625 * _405), _350.y)) + float3(_36.loc);
        float2 _457 = float2((_412 * in.nor.x) - (_414 * in.nor.z), (_414 * in.nor.x) + (_412 * in.nor.z)) / float2(_341);
        float3 _459 = in.pos + float3(0.0, 0.01200000010430812835693359375, 0.0);
        float _555 = _459.y;
        float _604 = _555 - _36.portalFront1065;
        float _608 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_604));
        float _615 = _36.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _604)));
        float _623 = (0.689999997615814208984375 * _615) - (_396 * _608);
        float _629 = _36.portalStrength1065 * _608;
        float _636 = cos(_623);
        float _638 = sin(_623);
        float _641 = _459.x;
        float _645 = _459.z;
        float2 _574 = (float2((_636 * _641) - (_638 * _645), (_638 * _641) + (_636 * _645)) * (1.0 - (0.4099999964237213134765625 * _615))) + float2(0.310000002384185791015625 * _629, 0.25 * _615);
        float _581 = 0.38999998569488525390625 * _615;
        float3 _462 = in.pos - float3(0.0, 0.01200000010430812835693359375, 0.0);
        float _666 = _462.y;
        float _715 = _666 - _36.portalFront1065;
        float _719 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_715));
        float _726 = _36.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _715)));
        float _734 = (0.689999997615814208984375 * _726) - (_396 * _719);
        float _740 = _36.portalStrength1065 * _719;
        float _747 = cos(_734);
        float _749 = sin(_734);
        float _752 = _462.x;
        float _756 = _462.z;
        float2 _685 = (float2((_747 * _752) - (_749 * _756), (_749 * _752) + (_747 * _756)) * (1.0 - (0.4099999964237213134765625 * _726))) + float2(0.310000002384185791015625 * _740, 0.25 * _726);
        float _692 = 0.38999998569488525390625 * _726;
        float3 _466 = (float3(_574.x, ((_555 * (1.0 + _581)) + _581) + (0.100000001490116119384765625 * _629), _574.y) - float3(_685.x, ((_666 * (1.0 + _692)) + _692) + (0.100000001490116119384765625 * _740), _685.y)) * float3(41.666667938232421875);
        out.N = _36.R * fast::normalize(float3(_457.x, (in.nor.y - dot(_457, _466.xz)) / fast::max(0.20000000298023223876953125, _466.y), _457.y));
    }
    out.gl_Position = float4(((out.P.xy * 2.0) * _36.focal) * float2(0.4687499701976776123046875, 1.0), out.P.z - 0.25, out.P.z);
    if (_36.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    return out;
}

