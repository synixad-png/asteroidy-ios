# Stage82 — rollback MORPH, preserve summary touch
30.12.2026 18:30 CET. No production/main modifications.
iPad stage81 artifact 18262411693, exact head a848ff2412c1ed4836debf70f074f950144b3310,
SHA-256 fbf87fd764c5d2f0cb063e20c2c19e15e6f267a3375154fd5c8d632cd900a4fc, ZIP CRC PASS.
Actual iPad 1920x1323 simulator: all six families, 9 candidate stress/4 baseline
stress missions completed, actual native normal summary mission1 tick4676
touch requested active=true blocked=false armed=true and advanced.
Boss04 tick4262 actual touch advanced, native service tunnel completed
Metal status4 error=nil. These are simulator observations, not physical hardware.

MORPH same-run active packet phase (samples >0.1 ms, raw logs retained):
| Mission | baseline N | candidate N | baseline median ms | candidate median ms | baseline max ms | candidate max ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 17 | 3 | 4 | 9.530 | 10.139 | 16.361 | 93.925 |
| 18 | 3 | 2 | 12.387 | 18.971 | 15.021 | 27.712 |
| 19 | 2 | 2 | 24.950 | 8.084 | 41.590 | 8.610 |
| 20 | 2 | 2 | 13.374 | 25.102 | 16.406 | 32.358 |

Samples few, different combat clocks/loot counts, and simulator load variable;
three of four medians and two significant tails worse. Linux parity was exact
but CPU benefit unconfirmed. Do not issue candidate81 as a performance release.
Stage82 workflow reconstructs exact original validated stage70 core ARM64
a1263fd50e342c147cd5cc68db792a38ec8e9598eb8d050362bf827186e1d929,
sim x86_64 e71a507da497019e607e3aaa61245087e09b1a899ea34d69d4cc9b03cd4dd079.
No stage81 delta loaded. Keep stage81 Swift summary UI fix and diagnostic
phase reporting unchanged. Baseline/candidate duplicated A/B build removed
for this rollback since identical core would not be a new performance experiment.
Retain stage81 artifacts and report in Git history, no force push or production changes.
Run ordinary and boss summary actual native touch, all families/loot in both
physical-model Apple simulators. Await actual Xcode/IPA tests.
