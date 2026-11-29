# Tanners' Row cycle 11 art handoff

`scripts/fx/tanners_map_art.gd` is a separate, opt-in helper. It is **not wired into raids**.
Call `dress(raid)` once after the nav bake and after `DistrictLandmarkArt.finished` and the
existing Tanners trade pass have finished. It returns the existing `TannersMapArt` child if
already present, and returns null before landmarks finish or outside Tanners' Row. Its child
owns all the added dressing. The helper does not change the shared hook, maps or gameplay.

All 16 authored cells are keyed to the 12 places. `Y` receives hides, `k`/`q` receives work
residue and, where a complete static mesh match succeeds and the tile is neither claimed by a
landmark nor in an objective room, one fitted basin per cell. The helper leaves the collider
in place. `P` receives a small tally at the back, clear of the gate and lock. Bark chips use
existing cargo, and selected walls receive restrained work lights. Lime pits and the runoff use
private material overrides on their existing water batches, with banks only on dry neighbours;
the Hide Wharf water has a separate muted finish. A batched roof treatment sits on existing
backdrop blocks. No random sequence is consumed.

Existing armoury racks retain the separate `RebellionRacksArt` treatment. The new helper does
not add static geometry to `v` interaction tiles. Basins use the landmark matcher's all-or-none
visual replacement, and the helper restores original batches on removal if still owned by it;
call it only once other fixture-replacement passes have completed. Existing water overrides by
another owner are respected, not overwritten.

Real generated raids were rendered with the exploration camera at 1600x900, seed 4242, with
manual application on the same raid for before/after; rain and living actors continue between
captures. The complete set is `C:/Users/irarm/Documents/Corvasse-review/tanners-cycle11-h/`:
16 cells and two edge views in stage 1, a matched basin, plus conscripts and armoury views.
The view labelled `rooftops` is a near-edge gameplay view and does not conclusively show the
full distant ring; the `river` frame is the waterfront approach, not a full horizon survey.

The renderer checks all three operation stages, the conscripts raid and stage-two armoury:
all 16 cells, private water and roof batches, fixture matching, collision objects and shapes,
navmesh vertices and polygons, restoration, all three conscript-lock paths and opening the
locks, and opening an armoury rack. It does not run a full combat/escape or the complete
conscript hold. The helper has not been auto-integration tested; Claude owns that wiring.
Other seeds, every interaction angle and long-term rendering performance remain unverified.

The district remains very dark in the sampled rain. Several places receive only restrained
lights or residue, so the stills should not be taken as proof that each occupation is strongly
readable. Intrinsic floor stones and debris remain. No removed rubble test was used.
