# 14d: trade fire fixtures

The raid decor pass calls the independent `trade_fire_art.gd` helper after a section's authored braziers exist. It deterministically dresses selected existing `f` fixtures as a raised stone hearth or an open iron basket, retaining some original cone braziers. Each dressing is made from one or two cached meshes, attached to the existing fixture. Its original bowl is hidden; the existing embers, flame particles, flickering light, light position and sound remain. It adds no lights, collision or navigation sources, and does not draw random numbers. The original cover body and collision shape remain in place. Existing wall torches and street lamps remain.

## Coverage and limits

The automatic-integration test built one stage-three raid in every district, seed 4243. Counts are stone / basket / original cone:

| District | Fixtures |
| --- | --- |
| Quays | 2 / 2 / 1 |
| Saltmarket | 0 / 1 / 3 |
| Tanners' Row | 0 / 7 / 3 |
| Shambles | 5 / 3 / 5 |
| Weavers' Steps | 5 / 2 / 6 |
| Candle Lane | 5 / 3 / 6 |
| Goldsmiths' Walk | 3 / 2 / 6 |
| Bourse | 5 / 3 / 3 |
| Lindenhall | 6 / 3 / 4 |
| Outer Ward | 2 / 3 / 5 |
| Treasury | 5 / 2 / 3 |
| Keep | 7 / 3 / 3 |

The mix depends on the generated layout. In this sample Saltmarket has one dressed fire, and Tanners' Row has baskets and original cones but no stone hearth. Other seeds and stages were not exhaustively tested. These are raised fire fixtures, not ground-level pits; this pass does not add window glow or bracket lights. They preserve the original flame height and source instead of moving the invisible gameplay blocker or light. Depending on the camera and nearby furniture, an individual fixture can be partly obscured.

## Matched raid-camera views

Captured in six live, generated stage-three raids at seed 4243, using the same 32-degree lens and (12,12,12) offset as the exploration camera. Within each raid only the new housing and original bowl are toggled for the paired images; flame animation and actors can move between frames. The capture moves the player for framing and does not represent a manual combat playthrough. Detailed positions, templates and per-raid counts are in [evidence.json](art-reviews/trade-fire/evidence.json).

- Saltmarket permit market: [before](art-reviews/trade-fire/saltmarket-IronBasket-before.png) / [after](art-reviews/trade-fire/saltmarket-IronBasket-after.png)
- Shambles Low Town alley: [before](art-reviews/trade-fire/shambles-IronBasket-before.png) / [after](art-reviews/trade-fire/shambles-IronBasket-after.png)
- Tanners' Row start: [before](art-reviews/trade-fire/tanners_row-IronBasket-before.png) / [after](art-reviews/trade-fire/tanners_row-IronBasket-after.png)
- Candle Lane candle works: [before](art-reviews/trade-fire/candle_lane-IronBasket-before.png) / [after](art-reviews/trade-fire/candle_lane-IronBasket-after.png)
- Outer Ward wallwalk: [before](art-reviews/trade-fire/outer_ward-StoneHearth-before.png) / [after](art-reviews/trade-fire/outer_ward-StoneHearth-after.png)
- Goldsmiths' Walk chapel lane: [before](art-reviews/trade-fire/goldsmiths_walk-IronBasket-before.png) / [after](art-reviews/trade-fire/goldsmiths_walk-IronBasket-after.png)

## Checks

- `tests/trade_fire_art_test.gd` compares untouched stock fixtures before and after the helper, including the original collision, flame and light objects and transforms, verifies the global random stream, no added collision or lights, and idempotence. It checks normal raid startup across all twelve districts, nonempty baked navigation, and unchanged light, collision and nav-source identities when toggling the art.
- `tests/trade_fire_nav_test.gd` builds the same Saltmarket raid with the helper disabled and enabled. It compares generated layout, actual static collision shapes and transforms, light count and fixture-light transforms, baked navigation vertices and polygon count, and paths to the section centres. It checks one stage and seed, not every possible combat route or interaction. A rerun initially could not resolve the new `RaidScenes` type during concurrent work; after Godot registered that type, a fresh rerun passed with no script errors.
- `tests/raid_clutter_test.gd` passed 1,600 template/seed cases with unchanged surviving clutter and lamp placements.

The integration edits only the previously authorised raid-decor file; no generator, raid, map, Saltmarket art or shared district-surface file was changed. No additional lights, window glow, sky or night-palette settings were added.
