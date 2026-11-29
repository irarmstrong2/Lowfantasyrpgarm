# Saltmarket cycle 10 art review (28 November)

Status: the user has integrated the helper through the shared district-surfaces hook. This review and the helper/tests belong to the Saltmarket art pass; the shared hook belongs to the user and is not included in the art commit.

The hook waits for `DistrictLandmarkArt.finished` after the navigation bake, then calls `cell(cell, template, section)` for each matching layout/section pair and `backdrop(raid)`, setting `saltmarket_art_ready` when complete. The helper also refuses to run early and skips fixture-mounted details when the landmark pass recorded a replacement at that marker. A synthetic replacement test checks both cases. Grounded spills and banks remain because they do not depend on the replaced prop.

The cycle 10 pass covers all 17 authored template variants (13 named places), using water banks and salt crust, market boards, weighing balances, trade markings, gate tally boards, cage tallies, soot on the burned-house walls, quay bollard rope and muted roof batches. Cage tallies are attached to the fixed cage back and do not touch locks, gates or prisoners. Burned-house art does not dress or replace rubble; the separate rubble pass owns that work. Some details are deliberately modest at normal camera distance; check the individual captures for fit.

## Water and dust

The bright north/west pool rims were gaps between lowered water and surrounding road, showing the sky-coloured background. Visual-only dark banks fill the gap. For a cell boundary the helper checks the actual neighbour, or asks the existing backdrop shore classifier whether the outside is water: it adds a bank only at land and preserves water-to-water inlet openings. Tests cover dry and wet neighbours. The latest channel view shows the two wide pale outer strips replaced by dark banks; hairline light edges still remain on some board ends. No water plane, collision or navigation geometry is changed.

Dust is an eight-particle CPU system with fixed 12 Hz simulation, no shadows or lights, anchored at one salt-work cargo marker per applicable cell. It was filmed in a real integrated raid at the ordinary 32-degree lens over 30 frames (3.6 seconds): `C:/Users/irarm/Documents/Corvasse-review/saltmarket-cycle10/dust-motion.gif`. The soft motes are subtle against the rain and can be missed at normal distance; the effect was kept restrained rather than made into a large fog cloud.

## Integrated captures

`C:/Users/irarm/Documents/Corvasse-review/saltmarket-cycle10/` contains 1280x720 captures at the raid camera offset `(12,12,12)`. The render script waits for the actual `saltmarket_art_ready` hook and toggles the resulting visual nodes for matched before/after views. See the north and south pan, brine channel, gate, gallows, quay, sluice and salt shed images. `saltmarket_salt_sheds-pens-*` shows the real pens job. `diagnostic-no-kit.png` is a non-gameplay diagnostic. Older `contact.jpg` and some earlier pairs predate the current integration and must not be treated as final evidence.

## Verification and outstanding issues

- `saltmarket_map_art_test.gd` passes the current IDs, idempotence, landmark replacement ordering, water/water versus water/land seams, and absence of art colliders/navigation regions.
- `saltmarket_art_nav_test.gd` passed after the shared officer change was corrected: it detaches the surface hook until after the baseline bake, restores it, waits for readiness, and compares water instances, collision shapes and bodies, nav sources, polygon counts, objective-target paths and depot references. It checks that fixture art does not survive over landmark replacements, then lights a depot, cuts all gallows ropes, clears the stage-three objective and opens all three pens. Closed gates can make a job path initially empty, so this check compares before and after rather than claiming all objective paths are open at raid start.
- The full `raid_test.gd` passed with integration active.
- `district_surfaces_test.gd` checks actual cycle 10 Saltmarket art and no obsolete procedural props while retaining all other districts' assertions. Saltmarket passed. The full suite fails six pre-existing upper-city assertions that require no added nodes, which conflict with the newly integrated upper-city trade dressing. Those other districts' assertions were left unchanged for their owners.
- The older untracked `saltmarket_map_test.gd` targets superseded map coordinates and template IDs; it was not changed by this art pass.

No layout, generator, collision, navigation or shared surface-hook files were edited by this pass. The shared surface hook is a separate user-owned change and is excluded from the art commit. No push.
