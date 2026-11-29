# Bourse trade details — 14d

The optional helper hangs a ruled pay register from the front edge of each existing small Bourse landmark counting table, including a strongroom when its small landmark is placed there. It supplements the existing counting-table art. It adds no collision and leaves interactive coffers and cover in place. It is not yet wired into raids.

Integration: preload `res://scripts/fx/bourse_strongroom_art.gd` and call `await BourseStrongroomArt.dress(raid)` after raid creation. The helper waits for `DistrictLandmarkArt.finished`, checks the district and is idempotent while its `BourseStrongroomArt` root exists. Removing the root removes its details. The sheet depends on the current small Bourse landmark table geometry and must be refitted if it changes. Rooms without a small landmark are skipped.

The renderer-backed `tests/bourse_strongroom_art_test.gd` passed on seeds 4243 and 7319, checking the sheet against its supporting edge and unchanged layout, collision, areas and navigation. Matched before/after views from actual raids with manual helper application are in `C:/Users/irarm/Documents/Corvasse-review/14d-bourse-trade-final/`; `evidence.json` records positions and camera. Reproduce with `tools/render_bourse_strongroom_art.gd -- --out=<new absolute folder>`. Actors and animated light can differ. This is a small register, often partly occluded at the raid camera, not a comprehensive strongroom, lighting, floor or debris redesign.

For Claude: `bourse_floor` has `D` long tablecloth tables at zero-based (row,column) (1,1), (1,6), and plain `T` counting tables at (3,2), (3,3), (3,5), (5,1), (5,6). `bourse_strongroom` has decorated meal-table `E` at (2,2), (2,5); review whether those meals suit a strongroom. The templates are unchanged.
