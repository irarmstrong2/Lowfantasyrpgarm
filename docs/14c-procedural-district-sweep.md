# 14c procedural clutter: district sweep and handoff

## Scope and method

Reviewed the ten procedural districts other than Saltmarket: Tanners' Row, Shambles, Weavers' Steps, Candle Lane, Goldsmiths' Walk, Bourse, Lindenhall, Outer Ward, Treasury and Keep. Quays is authored, not in this procedural sweep. Saltmarket is Claude's and was not captured or changed. The sweep used the current working tree, including concurrent uncommitted layout work; it is not evidence for a clean checkout of this commit alone.

`tools/review_14c_district_clutter.gd` instantiated actual stage-3 raid scenes for seeds 4243 and 7319 in each district. It moved the player and an exploration-matched camera (FOV 32, offset 12/12/12) to the centre of every generated cell, froze player/enemy physics, and took one 1280x720 image per cell. Seed 4243 produced nine cells per district and 7319 six: 20 raids, 150 room images, 33 distinct template IDs. This is inspection from one angle per cell, not a complete view of each room, a playthrough, every seed, or stages 1 and 2. Some actors, attack markers, lighting and particles remain active, so separate before/after runs are not pixel-identical.

The checked-in [coverage manifest](art-reviews/14c-district-clutter/coverage.json) lists all 150 views. Full pre-change images and `evidence.json` (district, seed, stage, template, cell and filename) are in `C:/Users/irarm/Documents/Corvasse-review/14c-district-audit/`; post-change shots for Tanners, Shambles, Candle Lane and Lindenhall at both seeds are in `C:/Users/irarm/Documents/Corvasse-review/14c-district-after/`. The after captures rerun the same seeded real raids with the same camera, not a reconstructed overlay. Four checked-in comparisons show one occurrence of each modified template:

- [Tanners' Row, lowtown alley](art-reviews/14c-district-clutter/tanners_row-4243-lowtown_alley-0_-2.png)
- [Shambles yard](art-reviews/14c-district-clutter/shambles-4243-shambles_yard-0_-2.png)
- [Candle Lane, chapel lane](art-reviews/14c-district-clutter/candle_lane-4243-chapel_lane-0_-1.png)
- [Lindenhall summer house](art-reviews/14c-district-clutter/lindenhall-4243-lindenhall_summerhouse-2_-4.png)

## Change and checks

Removed only `dungeon/floor_dirt_small_weeds` visual placements from `lowtown_alley`, `shambles_yard`, `chapel_lane`, and `lindenhall_summerhouse`: their raised square backing looked like loose slabs on dirt. Existing Lindenhall garden suppression remains. Other dirt, stones and props remain. `lowtown_alley` and `chapel_lane` occur in multiple districts; no Saltmarket-specific template was changed. The `cache` template also shows this square but is shared and was left alone to avoid affecting Saltmarket; see handoff below. Random draws are still consumed exactly as before.

The new `tests/district_clutter_audit_test.gd` passed 1,600 cases (80 current templates, 20 seeds each): it compares all placements and lamp transforms with the pre-suppression algorithm and requires removals in all affected templates. The edit is confined to the existing non-colliding decor selection; no collider, navigation, cover, interactive object or generator/layout code was edited. This test does not independently compare baked navigation meshes or exercise combat paths; no such before/after runtime comparison was performed for this pass. The capture runs verified that navigation was baked, not that all routes were traversable. The existing `tests/raid_clutter_test.gd` still encodes the old exclusion list and fails on `lowtown_alley` seed 0; it was left unchanged under the new-test-only ownership boundary. Its owner needs to add these four weed exclusions and update its removal assertions. Godot returned exit code 0 despite the assertion, so inspect the log rather than relying on exit status.

## Claude: tile and floor issues (no layout edits made)

Rows and columns are one-based in the current `section_templates.gd`; please confirm against your latest edits. Preserve or replace cover and its collision together and retest paths and interactions.

- `goldsmiths_assay`, row 6 columns 4–5 (`E`): two tables set for meals read as dining furniture in the assay room. The coin stacks `Q` at row 6 columns 2 and 7 stand by themselves. Consider assay/counting furniture and storage arrangements with equivalent cover. Evidence: `goldsmiths_walk-4243-goldsmiths_assay-2_-4.png` and seed 7319.
- `bourse_strongroom`, row 3 columns 3 and 6 (`E`), and row 6 columns 3 and 6 (`Q`): prepared-meal tables and separate piles of coins read oddly in the strongroom. Consider work tables and secured storage, preserving the existing coffer/interactable and cover behavior. Evidence: `bourse-4243-bourse_strongroom-2_-4.png` and seed 7319.
- `weavers_stairs`: the repeated `dungeon/floor_tile_large_rocks` floor produces large evenly spaced stone heaps over the whole steps area, visually overpowering the stairs and trade. Consider a less rocky floor while retaining the stair ramps, rails, collision and navigation. Evidence: `weavers_steps-4243-weavers_stairs-0_-2.png` and seed 7319.
- Shared `cache` dirt floor: raised square weed tiles recur in the cache rooms across the audited districts. Since the template can be reused and Saltmarket is outside this task, no global suppression was added. Decide jointly whether to change the common template or add district-aware art once Saltmarket's new map is settled. Evidence: any `*-4243-cache-1_-2.png` in the full capture folder.

The previous Bourse, Treasury and Keep handoff is in `docs/14c-clutter-review.md` and its follow-up in `docs/14c-cover-placement-review.md`; the two new table findings above are different templates.
