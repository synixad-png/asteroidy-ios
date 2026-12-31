# Stage92 actual simulator results, 31 December 2026
Run 52875535532. iPad success, iPhone gate failure because M23 candidate had 3 active relay samples instead of 4. It was not a crash: actual GPU status 4 nil, normal native ticks continued through 55274, no enemies/asteroids remaining, relay payload 0 after combat. Both archives CRC verified, SHA256 phone e8a80b0641af9e5069d43f68499e08a561c78ef88c111c15f9137b19de0289e0, pad 84def4aebb1c6d4f9f4af57be61ad43e64db9c84513193008681e8f55d0dea70. All 16 launches rendered and advanced actual normal tactics, 15/16 original sampling gates.
The original relay FX getter is downstream of RelayFrame and cached ground (stage97). Correctly measure aggregate instances_native_robot, grouped by mission and exact payload NOT identical game state. 19/20 shared group medians improve, phone 8/8 (median reduction65.69%), pad11/12 (63.60%), combined 65.56%; M24 iPad payload2520 regresses from 3.430 to 8.842ms (one of two candidate samples 16.814ms). Whole CPU phase sums mixed and cannot be called a full frame rate gain. Source-level exact controlled benchmark 12,441,600 floats /81,000 rays/6,840 actual effect frames identical and repeatable preparation p50 -57.61%; all 24 DEV outcomes identical. Accept candidate for final integration on strength of exact native parity and real main-phase signal, retain M23 low sample and M24 outlier as explicit caveats. Full final release gate still required. No physical device FPS.

