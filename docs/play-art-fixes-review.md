# Fixes from the player's screenshots

## Brown mass — identified

The screenshot in `art-reviews/bugs/quays-brown-blob-2026-11-11.png` shows Brenner beside `dungeon/rubble_half`, not a stretched civilian garment. `tools/review_quays_rubble.gd` reproduces its distinctive facets at the normal RaidKit scale without a civilian present. Reference: `C:/Users/irarm/Documents/Corvasse-review/play-art-fixes/native-rubble-half.png`. This is a scenery/readability issue; rubble remains in the burned ruins and its collision belongs to the existing level rework. No character mesh was changed for this report.

## Hanged man — corrected pose

The old `Lie_Pose`, rotated upright, folded the figure beneath its head. The art now freezes the existing rig in an upright pose with hanging arms and legs and a bowed head, retaining the original neck suspension point, scale, meshes and materials. The original gibbet sway, sign, rope anchor, collision and navigation remain in place. `street_gibbet_art_test` passes across all four stock families and the original sway extremes, including collar fit, downward limbs and cleanup. Matched close and raid views are in `C:/Users/irarm/Documents/Corvasse-review/play-art-fixes/baseline/` and `after/`.

## Oddo and Ravel — portraits from their live models

Both 400 × 400 portraits now come from `Player.set_crew` using the crew's actual costume, tint and equipment. Wider framing includes Oddo's bill and shoulders and Ravel's saw, spectacles and bottles; the old enlarged orange face crop is gone. The stock faces themselves remain unchanged. `tools/export_crew_portraits.gd` reproduces the portraits and full-body reference images without writing game saves. Before/after and matching full-body views are under `C:/Users/irarm/Documents/Corvasse-review/play-art-fixes/portraits/`. GPU export completed without script errors; the images were re-imported for the Desktop launcher.

## Quays cells — first preview only

`tools/preview_quays_trade.gd` renders the actual stage-1 warehouse and wharf before and after a review-only trial: fitted stock timber wall panels, the previously approved Quays cargo hoist on the existing crane footprints, and a cool light fill. It checks that collision nodes and the baked navigation remain unchanged. The warehouse panels remain too subtle at this distance; this is not the finished cell dressing and is not hooked into normal play. Captures: `C:/Users/irarm/Documents/Corvasse-review/quays-trade-proposal/`. The customs house, shops, market, steps, boats and door art remain to be dressed.
