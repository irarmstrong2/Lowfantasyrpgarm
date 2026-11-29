# Fixes from the player's screenshots

## Brown mass — identified

The screenshot in `art-reviews/bugs/quays-brown-blob-2026-11-11.png` shows Brenner beside `dungeon/rubble_half`, not a stretched civilian garment. `tools/review_quays_rubble.gd` reproduces its distinctive facets at the normal RaidKit scale without a civilian present. Reference: `C:/Users/irarm/Documents/Corvasse-review/play-art-fixes/native-rubble-half.png`. The hand-built Quays omits these rubble tiles; their collision elsewhere belongs to the existing level rework. No character mesh was changed for this report.

## Hanged man — corrected pose

The old `Lie_Pose`, rotated upright, folded the figure beneath its head. The art now freezes the existing rig in an upright pose with hanging arms and legs and a bowed head, retaining the original neck suspension point, scale, meshes and materials. The original gibbet sway, sign, rope anchor, collision and navigation remain in place. `street_gibbet_art_test` passes across all four stock families and the original sway extremes, including collar fit, downward limbs and cleanup. Matched close and raid views are in `C:/Users/irarm/Documents/Corvasse-review/play-art-fixes/baseline/` and `after/`.
