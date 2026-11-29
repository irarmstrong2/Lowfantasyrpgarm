# Keep trade dressing — 14d

The Keep uses military work tables, racks and armour stands on existing cover, narrow banners on the rear throne-room pillars, small work lanterns, and restrained boot wear. Central loose debris is suppressed only in the Keep's four relevant room types. The room layout, colliders, navigation sources, sky palette and existing cross-marked assets are unchanged.

The two central `E` tables in `keep_hall` are replaced visually by low weapon and armour work surfaces when each exact original batched instance is present and is not already claimed by the district landmark. If either is claimed or cannot be matched, it is skipped. Other new fittings sit within existing prop footprints. Pillar banners use a diamond, not a cross. No new object blocks movement or bolts.

## Review evidence

Matched stage-three, 32-degree exploration-camera views are in `Documents/Corvasse-review/14d-keep-baseline/` and `Documents/Corvasse-review/14d-keep-final-worktables/`. They use seeds 4243 and 7319, the same room positions, camera offset and weather; the baseline was captured from an isolated working-state snapshot just before the Tanners commit, and the final from that same snapshot plus the Keep changes. `evidence.json` records the positions and navigation polygon counts. Combatants, animations and fire effects can differ between stills. `tools/render_14d_keep.gd` reproduces the views into a new output folder; run with a real rendering driver, not headless.

The renderer-backed `keep_trade_art_test.gd` checks the fixtures, their footprints, and unchanged generated layout, navigation polygons, collision shapes and areas on both seeds. Renderer-backed Tanners and Shambles trade tests also pass. Headless Godot's dummy renderer does not return the real MultiMesh transforms needed by the existing exact-instance matcher; tests involving visual replacement must use a rendering driver.

## Template issues for Claude

- `ward_wallwalk` still has several large rectangular blocks and freestanding rails; the current arrangement reads more like scattered cover than a purposeful wall-walk. Please assess the template and combat cover before moving anything.
- `keep_throne` has no throne marker and the rear pillar banners are often outside the normal centre-framed view. The arena reads sparse, but its officer, spawns, exit and sightlines must stay clear. A future hand-built map can place a throne deliberately.
- `tests/raid_cover_placement_test.gd` currently fails its marker assertion: it expects the Keep hall's extra `E` cover at row 3, columns 1 and 6, while the current template has it at row 3, columns 3 and 4. This predates the art-only change; the test should be reconciled with the intended layout by the gameplay owner. The Keep trade test separately checks the generated collision and nav before and after dressing.
