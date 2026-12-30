# Stage85 — results, 30.12.2026 23:41 CET
Both actual Xcode simulator jobs succeeded (run52847441271):
iPhone job163596293471, iPad job163596292740. Actual six planet scenes,
nine active combat/loot scenarios, menu/new game, orbit and DEV were
verified on both. Artifact SHA-256 verified and ZIP CRC PASS:
iPad 18284165343, 70ca1748a40b1744225e0159c0080025fcc7c1bdae1c3a9b6ba913b3709690ef;
iPhone 18283596707, 73999f7f0c5879b14de3541e0a155e4f9daf8cd2af70f4d04328a1f72af300c4.
All 70 paired samples after native STRESS_READY retained visible source labels exactly.
Actual iPad 36 pairs: native UTF8 reads 1188→785 (-33.92%),
median baseline→candidate 0.1081205→0.069858ms (-35.39%),
paired median saving 0.053284ms, 23/36 wins, p95 1.267428→0.627129ms.
iPhone 34 pairs: 1122→744 (-33.69%), median 0.096868→0.058410ms
(-39.70%), paired median saving 0.046603ms, 26/34 wins,
p95 0.980493→0.292555ms. Alternate order medians separately:
iPad optimized-first paired median 0.013194ms, baseline-first 0.074863ms;
iPhone 0.016408 / 0.072050ms. Some individual samples were worse; tiny
absolute improvement, not evidence of physically improved FPS. Keep the
exact visible-label optimization because both devices show narrow benefit
and no label discrepancy; don't issue its own IPA or overstate impact.
Host owner pulse excluding explicitly measured extra baseline call:
median iPad6.688ms p95 30.066; iPhone5.827ms p95 21.607, samples sparse.
Input phase includes simulator-only stressInput pilot; don't extrapolate
its cost to physical touch/control. Native_step may include catch-up ticks
(up to 12 in these observations), not per-render-frame fixed cost. Host
and renderer intervals may overlap; never add them as physical frame
time, and GPU simulator sample is not physical Apple GPU.
Retain stage85 behind existing simulator-only profiling switch, continue
isolated ECLIPSE draw-count candidate86 and actual iPad service retest.
