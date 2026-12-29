// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float3x3 cam;
    packed_float3 eye;
    float focal;
    float vel;
    float4 npOrientation1160;
};

struct np1160FilmWarpTrailsVertex_out
{
    float2 u [[user(locn0)]];
    float3 color [[user(locn1)]];
    float4 gl_Position [[position]];
};

struct np1160FilmWarpTrailsVertex_in
{
    float3 pos [[attribute(0)]];
    float2 side [[attribute(1)]];
    float temp [[attribute(2)]];
};

vertex np1160FilmWarpTrailsVertex_out np1160FilmWarpTrailsVertex(np1160FilmWarpTrailsVertex_in in [[stage_in]], constant SolarFilmU1160& _14 [[buffer(0)]])
{
    np1160FilmWarpTrailsVertex_out out = {};
    float3 _28 = _14.cam * (in.pos - float3(_14.eye));
    float2 _33 = _28.xy;
    float2 _37 = fast::normalize(_33 + float2(9.9999997473787516355514526367188e-06));
    float _84 = _28.z + ((in.side.x * _14.vel) * (0.23000000417232513427734375 + (0.980000019073486328125 * in.temp)));
    out.gl_Position = float4(((float3(_33 + ((float2(-_37.y, _37.x) * in.side.y) * (0.006000000052154064178466796875 + (0.01200000010430812835693359375 * in.temp))), _84).xy * 2.0) * _14.focal) * float2(0.4687499701976776123046875, 1.0), _84 - 0.25, _84);
    out.u = in.side;
    out.color = ((mix(float3(0.2800000011920928955078125, 0.64999997615814208984375, 1.0), float3(1.0, 0.4000000059604644775390625, 0.07999999821186065673828125), float3(step(0.7400000095367431640625, in.temp))) * (0.20000000298023223876953125 + (in.temp * 1.60000002384185791015625))) * smoothstep(1.0, 4.0, _84)) * (1.0 - smoothstep(9.0, 44.0, _84));
    if (_14.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    return out;
}

