# Shambles trade pass — 28 November

The yard, slaughter hall and Sorn's killing floor now use existing blocked table or rail markers for hanging meat, hooks, a hooded work lamp and, where there is a second unclaimed table, a low blood trough. The existing landmark takes priority: the new fittings skip its chosen table. The lamp is shadowless, and the new fittings have no collision or navigation sources. The existing braziers, cover and all gameplay stay in place.

In `shambles_yard`, the central 6-by-6 visual floor tiles use the existing plain dirt kit rather than the very rocky dirt mesh. This swap happens after navigation is baked; it matches every original floor instance before changing any, retains the 28 outer tiles, and leaves the original floor collider in place. The plain kit itself still has small stones. In all three native rooms, generated loose clutter is suppressed on central rows and columns 3–6; the old random draws are still consumed, keeping subsequent placements stable. No new central floor obstacles are added.

## Captures and limits

Actual generated stage-three raids at seeds 4243 and 7319 are captured from the exploration camera (FOV 32, offset 12,12,12), with the player moved to frame each cell. The baseline was taken before this pass with `tools/review_14c_district_clutter.gd`; the after set uses `tools/render_14d_shambles.gd`, which waits for `ShamblesTradeArt`'s explicit completion marker and asserts it before every shot. Time-dependent effects and actors can differ; these are separate live raids, not a frozen-scene toggle.

- Yard: [before](C:/Users/irarm/Documents/Corvasse-review/14d-shambles-before/shambles-4243-shambles_yard-0_-2.png), [after](C:/Users/irarm/Documents/Corvasse-review/14d-shambles-final/shambles-4243-shambles_yard-0_-2.png). The hanging rail and less rocky centre are visible at the normal lens.
- Hall: [before](C:/Users/irarm/Documents/Corvasse-review/14d-shambles-before/shambles-4243-slaughter_hall-0_-1.png), [after](C:/Users/irarm/Documents/Corvasse-review/14d-shambles-final/shambles-4243-slaughter_hall-0_-1.png). The rack is at the right edge of this framing; the trough is partly hidden by furniture.
- Killing floor: [before](C:/Users/irarm/Documents/Corvasse-review/14d-shambles-before/shambles-4243-shambles_killfloor-2_-4.png), [after](C:/Users/irarm/Documents/Corvasse-review/14d-shambles-final/shambles-4243-shambles_killfloor-2_-4.png). The work rack is visible near the back.

Seed 4243 covers two slaughter halls, one yard and the killing floor; seed 7319 covers a yard and the killing floor, but no slaughter hall. All other cells in those generated raids are also captured for context. The shared Low Town alley, generic start, objective, cache and quiet rooms receive no new Shambles-specific fittings; they remain for a later district-wide room review. This is not an audit of every random seed or every possible raid stage. The screenshots sometimes include combat indicators and barks; the capture tool freezes physics, not all visual activity.

## For Claude: authored tile observations

- In `shambles_yard`, the sole butcher-table `T` is row 2, column 7 (one-based): it sits at the far side and the rack fitted there is mostly outside the centre-framed raid view. The new visible hanging rail uses an existing `B` fence; consider the table's placement when the district gets its hand-built layout. Keep its cover when moving it.
- `shambles_yard` specifies `dungeon/floor_dirt_large_rocky` for the entire floor. Its repeated rocks were the dominant visual scatter even after loose clutter was reduced. The present central replacement is visual only; a future authored floor can replace it if it retains the same navigable floor and cover.
- No other individual tile was established as misplaced by these two views. In the hall the table rack and trough can sit at the edge of the standard framing or be obscured; their readability should be revisited with the new layout, rather than moving cover in this pass.

## Checks

`tests/shambles_trade_art_test.gd` ran with the renderer on two real raid seeds. It verifies the finished art node, table/rail fixtures, shadowless lamps, absence of new collision, rack and trough footprints, the 36 central floor-instance removals and 28 retained perimeter instances, and identical layout, collision shapes, areas, navigation mesh and navigation sources before and after dressing. Headless rendering cannot provide the MultiMesh instance data needed for the floor check; use the graphical renderer for this test.

`tests/raid_clutter_test.gd` passed 1,600 template/seed cases, checking that only the intended Shambles centre and prior exclusions are removed and every other placement and lamp transform stays the same. The broader `district_surfaces_test.gd` reached and checked Shambles but reported an unrelated existing failure, `saltmarket retains earlier workplace dressing`, against the currently changed Saltmarket map; no Saltmarket work was done here. The shared coffer-rotation issue was separately fixed in `0976027`.
