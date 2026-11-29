# Harbour water motion — review and integration handoff

The generator's section and backdrop water planes retain their existing mesh, transforms and colliders. `harbour_water_art.gd` assigns per-batch private material overrides in Quays and Saltmarket only; the shader copies each source's albedo, metallic, roughness and emission values. Two slow, world-space ripple phases produce a restrained change in surface light and normals. Vertices, banks, water height and navigation are unchanged. Adjacent section and horizon batches use the same world-space phase. Existing material overrides owned by something else are skipped rather than replaced.

## Integration

`DistrictSurfaces._apply` calls `HARBOUR_WATER_ART.dress(raid)` automatically for Quays and Saltmarket after the navigation bake. It checks that the surface node and raid are still in the tree after the wait. The helper is idempotent and owns a child named `HarbourWaterArt`; freeing that child restores each exact previous material override, except where another owner has since installed a different override. Freeing the raid releases the helper. The generator and shared raid code are unchanged.

## Captures

Two matched real stage-three raids, seed 4243, at 1280x720 using the normal 32-degree lens and `(12,12,12)` camera offset. Each side is a 24-frame sequence captured at 0.16-second intervals in the same raid and camera position. Environmental lights can animate between the before and after segments.

- [Quays moving comparison](art-reviews/harbour-water/quays-motion.gif) and [full-resolution still](art-reviews/harbour-water/quays-comparison.png).
- [Saltmarket moving comparison](art-reviews/harbour-water/saltmarket-motion.gif) and [full-resolution still](art-reviews/harbour-water/saltmarket-comparison.png).

The ripples are intentionally quiet and are easier to assess in motion than in a single frame. The sequences cover one seed and one view per district, in the current weather and lighting, not every shoreline, camera angle or hardware setting. Existing pale shoreline gaps are outside this material-only pass. Full-resolution frames and the render log are in `C:/Users/irarm/Documents/Corvasse-review/harbour-water-audit/`; `tools/render_harbour_water.gd` now waits for the automatic hook and temporarily toggles its material overrides to reproduce the paired captures.

## Checks

`tests/harbour_water_art_test.gd` passed in both headless and Vulkan runs for Quays and Saltmarket. Each raid had nine water batches. The test checks unchanged source meshes, source materials, instance buffers and transforms, plus unchanged layout, collision shapes, areas, nav sources, nav mesh and polygons. It checks repeated calls, explicit helper deletion, restoration of original materials, preservation of a replacement material installed by another owner, reapplication, and raid cleanup. Headless exit emits the project's existing null-material and resource-leak warnings; the Vulkan test completed without those warnings. No rubble art test was run or recreated.

## Automatic integration checks

`tests/harbour_water_auto_integration_test.gd` passed in headless and Vulkan runs: unmodified live startup in both harbour districts, all nine batches in each, idempotence, material restoration and raid teardown; an isolated before/after pass checks water instances, collision, areas, nav sources, navmesh and layout. All ten other districts were checked for absence of the helper. A controlled not-yet-ready raid was removed during the navigation wait without leaving the helper behind. The focused `harbour_water_art_test.gd` also passed with DistrictSurfaces detached to retain an independent lifecycle test. Headless emits the project's known dummy-renderer null-material noise. No rubble art test was run or recreated. The broader `district_surfaces_test.gd` also passed in Vulkan across all twelve districts. Its headless run reports six floor-correction placement failures in Tanners, Weavers and Lindenhall because those checks depend on renderer-backed batched placements; that run is not a pass.
