# ECLIPSE stage86 actual Metal A/B: remove candidate
31.12.2026 00:40 CET. GitHub run 52851779031: iPhone job163610957572, iPad job163610958039, both completed failure ONLY because the strict saved-draw gate was not satisfied (all eight missions reported SAME_FRAME_GPU_EXACT=0). Both compiled, launched real game, native normal ticks and stress ready in each log, Metal status4 nil on each paired render. Actual artifact ZIPs verified all member CRCs: iPhone18287142967 18125472 bytes SHA256 f93bb07b81dd1d2ce46b7cf542c4d83872778875245a51046697b88ec6663932; iPad18286725875 19673300 bytes SHA256 1f38865e2fb2b0fe0d9e0ba95ecd3b1e2c888537fbb1f9141accab4f92a180cf.

48 pairs (6 per mission x 4 missions x 2 form factors), 2,818,560 actual color pixels compared, 612,916 painted pixel samples, 0 differences, all 48 original/candidate draws=741/741. No savings in real camera samples. Derived from raw paired log, CPU encode medians (ms), NOT actual full-frame or physical device FPS:

device mission original candidate
iPhone 13 10.365 10.296
iPhone 14 10.226 11.203
iPhone 15 9.477 10.599
iPhone 16 12.091 10.190
iPad 13 7.916 6.858
iPad 14 7.232 8.179
iPad 15 7.775 8.506
iPad 16 5.811 5.483

Overall iPhone median 10.279812 -> 10.715164 ms, paired median saving -0.3285785, 11/24 wins. iPad 7.461023 -> 7.5885145 ms, paired median saving +0.1079915, 13/24 wins. Timing variability and no rejected draw: NOT a verified gain. Analytic earlier camera sweep was not a representative live camera. Restore exact NP1160CombatPass.swift blob 04deeb633ec7b0e16b58b19faf8439f7c9846afc and NP1160StaticGLBMetal.swift blob aab8e0faad1b9572eba63fe7c1704ad721fadb05 from verified independent build85; retain HUD optimization and build84 service fix, all test work/reports. No release of build86. Physical performance still unverified.
