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

struct np1160FilmEngineRocksFragment_out
{
    float4 col [[color(0)]];
};

struct np1160FilmEngineRocksFragment_in
{
    float3 N [[user(locn0)]];
    float3 P [[user(locn1)]];
    float3 U [[user(locn2)]];
    int K [[user(locn3)]];
};

fragment np1160FilmEngineRocksFragment_out np1160FilmEngineRocksFragment(np1160FilmEngineRocksFragment_in in [[stage_in]], constant SolarFilmU1160& _35 [[buffer(0)]], texture2d<float> rock [[texture(1)]], texture2d<float> lava [[texture(2)]], texture2d<float> stoneMap [[texture(9)]], texture2d<float> stoneN [[texture(10)]], sampler rockSmplr [[sampler(1)]], sampler lavaSmplr [[sampler(2)]], sampler stoneMapSmplr [[sampler(9)]], sampler stoneNSmplr [[sampler(10)]])
{
    np1160FilmEngineRocksFragment_out out = {};
    float3 _24 = fast::normalize(in.N);
    float3 _45 = _35.R * float3(0.441298186779022216796875, 0.702474653720855712890625, 0.558377325534820556640625);
    float _431 = fast::clamp(dot(_24, _45), 0.0, 1.0);
    float3 _57 = fast::normalize(fast::normalize(-in.P) + _45);
    float _435 = fast::clamp(dot(_24, _57), 0.0, 1.0);
    bool _66 = in.K == 2;
    bool _76;
    if (_66)
    {
        _76 = length(in.U.xz) > 46.0;
    }
    else
    {
        _76 = _66;
    }
    if (_76)
    {
        discard_fragment();
    }
    float3 _470;
    if (in.K < 2)
    {
        _470 = ((float3(0.12999999523162841796875, 0.0949999988079071044921875, 0.070000000298023223876953125) * (0.2899999916553497314453125 + _431)) + (float3(0.699999988079071044921875, 0.4699999988079071044921875, 0.23000000417232513427734375) * powr(_435, 25.0))) + ((float3(0.032999999821186065673828125, 0.310000002384185791015625, 0.9900000095367431640625) * _35.boost) * ((in.K == 1) ? 1.9500000476837158203125 : 0.06599999964237213134765625));
    }
    else
    {
        bool _130 = in.K == 3;
        float3 _135 = powr(abs(transpose(_35.R) * _24), float3(_130 ? 2.2999999523162841796875 : 5.0));
        float3 _152 = _135 / float3(fast::max(9.9999997473787516355514526367188e-05, (_135.x + _135.y) + _135.z));
        float2 _158 = in.U.xy * 0.0419999994337558746337890625;
        float2 _163 = in.U.zy * 0.048000000417232513427734375;
        float2 _167 = in.U.xz * 0.048000000417232513427734375;
        float4 _175 = rock.sample(rockSmplr, _158);
        float _178 = _152.z;
        float4 _182 = rock.sample(rockSmplr, _163);
        float _185 = _152.x;
        float4 _190 = rock.sample(rockSmplr, _167);
        float _193 = _152.y;
        float3 _195 = ((_175.xyz * _178) + (_182.xyz * _185)) + (_190.xyz * _193);
        float3 _463;
        float _464;
        float _466;
        float3 _468;
        if (_130)
        {
            float3 _203 = in.U * 0.20999999344348907470703125;
            float2 _208 = _203.xy;
            float2 _216 = _203.zy;
            float2 _225 = _203.xz;
            float3 _271 = fast::normalize(_24 + ((_35.R * ((((stoneN.sample(stoneNSmplr, _208).xyz * _178) + (stoneN.sample(stoneNSmplr, _216).xyz * _185)) + (stoneN.sample(stoneNSmplr, _225).xyz * _193)) - float3(0.5, 0.5, 1.0))) * 1.2400000095367431640625));
            _468 = _271;
            _466 = fast::clamp(dot(_271, _57), 0.0, 1.0);
            _464 = fast::clamp(dot(_271, _45), 0.0, 1.0);
            _463 = mix(_195, ((stoneMap.sample(stoneMapSmplr, _208).xyz * _178) + (stoneMap.sample(stoneMapSmplr, _216).xyz * _185)) + (stoneMap.sample(stoneMapSmplr, _225).xyz * _193), float3(0.63999998569488525390625)) * 1.12999999523162841796875;
        }
        else
        {
            _468 = _24;
            _466 = _435;
            _464 = _431;
            _463 = _195;
        }
        float3 _340 = (((powr(mix(_463, float3(_463.y), float3(0.7400000095367431640625)) * 0.769999980926513671875, float3(2.099999904632568359375)) * (0.119999997317790985107421875 + _464)) * float3(0.839999973773956298828125, 0.89999997615814208984375, 1.2999999523162841796875)) + ((float3(0.2899999916553497314453125, 0.2199999988079071044921875, 0.17000000178813934326171875) * powr(_466, 14.0)) * 0.10999999940395355224609375)) + ((float3(0.23999999463558197021484375, 0.054999999701976776123046875, 0.008000000379979610443115234375) * fast::max(0.0, dot(_468, _35.R * float3(0.0, 0.0, -1.0)))) * 0.082999996840953826904296875);
        float3 _469;
        if (_130)
        {
            float _369 = ((lava.sample(lavaSmplr, _158).x * _178) + (lava.sample(lavaSmplr, _163).x * _185)) + (lava.sample(lavaSmplr, _167).x * _193);
            _469 = (_340 + (float3(0.7200000286102294921875, 0.125, 0.01200000010430812835693359375) * powr(_369, 2.25))) + ((float3(0.02899999916553497314453125, 0.006000000052154064178466796875, 0.001000000047497451305389404296875) * smoothstep(3.0, 12.0, -in.U.z)) * (0.20000000298023223876953125 + (0.800000011920928955078125 * _369)));
        }
        else
        {
            _469 = _340;
        }
        _470 = _469 + (float3(0.010999999940395355224609375, 0.017999999225139617919921875, 0.0320000015199184417724609375) * fast::min(length(in.P) * 0.0040000001899898052215576171875, 1.0));
    }
    out.col = float4(_470, 1.0);
    return out;
}