## Raw matched-group analysis
```
M 21 counts {'baseline': 5, 'candidate': 6}
M21 payload=840 phase=instances_native_robot n=2/2 median_ms=3.502/0.539 base_raw=[4.08, 2.924] candidate_raw=[0.463, 0.616]
M21 payload=840 phase=native_relay_fx n=2/2 median_ms=0.039/0.037 base_raw=[0.04, 0.038] candidate_raw=[0.036, 0.038]
M21 payload=840 phase=sum_profile_cpu n=2/2 median_ms=12.128/8.972 base_raw=[14.924, 9.331999999999999] candidate_raw=[6.259, 11.685]
M21 payload=2520 phase=instances_native_robot n=3/3 median_ms=2.029/0.620 base_raw=[1.95, 6.139, 2.029] candidate_raw=[1.65, 0.58, 0.62]
M21 payload=2520 phase=native_relay_fx n=3/3 median_ms=0.130/0.058 base_raw=[0.162, 0.125, 0.13] candidate_raw=[0.08, 0.058, 0.054]
M21 payload=2520 phase=sum_profile_cpu n=3/3 median_ms=17.828/19.567 base_raw=[20.762, 17.828, 16.922] candidate_raw=[19.567, 26.551000000000002, 7.318]
M 22 counts {'baseline': 5, 'candidate': 4}
M22 payload=2520 phase=instances_native_robot n=2/3 median_ms=2.474/0.887 base_raw=[2.051, 2.896] candidate_raw=[1.832, 0.887, 0.846]
M22 payload=2520 phase=native_relay_fx n=2/3 median_ms=0.058/0.062 base_raw=[0.06, 0.057] candidate_raw=[0.077, 0.051, 0.062]
M22 payload=2520 phase=sum_profile_cpu n=2/3 median_ms=11.415/8.115 base_raw=[12.937000000000001, 9.893] candidate_raw=[18.885, 6.638, 8.115]
M 23 counts {'baseline': 6, 'candidate': 3}
M23 payload=840 phase=instances_native_robot n=2/1 median_ms=2.338/0.766 base_raw=[1.861, 2.816] candidate_raw=[0.766]
M23 payload=840 phase=native_relay_fx n=2/1 median_ms=0.043/0.037 base_raw=[0.042, 0.044] candidate_raw=[0.037]
M23 payload=840 phase=sum_profile_cpu n=2/1 median_ms=11.572/7.089 base_raw=[13.394, 9.749] candidate_raw=[7.089]
M23 payload=2520 phase=instances_native_robot n=2/2 median_ms=1.994/1.024 base_raw=[2.041, 1.946] candidate_raw=[0.938, 1.11]
M23 payload=2520 phase=native_relay_fx n=2/2 median_ms=0.052/0.056 base_raw=[0.049, 0.054] candidate_raw=[0.054, 0.057]
M23 payload=2520 phase=sum_profile_cpu n=2/2 median_ms=13.453/53.150 base_raw=[13.879, 13.026] candidate_raw=[88.483, 17.817]
M 24 counts {'baseline': 5, 'candidate': 4}
M24 payload=840 phase=instances_native_robot n=1/1 median_ms=1.849/0.833 base_raw=[1.849] candidate_raw=[0.833]
M24 payload=840 phase=native_relay_fx n=1/1 median_ms=0.044/0.038 base_raw=[0.044] candidate_raw=[0.038]
M24 payload=840 phase=sum_profile_cpu n=1/1 median_ms=12.108/6.850 base_raw=[12.108] candidate_raw=[6.85]
M24 payload=1680 phase=instances_native_robot n=2/1 median_ms=15.261/2.169 base_raw=[2.163, 28.359] candidate_raw=[2.169]
M24 payload=1680 phase=native_relay_fx n=2/1 median_ms=0.111/0.048 base_raw=[0.172, 0.05] candidate_raw=[0.048]
M24 payload=1680 phase=sum_profile_cpu n=2/1 median_ms=45.013/15.076 base_raw=[21.014, 69.012] candidate_raw=[15.076]
M24 payload=2520 phase=instances_native_robot n=1/2 median_ms=1.964/0.837 base_raw=[1.964] candidate_raw=[0.675, 0.999]
M24 payload=2520 phase=native_relay_fx n=1/2 median_ms=0.167/0.067 base_raw=[0.167] candidate_raw=[0.074, 0.06]
M24 payload=2520 phase=sum_profile_cpu n=1/2 median_ms=18.684/12.613 base_raw=[18.684] candidate_raw=[13.651, 11.575]
M 21 counts {'baseline': 5, 'candidate': 5}
M21 payload=840 phase=instances_native_robot n=1/1 median_ms=2.539/0.673 base_raw=[2.539] candidate_raw=[0.673]
M21 payload=840 phase=native_relay_fx n=1/1 median_ms=0.075/0.041 base_raw=[0.075] candidate_raw=[0.041]
M21 payload=840 phase=sum_profile_cpu n=1/1 median_ms=10.862/8.670 base_raw=[10.862] candidate_raw=[8.67]
M21 payload=1680 phase=instances_native_robot n=1/1 median_ms=1.661/1.579 base_raw=[1.661] candidate_raw=[1.579]
M21 payload=1680 phase=native_relay_fx n=1/1 median_ms=0.038/0.070 base_raw=[0.038] candidate_raw=[0.07]
M21 payload=1680 phase=sum_profile_cpu n=1/1 median_ms=6.616/10.432 base_raw=[6.616] candidate_raw=[10.432]
M21 payload=2520 phase=instances_native_robot n=3/3 median_ms=3.062/0.893 base_raw=[3.193, 2.899, 3.062] candidate_raw=[0.852, 4.493, 0.893]
M21 payload=2520 phase=native_relay_fx n=3/3 median_ms=0.080/0.067 base_raw=[0.068, 0.08, 0.219] candidate_raw=[0.077, 0.067, 0.062]
M21 payload=2520 phase=sum_profile_cpu n=3/3 median_ms=12.497/10.843 base_raw=[12.497, 10.716, 21.11] candidate_raw=[10.843, 18.944, 8.057]
M 22 counts {'baseline': 6, 'candidate': 7}
M22 payload=840 phase=instances_native_robot n=2/2 median_ms=20.417/1.800 base_raw=[38.442, 2.392] candidate_raw=[2.482, 1.119]
M22 payload=840 phase=native_relay_fx n=2/2 median_ms=0.047/0.067 base_raw=[0.051, 0.043] candidate_raw=[0.096, 0.038]
M22 payload=840 phase=sum_profile_cpu n=2/2 median_ms=91.012/88.433 base_raw=[172.666, 9.358] candidate_raw=[169.965, 6.9]
M22 payload=1680 phase=instances_native_robot n=1/1 median_ms=4.730/1.045 base_raw=[4.73] candidate_raw=[1.045]
M22 payload=1680 phase=native_relay_fx n=1/1 median_ms=0.294/0.055 base_raw=[0.294] candidate_raw=[0.055]
M22 payload=1680 phase=sum_profile_cpu n=1/1 median_ms=30.224/10.247 base_raw=[30.224] candidate_raw=[10.247]
M22 payload=2520 phase=instances_native_robot n=3/4 median_ms=3.873/1.067 base_raw=[2.655, 8.358, 3.873] candidate_raw=[1.496, 1.064, 1.056, 1.071]
M22 payload=2520 phase=native_relay_fx n=3/4 median_ms=0.187/0.071 base_raw=[0.161, 0.187, 0.189] candidate_raw=[0.079, 0.063, 0.059, 0.209]
M22 payload=2520 phase=sum_profile_cpu n=3/4 median_ms=18.543/18.232 base_raw=[14.353, 56.27, 18.543] candidate_raw=[22.316, 14.147, 7.747, 24.986]
M 23 counts {'baseline': 4, 'candidate': 4}
M23 payload=840 phase=instances_native_robot n=1/1 median_ms=2.850/0.941 base_raw=[2.85] candidate_raw=[0.941]
M23 payload=840 phase=native_relay_fx n=1/1 median_ms=0.043/0.042 base_raw=[0.043] candidate_raw=[0.042]
M23 payload=840 phase=sum_profile_cpu n=1/1 median_ms=18.205/8.822 base_raw=[18.205000000000002] candidate_raw=[8.822]
M23 payload=1680 phase=instances_native_robot n=1/1 median_ms=2.712/1.079 base_raw=[2.712] candidate_raw=[1.079]
M23 payload=1680 phase=native_relay_fx n=1/1 median_ms=0.055/0.051 base_raw=[0.055] candidate_raw=[0.051]
M23 payload=1680 phase=sum_profile_cpu n=1/1 median_ms=17.241/9.542 base_raw=[17.241] candidate_raw=[9.542]
M23 payload=2520 phase=instances_native_robot n=2/2 median_ms=2.760/2.029 base_raw=[3.065, 2.456] candidate_raw=[1.857, 2.2]
M23 payload=2520 phase=native_relay_fx n=2/2 median_ms=0.103/0.182 base_raw=[0.142, 0.064] candidate_raw=[0.088, 0.276]
M23 payload=2520 phase=sum_profile_cpu n=2/2 median_ms=13.276/14.947 base_raw=[16.977, 9.575] candidate_raw=[17.024, 12.87]
M 24 counts {'baseline': 4, 'candidate': 5}
M24 payload=840 phase=instances_native_robot n=1/1 median_ms=2.775/1.956 base_raw=[2.775] candidate_raw=[1.956]
M24 payload=840 phase=native_relay_fx n=1/1 median_ms=0.034/0.090 base_raw=[0.034] candidate_raw=[0.09]
M24 payload=840 phase=sum_profile_cpu n=1/1 median_ms=9.388/47.920 base_raw=[9.388] candidate_raw=[47.92]
M24 payload=1680 phase=instances_native_robot n=1/2 median_ms=1.730/1.422 base_raw=[1.73] candidate_raw=[1.537, 1.307]
M24 payload=1680 phase=native_relay_fx n=1/2 median_ms=0.035/0.118 base_raw=[0.035] candidate_raw=[0.056, 0.18]
M24 payload=1680 phase=sum_profile_cpu n=1/2 median_ms=9.204/23.419 base_raw=[9.204] candidate_raw=[21.656, 25.181]
M24 payload=2520 phase=instances_native_robot n=2/2 median_ms=3.430/8.842 base_raw=[4.528, 2.332] candidate_raw=[0.871, 16.814]
M24 payload=2520 phase=native_relay_fx n=2/2 median_ms=0.086/0.098 base_raw=[0.123, 0.049] candidate_raw=[0.148, 0.047]
M24 payload=2520 phase=sum_profile_cpu n=2/2 median_ms=17.693/26.508 base_raw=[27.381, 8.004999999999999] candidate_raw=[24.017, 28.999000000000002]

```
