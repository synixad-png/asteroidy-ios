// Generated from NP1160 original GLSL; do not hand-edit.
#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SolarFilmU1160
{
    float3x3 faceBasis;
    float4 npOrientation1160;
};

struct np1160FilmArrivalMirrorVertex_out
{
    float2 uv [[user(locn0)]];
    float4 gl_Position [[position]];
};

vertex np1160FilmArrivalMirrorVertex_out np1160FilmArrivalMirrorVertex(constant SolarFilmU1160& _49 [[buffer(0)]], uint gl_VertexIndex [[vertex_id]])
{
    np1160FilmArrivalMirrorVertex_out out = {};
    out.uv = float2(float((int(gl_VertexIndex) == 1) ? 2 : 0), float((int(gl_VertexIndex) == 2) ? 2 : 0));
    out.gl_Position = float4((out.uv * 2.0) - float2(1.0), 0.0, 1.0);
    if (_49.npOrientation1160.x > 0.5)
    {
        out.gl_Position.y = -out.gl_Position.y;
    }
    out.gl_Position.z = (out.gl_Position.z + out.gl_Position.w) * 0.5;
    return out;
}

