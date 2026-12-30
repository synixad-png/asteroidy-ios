# Stage86 — ECLIPSE exact side-plane culling, candidate only
30.12.2026 23:19 CET. No PC or public main changes, no native core/shader
or assets changes. Build84 remains the delivered service/tunnel candidate.
Verified iPhone84 full simulator job passed. Actual mission 13 stress
encode median 35.603 ms (3 windows; after excluding first crossing window
41.679 ms over two); world_planet 8.599 ms median phase. Not a physical GPU.
Original ECLIPSE GLB has 741 draws, 740 meshes, 1459 animated channels, all
materials opaque, no morph targets. Adjacent material+node groups still 741,
so merging would change authored transforms. Keep them intact. Shader
np1160StaticVertex computes projection*view*instance*node, with no vertex
displacement for ECLIPSE. Conservative local sphere against four side clip
planes; require entire sphere outside and generous rounding slack. No near/far
or occlusion culling, no loss of visible geometry; restrict to undeformed
main ECLIPSE pass, preserve original order and fallback if zero draws.
Independent study on actual sourced quantized GLB vertices, 12 source
animation sample times, 360 representative orbit views (both screen aspects;
not actual runtime camera): 266760 draw cases, 54738 rejected, independently
checked 8265438 actual source vertices; zero false rejections. Median120/741
draws outside overall, median251/741 at close eye study positions, min0/max504.
These are operation counts, NOT proof of real FPS or actual game camera.
Paired test on same actual native source frame (no time/pose changes): render
original and candidate planet to independent 320px-wide Metal targets with
same real shadow, textures, lighting, cut, transform, shader and source poses;
alternate order, compare every color pixel, count nonblack pixels and draws,
record CPU encode time. Test-only, explicitly opt-in simulator, at most six
pairs per mission. All four ECLIPSE missions on iPhone/iPad required; no device
build, no release without meaningful same-frame benefit and broader regression.
Prior GLB bind hoist (83) and matrix cache (77) withdrawn; no repetition.
Source runtime candidate only if confirmed benefit; if no benefit revert it.
