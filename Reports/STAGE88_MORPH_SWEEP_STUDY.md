# MORPH: swept BVH study — no gameplay change
31.12.2026 00:17 CET. Actual user-provided NP1160 PC source GLB four_spheres_morph760.glb SHA256 b8e8244fc6b0cad622cbdb2b28a165f1d68a2637c1cc582273ced989b36f926a. 33 weighted animated local meshes, 98,364 non-indexed source vertices, 9,105 weight key samples, LINEAR. Original source code PortalSurface897.cs: PortalRayMesh897 refits exact per-pose local boxes, BOREAS already has independent swept bounds; MORPH uses 75 source rays per sliced patch (15x5) plus broad-phase/ray queries. Study transcribes the source BVH split, traversal, triangle/axis maths into standalone C++ on Dot Linux x86_64 GCC 14.2.0; this is NOT native C# or iOS performance. Actual mesh data but deterministic local axis-aligned rays, not actual world transforms/site search. Compare exact refit against independent component swept bound and correlated authored linear endpoint bound (+rounding slack). All actual triangles remain unchanged; no game implementation or new artifact.

Reproduce from original user GLB only (not duplicated here):
  python Stage88ExtractMorph.py /path/to/four_spheres_morph760.glb
  g++ -std=c++17 -O3 -ffp-contract=off -fno-fast-math Stage88MorphStudy.cpp -o morph_study
  for n in 1 5 15 75; do ./morph_study "$n"; done

72 interpolated native GLB pose samples per node, 3 rotated execution orders, 684288 baseline local rays, 1,368,576 candidate comparisons, 254,959,488 bound component checks across runs. Zero hit or nearest-float-bit mismatches. Median test times including per-pose refit but excluding one-time swept construction and common pose generation, milliseconds:
rays per mesh/pose | original refit+ray | independent | correlated
1 | 12.552 | 2.310 | 0.884
5 | 14.486 | 9.431 | 3.813
15 | 19.095 | 32.108 | 13.165
75 | 55.990 | 169.862 | 85.796

With 75 rays, correlated boxes visit 4,447,782 nodes and 6,219,371 triangles vs exact 2,478,256 nodes and 1,037,418 triangles in each trial. Large search penalty dominates saved refit. At low ray loads sometimes beneficial, but real mixed-world workload unknown; 15-ray trial had a regression. Decision: DO NOT replace MORPH per-pose exact BVH with globally swept BVH. No quality, physics, native runtime or gameplay changes. Investigate lazy refit after conservative bundle broad phase or measure actual native render packet subphases; no performance claim until real runtime verified. This is separate from build84 TUNEL and stage86 Metal.
