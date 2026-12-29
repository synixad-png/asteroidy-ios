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

struct np1160FilmWarpJumpVertex_out
{
    float2 uv [[user(locn0)]];
    float4 gl_Position [[position]];
};

vertex np1160FilmWarpJumpVertex_out np1160FilmWarpJumpVertex(constant SolarFilmU1160& _47 [[buffer(0)]], uint gl_VertexIndex [[vertex_id]])
{
    np1160FilmWarpJumpVertex_out out = {};
    out.uv = float2(float((int(gl_VertexIndex) == 1) ? 2 : 0), float((int(gl_VertexIndex) == 2) ? 2 : 0));
    out.gl_Position = float4((out.uv * 2.0) - float2(1.0), 0.0, 1.0);
    if (_47.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    return out;
}

