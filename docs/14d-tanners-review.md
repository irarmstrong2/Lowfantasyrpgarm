# Tanners' Row trade pass — 28 November

The tannery and Varga's drying yard use unclaimed existing barrel or keg cover for shallow contained lime basins, dark tanning vats and hide frames. The original blocked footprints and colliders stay in place. The new rack is skipped when a flame is within 5 m, and the existing landmark has priority. A small hooded, shadowless work lantern adds a local warm light; the existing braziers and torches remain. Tannery `k` fixtures and their adjacent tubs are deliberately left alone so the existing fly and steam anchors keep their vessels. The pre-existing brown wall hides, tannery runoff and ordinary trade landmark remain.

Loose generated debris is suppressed only in the central four-by-four tiles of `tannery_yard` and `tanners_drying`; decor draws are still consumed. The floor, template, collision, navigation, cover and game objects are unchanged. In response to the review, the proposed central plain-dirt floor swap was removed: its straight boundary was conspicuous. The drying yard retains its original floor, including its repeated rocks. The existing Tanners' surface treatment supplies local tannery-yard wear; this pass does not claim to have fixed the drying yard's repeated stone pattern.

## Captures

Real stage-three raids, seeds 4243 and 7319, each room photographed at the exploration-matched FOV 32 and offset (12,12,12). Baseline and final are separate runs; animated lights, actors and barks may differ. After-only close views place the player on a nearby open template tile and copy the live exploration camera lens, orientation and follow offset; they are not matched before images. The centre-room view does not show every fixture, and frames may be skipped where fire clearance cannot be established.

- Tannery yard: [before](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-before/tanners_row-4243-tannery_yard-0_-1.png), [after](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-final/tanners_row-4243-tannery_yard-0_-1.png).
- Drying yard: [before](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-before/tanners_row-4243-tanners_drying-2_-4.png), [after](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-final/tanners_row-4243-tanners_drying-2_-4.png).
- Lowtown alley: [before](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-before/tanners_row-4243-lowtown_alley-0_-2.png), [after](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-final/tanners_row-4243-lowtown_alley-0_-2.png).
- Close normal-camera views, seed 4243: [lime basin and hides](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-final/tanners_row-4243-LimeBasin-near.png), [dark vat](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-final/tanners_row-4243-TanningVat-near.png), and [hide rack](C:/Users/irarm/Documents/Corvasse-review/14d-tanners-final/tanners_row-4243-DryingHideRack-near.png). The pale lime is visible near the player, but the dark vat can read as a wooden box, the rack is thin and edge-on from some angles, and the tannery still reads chiefly as barrels in the centre-room view. Some fixtures are outside that view.

The capture manifest in the final folder identifies all 15 room views plus six close fixture views. These are representative generated rooms, not every seed, stage, camera position or combat situation.

## Authored-floor and tile handoff for Claude

- `tanners_drying` uses `dungeon/floor_dirt_large_rocky` across all 64 tiles. The recurring large stones remain conspicuous over the whole yard. A rectangular visual-only floor replacement was rejected for its pasted-on boundary; consider an authored irregular worn surface or a less rocky floor in the future layout. Preserve the walkable floor, navigation, and existing cover/collision when doing so.
- `tanners_drying` has `q` kegs at row 1 columns 1 and 8, row 6 columns 3 and 6, and row 8 columns 1 and 8 (one-based). Several are at the very edge of the standard central camera, so their fitted trade silhouettes can be hard to see; some inner positions are near the row 7 braziers. Consider trade-cover placement and flame clearance together during the authored layout, preserving cover and paths.
- `tannery_yard` puts the `b` barrels around the perimeter and `k` work barrels in rows 3 and 6; edge replacement basins are not always visible from the centre of the room. Its steam depends on the existing work tubs at `k`, so any later move needs coordinated atmosphere anchors.

## Verification

The graphical `tanners_trade_art_test.gd` checks actual generated raids for both seeds, fixture bounds, flame clearance, lamps without shadows, and identical layout, navigation vertices and polygons, collision shapes and areas across the visual pass. `raid_clutter_test.gd` compares 1,600 template/seed cases and checks all other transforms and lamp placements. `district_surfaces_test.gd` checked Tanners but still reports the separate pre-existing `saltmarket retains earlier workplace dressing` failure against the current Saltmarket map; Saltmarket was not changed. The district atmosphere test and the raid suite also passed. No manual combat playthrough was performed.
