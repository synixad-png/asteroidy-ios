// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float portalStrength1065;
    float portalFront1065;
    float3 portalRootA1065;
    float3 portalRootB1065;
    float3x3 portalModel1065;
    packed_float3 portalOrigin1065;
    float focal;
    float time;
    float3 A;
    packed_float3 B;
    float engine;
    float fade;
    float flash;
    float2 sun;
    int escortCount1088;
    float3 escortJet1088[12];
    float4 escortPower1088[12];
    float4 npOrientation1160;
    float4 npViewport1160;
};

struct np1160FilmFinishVertex_out
{
    float2 uv [[user(locn0)]];
    float3 portalJetA1065 [[user(locn1)]];
    float3 portalJetB1065 [[user(locn2)]];
    float4 gl_Position [[position]];
};

vertex np1160FilmFinishVertex_out np1160FilmFinishVertex(constant SolarFilmU1160& _39 [[buffer(0)]], uint gl_VertexIndex [[vertex_id]])
{
    np1160FilmFinishVertex_out out = {};
    out.portalJetA1065 = float3(0.0);
    out.portalJetB1065 = float3(0.0);
    if (_39.portalStrength1065 > 0.0)
    {
        float _375 = _39.portalRootA1065.y - _39.portalFront1065;
        float _379 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_375));
        float _386 = _39.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _375)));
        float _391 = 0.310000002384185791015625 * _39.portalStrength1065;
        float _394 = (0.689999997615814208984375 * _386) - (_391 * _379);
        float _400 = _39.portalStrength1065 * _379;
        float _407 = cos(_394);
        float _409 = sin(_394);
        float2 _345 = (float2((_407 * _39.portalRootA1065.x) - (_409 * _39.portalRootA1065.z), (_409 * _39.portalRootA1065.x) + (_407 * _39.portalRootA1065.z)) * (1.0 - (0.4099999964237213134765625 * _386))) + float2(0.310000002384185791015625 * _400, 0.25 * _386);
        float _352 = 0.38999998569488525390625 * _386;
        float3 _300 = (_39.portalModel1065 * float3(_345.x, ((_39.portalRootA1065.y * (1.0 + _352)) + _352) + (0.100000001490116119384765625 * _400), _345.y)) + float3(_39.portalOrigin1065);
        float _307 = _300.z;
        out.portalJetA1065 = float3((_300.xy * _39.focal) / float2(_307), _307 / _39.focal);
        float _515 = _39.portalRootB1065.y - _39.portalFront1065;
        float _519 = 1.0 - smoothstep(0.0, 1.10000002384185791015625, abs(_515));
        float _526 = _39.portalStrength1065 * (0.300000011920928955078125 + (0.699999988079071044921875 * smoothstep(-0.85000002384185791015625, 0.60000002384185791015625, _515)));
        float _534 = (0.689999997615814208984375 * _526) - (_391 * _519);
        float _540 = _39.portalStrength1065 * _519;
        float _547 = cos(_534);
        float _549 = sin(_534);
        float2 _485 = (float2((_547 * _39.portalRootB1065.x) - (_549 * _39.portalRootB1065.z), (_549 * _39.portalRootB1065.x) + (_547 * _39.portalRootB1065.z)) * (1.0 - (0.4099999964237213134765625 * _526))) + float2(0.310000002384185791015625 * _540, 0.25 * _526);
        float _492 = 0.38999998569488525390625 * _526;
        float3 _440 = (_39.portalModel1065 * float3(_485.x, ((_39.portalRootB1065.y * (1.0 + _492)) + _492) + (0.100000001490116119384765625 * _540), _485.y)) + float3(_39.portalOrigin1065);
        float _447 = _440.z;
        out.portalJetB1065 = float3((_440.xy * _39.focal) / float2(_447), _447 / _39.focal);
    }
    out.uv = float2(float((int(gl_VertexIndex) == 1) ? 2 : 0), float((int(gl_VertexIndex) == 2) ? 2 : 0));
    out.gl_Position = float4((out.uv * 2.0) - float2(1.0), 0.0, 1.0);
    if (_39.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    float4 _270 = out.gl_Position;
    float _279 = out.gl_Position.w;
    float2 _284 = (_270.xy * _39.npViewport1160.xy) + (_39.npViewport1160.zw * _279);
    out.gl_Position.x = _284.x;
    out.gl_Position.y = _284.y;
    return out;
}

