# 14c item 4: procedural-room clutter

The floor dressing now suppresses only the raised weed squares in `lindenhall_garden`, the broken sword-and-shield clutter in `goldsmiths_row`, `bourse_floor`, `treasury_vault` and `keep_hall`, and random floor candles in `bourse_floor` and `treasury_vault`. These were `RaidKit` visual placements, not colliders, navigation sources, drops or interactables. Other clutter and trade fixtures stay in place. A suppressed selection still consumes every original placement draw, including all three extra weed-tile draws, so subsequent clutter and street lamps do not move.

## Matched raid-camera review

Five generated stage-3 raids, seed 4243, use the real raid scene and its exploration camera FOV 32 and offset (12, 12, 12). For each pair, the current raid is paused and the before image restores only the suppressed instances by replaying their original selection and transforms into a temporary visual batch; the after image hides that batch. The captures therefore share the same raid, camera, objects, navigation and collision. The restored batch uses normal `RaidKit` dressing, but does not receive the live surface node's private material treatment; lighting and particles may vary slightly. It is a reconstructed baseline, not a separate original-build capture. The player is moved for framing; this is an actual generated raid at the raid lens, not a recording of live play.

Files are in `C:/Users/irarm/Documents/Corvasse-review/14c-clutter/`; `evidence.json` records the selected room, camera target, nav polygon count and every removed piece and position. In the pictured room, the generator suppressed 2 broken weapons in Goldsmiths, 2 weapons and 5 candles in Bourse, 9 weed tiles in Lindenhall, 4 weapons and 4 candles in Treasury, and 4 weapons in Keep. Not all are visible in each camera frame.

- `goldsmiths_walk-before.png` / `goldsmiths_walk-after.png`: the pair of loose weapons in the shop street disappears; stalls and the strongbox remain.
- `bourse-before.png` / `bourse-after.png`: the isolated candles by the left railing and player disappear; tables, trade fixture and coin pile remain.
- `lindenhall-before.png` / `lindenhall-after.png`: the square weed slabs in the foreground disappear; the garden floor, fountain landmark, benches and stones remain. Weed squares visible beyond the room belong to a different template and are intentionally unchanged.
- `treasury-before.png` / `treasury-after.png` and `keep-before.png` / `keep-after.png`: scattered weapons disappear from the open floors; authored furniture and world fixtures remain.

The visual pass covers those five selected rooms at one seed, not every view or random layout. No replacement vegetation was added.

## Coder handoff: authored cover, not clutter

Rows and columns below are one-based in `scripts/raid/section_templates.gd`. Do not simply hide these meshes: `RaidGenerator.PROPS` assigns them collision used by combat and navigation. Move or replace cover together with its gameplay shape and retest paths, while retaining trade function.

- `bourse_floor`: `E` at row 4 columns 5 and 6, and row 6 columns 2 and 7, are dining tables with plates. In the capture they read as repeated prepared meals on the exchange floor. Consider relocating or replacing selected tables with counting/trading furniture and equivalent cover.
- `bourse_floor`: `Q` at row 4 column 3 is a loose coin stack in open floor; `treasury_vault` has `Q` at row 3 column 4 and row 6 column 5. Consider placing coin stacks beside a counting surface or storage while preserving cover.
- `keep_hall`: `E` at row 5 columns 4 and 5 are isolated dining tables in the ceremonial hall. Consider grouping them with the long tables or using more fitting equivalent cover.

`A` coffers are interactive and must remain functional. Landmark fixtures replace existing blocked props and retain their old collision; removing their visible art alone would leave invisible obstacles. These template issues were not modified in this pass.

## Verification

`tests/raid_clutter_test.gd` compares the original placement algorithm against the new output across all 63 current templates and 20 seeds each, independently checking the allowed exclusion list, every remaining kit transform, and the number and transforms of lamp nodes. This includes Quays and unrelated procedural rooms. The `quays` suite passed. `tools/render_14c_clutter.gd` captures the five matched pairs and asserts identical layout, baked navigation vertices/polygons, navigation sources, collision shapes and area state across each pair. Both new runtime scripts set isolated `Campaign.save_path` values; the capture deletes its temporary save. The Quays suite reported the repository's usual headless material warnings and exit-time resource-leak warnings despite passing.
