# Stage100 first integrated regression results (31 Dec 2026 05:40 CET)

Device build and source quality audit succeeded. Artifact 18301989779, IPA SHA256 90355e3268dd480a969eeac0099a4dd93c44198c12e8312d2e766409ac57f2a9, CRC 28, ARM64, version 100, iPhone and iPad, unsigned.

Simulator run 52895891256 compiled both applications. iPhone artifact 18303540848 SHA256 908f809f752e7bddc6a76e0dee582cdc39ce773e240436e88a6c43c31bcc229f. iPad artifact 18302954491 SHA256 010381a83c73703485b28260fc6c68ad4ae971a5265c2df5a8b95021791747db. Both CRC OK.
- iPhone service XCTest failed to initialize: timed out loading Accessibility. iPad likewise timed out waiting for AX loaded notification. Neither game launched in these service tests (empty game logs). No evidence about build100 tunnel behavior from these tests.
- iPhone mission 1 full genuine summary coordinate test succeeded, real summary ticks 4676, native advanced 04:18:57.727Z, Metal status 4 error nil.
- iPad XCTest failed at synthesizing event after 294 s; game log nonetheless recorded summary touch request 04:19:21.886Z and native advanced 04:19:21.892Z. Native event advanced, automation tool status failure retained.
- GPU/physics step was skipped due to upstream XCTest step status. Independent GPU step now always runs following successful application build. UI tests get clean simulator startup and one retry restricted to the observed infrastructure timeout messages. No game code or IPA changed, success gates unchanged. Physical device performance not measured.
