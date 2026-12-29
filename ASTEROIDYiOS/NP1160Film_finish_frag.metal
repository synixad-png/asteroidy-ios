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

struct np1160FilmFinishFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmFinishFragment_in
{
    float2 uv [[user(locn0)]];
    float3 portalJetA1065 [[user(locn1), flat]];
    float3 portalJetB1065 [[user(locn2), flat]];
};

fragment np1160FilmFinishFragment_out np1160FilmFinishFragment(np1160FilmFinishFragment_in in [[stage_in]], constant SolarFilmU1160& _179 [[buffer(0)]], texture2d<float> grain [[texture(6)]], texture2d<float> scene [[texture(8)]], depth2d<float> escortDepth1088 [[texture(13)]], sampler grainSmplr [[sampler(6)]], sampler sceneSmplr [[sampler(8)]], sampler escortDepth1088Smplr [[sampler(13)]], float4 gl_FragCoord [[position]])
{
    np1160FilmFinishFragment_out out = {};
    bool _152 = any(in.uv < float2(0.0));
    bool _160;
    if (!_152)
    {
        _160 = any(in.uv > float2(1.0));
    }
    else
    {
        _160 = _152;
    }
    if (_160)
    {
        discard_fragment();
    }
    float2 _170 = (in.uv - float2(0.5)) * float2(2.1333334445953369140625, 1.0);
    bool _184 = _179.portalStrength1065 > 0.0;
    float3 _773;
    if (_184)
    {
        _773 = in.portalJetA1065;
    }
    else
    {
        _773 = _179.A;
    }
    float3 _774;
    if (_184)
    {
        _774 = in.portalJetB1065;
    }
    else
    {
        _774 = float3(_179.B);
    }
    float2 _246 = _170 - _179.sun;
    float _249 = length(_246);
    float2 _566 = (_170 - _773.xy) * _773.z;
    float _568 = length(_566);
    float _590 = (-_568) * _568;
    float2 _615 = (_170 - _774.xy) * _774.z;
    float _617 = length(_615);
    float _639 = (-_617) * _617;
    float3 _268 = scene.sample(sceneSmplr, in.uv, level(0.0)).xyz + ((((scene.sample(sceneSmplr, in.uv, level(3.0)).xyz * 0.0419999994337558746337890625) + (scene.sample(sceneSmplr, in.uv, level(5.0)).xyz * 0.0419999994337558746337890625)) + (scene.sample(sceneSmplr, in.uv, level(7.0)).xyz * 0.0610000006854534149169921875)) + ((((float3(0.115000002086162567138671875, 0.4429999887943267822265625, 1.0) * (((0.4600000083446502685546875 * exp(_568 * (-3.099999904632568359375))) + (0.3300000131130218505859375 * exp((abs(_566.y) * (-95.0)) - (abs(_566.x) * 2.099999904632568359375)))) + (1.85000002384185791015625 * exp(_590 * 22.0)))) + ((float3(0.939999997615814208984375, 1.0, 1.0) * exp(_590 * 45.0)) * 2.0)) + ((float3(0.115000002086162567138671875, 0.4429999887943267822265625, 1.0) * (((0.4600000083446502685546875 * exp(_617 * (-3.099999904632568359375))) + (0.3300000131130218505859375 * exp((abs(_615.y) * (-95.0)) - (abs(_615.x) * 2.099999904632568359375)))) + (1.85000002384185791015625 * exp(_639 * 22.0)))) + ((float3(0.939999997615814208984375, 1.0, 1.0) * exp(_639 * 45.0)) * 2.0))) * _179.engine));
    float3 _776;
    _776 = _268;
    float3 _784;
    for (int _775 = 0; _775 < _179.escortCount1088; _776 = _784, _775++)
    {
        float2 _291 = _170 - _179.escortJet1088[_775].xy;
        float2 _295 = abs(_291) * _179.escortJet1088[_775].z;
        bool _299 = _295.x > 2.650000095367431640625;
        bool _306;
        if (!_299)
        {
            _306 = _295.y > 2.650000095367431640625;
        }
        else
        {
            _306 = _299;
        }
        if (_306)
        {
            _784 = _776;
            continue;
        }
        float2 _315 = (_179.escortJet1088[_775].xy * float2(0.4687499701976776123046875, 1.0)) + float2(0.5);
        bool _318 = any(_315 < float2(0.0));
        bool _325;
        if (!_318)
        {
            _325 = any(_315 > float2(1.0));
        }
        else
        {
            _325 = _318;
        }
        if (_325)
        {
            _784 = _776;
            continue;
        }
        float _346 = _179.escortJet1088[_775].z * _179.focal;
        float2 _664 = _291 * _179.escortJet1088[_775].z;
        float _666 = length(_664);
        float _688 = (-_666) * _666;
        _784 = _776 + (((float3(0.115000002086162567138671875, 0.4429999887943267822265625, 1.0) * (((0.4600000083446502685546875 * exp(_666 * (-3.099999904632568359375))) + (0.3300000131130218505859375 * exp((abs(_664.y) * (-95.0)) - (abs(_664.x) * 2.099999904632568359375)))) + (1.85000002384185791015625 * exp(_688 * 22.0)))) + ((float3(0.939999997615814208984375, 1.0, 1.0) * exp(_688 * 45.0)) * 2.0)) * (_179.escortPower1088[_775].x * smoothstep(_346 - 0.89999997615814208984375, _346 - 0.25, 0.125 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - float4(escortDepth1088.sample(escortDepth1088Smplr, _315)).x))));
    }
    float _392 = _249 * 105.0;
    float3 _489 = fast::max(float3(0.0), ((((_776 + (float3(1.0, 0.7200000286102294921875, 0.449999988079071044921875) * ((((0.002199999988079071044921875 / (_249 + 9.9999997473787516355514526367188e-05)) + (0.20999999344348907470703125 * exp(_249 * (-16.0)))) + (2.7000000476837158203125 * exp(-(_392 * _392)))) + (0.061999998986721038818359375 * exp((abs(_246.y) * (-580.0)) - (abs(_246.x) * 2.7000000476837158203125)))))) * (1.0 - (0.23999999463558197021484375 * dot(_170, _170)))) + ((float3(0.09600000083446502685546875, 0.061999998986721038818359375, 0.0320000015199184417724609375) * exp((abs(_170.y - _773.y) * (-410.0)) - (abs(_170.x - _773.x) * 4.0))) * _179.engine)) + ((float3(0.017999999225139617919921875, 0.039999999105930328369140625, 0.063000001013278961181640625) * exp((-2.0) * length(_170 - float2(-0.800000011920928955078125, 0.4000000059604644775390625)))) * 0.20999999344348907470703125)) + ((float3(0.5, 0.790000021457672119140625, 1.0) * _179.flash) * (1.14999997615814208984375 / (0.25 + length(_170))))) * 1.16999995708465576171875;
    float _777;
    if (_179.npOrientation1160.x > 0.5)
    {
        _777 = gl_FragCoord.y;
    }
    else
    {
        _777 = _179.npOrientation1160.y - gl_FragCoord.y;
    }
    out.col = float4((powr(fast::clamp((_489 * ((_489 * 2.5099999904632568359375) + float3(0.02999999932944774627685546875))) / ((_489 * ((_489 * 2.4300000667572021484375) + float3(0.589999973773956298828125))) + float3(0.14000000059604644775390625)), float3(0.0), float3(1.0)), float3(0.4544999897480010986328125)) + ((grain.sample(grainSmplr, ((float2(gl_FragCoord.x, _777) + (float2(73.0, 211.0) * floor(_179.time * 24.0))) * float2(0.0009765625))).xyz - float3(0.5)).xxx * 0.0089999996125698089599609375)) * _179.fade, 1.0);
    return out;
}

