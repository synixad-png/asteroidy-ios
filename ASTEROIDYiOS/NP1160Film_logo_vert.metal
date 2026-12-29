// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float white;
    float opacity;
    float4 npOrientation1160;
    float4 npViewport1160;
};

struct np1160FilmLogoVertex_out
{
    float2 uv [[user(locn0)]];
    float4 gl_Position [[position]];
};

vertex np1160FilmLogoVertex_out np1160FilmLogoVertex(constant SolarFilmU1160& _47 [[buffer(0)]], uint gl_VertexIndex [[vertex_id]])
{
    np1160FilmLogoVertex_out out = {};
    out.uv = float2(float((int(gl_VertexIndex) == 1) ? 2 : 0), float((int(gl_VertexIndex) == 2) ? 2 : 0));
    out.gl_Position = float4((out.uv * 2.0) - float2(1.0), 0.0, 1.0);
    if (_47.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    float4 _71 = out.gl_Position;
    float _80 = out.gl_Position.w;
    float2 _85 = (_71.xy * _47.npViewport1160.xy) + (_47.npViewport1160.zw * _80);
    out.gl_Position.x = _85.x;
    out.gl_Position.y = _85.y;
    return out;
}

