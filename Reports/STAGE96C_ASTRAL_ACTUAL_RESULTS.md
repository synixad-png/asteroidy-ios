# Stage96c actual first ASTRAL spawn on iPhone simulator (31 Dec 2026)

Run 52921776637, job 163843370711. Both exact build100 Swift/stage92 versus stage96 native applications compiled. Both actual launch, real gameplay spawn and Metal completion gates passed. The job as a whole failed ONLY in upload-artifact (five GitHub artifact service timeouts), but comparison and actual result are in verified Actions job log. No physical device FPS claim.

Baseline tick 7239 time 60.330647, hp 864, rocks 42, pickups 58; elapsed 1016.021744 ms. Candidate tick 7763 time 64.697929, hp 864, rocks 8, pickups 59; 0.199788 ms. Different game states and one actual pair: indicative only, not a controlled ratio. Model load 1878.250347 and 1709.620048 ms, same mesh/index lengths. Exact controlled C# test (three pairs, same tick/state) previously recorded 393.944804→1.462107 ms, allocation 8576600→2512 bytes. Actual simulator confirms both spawn; this corrects prior pilot omission of robot targets and failed benchmark. The first-boss optimization remains separate from IPA100 until integration. No physical iPad proof of this isolated optimization; all 24 native C# DEV rows and 3224 checks exact. 
Raw console:
```
2026-12-31T07:50:21.3195320Z iPhone baseline ASTRAL_SPAWN_AND_GPU=1
2026-12-31T07:51:39.4008080Z iPhone candidate ASTRAL_SPAWN_AND_GPU=1
2026-12-31T07:51:39.5059320Z sim-screens/baseline.log:2026-12-31 07:49:19.055 Df ASTEROIDY iOS[55382:211a1] [com.synixad.nebulance:verification] NP1160_ASTRAL_LOAD_PROBE ms=1878.250347 mesh=7719396 indices=289620
2026-12-31T07:51:39.6116470Z sim-screens/baseline.log:2026-12-31 07:49:59.688 Df ASTEROIDY iOS[55382:211a1] [com.synixad.nebulance:verification] NP1160_ASTRAL_PILOT_TARGETS tick=2400 robot_count=1 actor_count=266
2026-12-31T07:51:39.7123530Z sim-screens/baseline.log:2026-12-31 07:50:03.171 Df ASTEROIDY iOS[55382:211a1] [com.synixad.nebulance:verification] NP1160_ASTRAL_PILOT_TARGETS tick=4800 robot_count=1 actor_count=144
2026-12-31T07:51:39.8128780Z sim-screens/baseline.log:2026-12-31 07:50:04.766 Df ASTEROIDY iOS[55382:211a1] [com.synixad.nebulance:verification] NP1160_ASTRAL_PILOT_TARGETS tick=7200 robot_count=1 actor_count=169
2026-12-31T07:51:39.9170080Z sim-screens/baseline.log:2026-12-31 07:50:05.800 Df ASTEROIDY iOS[55382:211a1] [com.synixad.nebulance:verification] NP1160_ASTRAL_SPAWN_PROBE tick=7239 time=60.330647 ms=1016.021744 hp=864 rocks=42 pickups=58
2026-12-31T07:51:39.9862350Z sim-screens/candidate.log:2026-12-31 07:50:45.934 Df ASTEROIDY iOS[58239:23174] [com.synixad.nebulance:verification] NP1160_ASTRAL_LOAD_PROBE ms=1709.620048 mesh=7719396 indices=289620
2026-12-31T07:51:40.0868360Z sim-screens/candidate.log:2026-12-31 07:51:03.439 Df ASTEROIDY iOS[58239:23174] [com.synixad.nebulance:verification] NP1160_ASTRAL_PILOT_TARGETS tick=2400 robot_count=1 actor_count=261
2026-12-31T07:51:40.1876540Z sim-screens/candidate.log:2026-12-31 07:51:06.275 Df ASTEROIDY iOS[58239:23174] [com.synixad.nebulance:verification] NP1160_ASTRAL_PILOT_TARGETS tick=4800 robot_count=0 actor_count=148
2026-12-31T07:51:40.2132440Z sim-screens/candidate.log:2026-12-31 07:51:09.482 Df ASTEROIDY iOS[58239:23174] [com.synixad.nebulance:verification] NP1160_ASTRAL_PILOT_TARGETS tick=7200 robot_count=1 actor_count=147
2026-12-31T07:51:40.2229040Z sim-screens/candidate.log:2026-12-31 07:51:09.953 Df ASTEROIDY iOS[58239:23174] [com.synixad.nebulance:verification] NP1160_ASTRAL_SPAWN_PROBE tick=7763 time=64.697929 ms=0.199788 hp=864 rocks=8 pickups=59
2026-12-31T07:51:40.2298240Z sim-screens/candidate.log:2026-12-31 07:51:15.076 Df ASTEROIDY iOS[58239:23174] [com.synixad.nebulance:verification] NP1160_ASTRAL_PILOT_TARGETS tick=14400 robot_count=0 actor_count=70
2026-12-31T07:52:38.1335170Z ##[error]Failed to CreateArtifact: Failed to make request after 5 attempts: Request timeout: /twirp/github.actions.results.api.v1.ArtifactService/CreateArtifact
```
