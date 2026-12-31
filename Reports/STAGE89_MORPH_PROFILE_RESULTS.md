# MORPH stage89 actual native packet phase localization — results
31.12.2026 01:23 CET. iPhone job163653232487 PASS all M17–20. iPad job163653233037 failure only M18: process exited after diagnostic core ready, no first Metal completion or native stress readiness; M17/19/20 PASS. Cannot diagnose M18 app vs simulator from two logged lines. Not evidence of measured performance regression and not a completed M18 test. iPad artifact18290695395 35295B SHAacc5ff01bd0a886c05e0b87cf02185d7341c68c96824284a89af9f39d018dc8c, iPhone18290410233 38161B SHA29f5872b6257210d3157e8739f34b8f14b00997351ea24af2ff6c6007aaefcdd, all 18 ZIP entries each CRC PASS. Actual completed Metal phases only after STRESS_READY (CPU ms median; small samples).

device mission N native getter header/pose copy rock upload root append vortex getter
iPhone 17 3 14.975 0.003 0.010 0.003 2.595
iPhone 18 3 10.226 0.004 0.008 0.002 2.515
iPhone 19 2 12.3415 0.0035 0.009 0.0015 1.799
iPhone 20 4 36.9125 0.004 0.0095 0.004 4.3155
iPad 17 2 12.1105 0.003 0.008 0.0015 3.4295
iPad 18 0 NA NA NA NA NA
iPad 19 3 11.928 0.004 0.007 0.003 1.979
iPad 20 2 20.614 0.003 0.0095 0.003 10.8095

Native max on iPhone M20 68.299ms, iPad M19 33.531ms. Native data preparation dominates, not the Swift copies/uploads. Stage91 is isolated exact local bind BVH reuse (tested actual C#), candidate simulator iPhone launched; iPad same candidate test has bounded second try only if M18 misses first Metal completion, no retries to hide measured failures. No physical FPS claim.
