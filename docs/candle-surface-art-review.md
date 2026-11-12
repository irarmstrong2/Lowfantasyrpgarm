# Candle Lane chandlery floor - 11 November 2026

Dirty tallow spills and trodden grease now gather around the existing tubs and worktables in generated `candle_works` rooms. Broken wax islands read in the current warm light while retaining the plank joints. The first trial was too dark to read; the final finish separates dull old wax from dark grease without changing the light.

This is a small extension of the existing district surface system: eight changed script lines and one additional branch in the existing opaque PBR shader. Materials stay private to the raid. Ground and workplace masks leave raised surfaces, actors, the chapel and the street outside the work areas alone. No model, rig, prop, texture asset, layout or gameplay hook was added.

## In-game evidence

Before is on the left; after is on the right. These are genuine GPU captures of the seed-4243 Candle Lane raid, using the same generated workshop, player equipment, framing and lighting. Raid distance uses the game's 32-degree FOV and `(12,12,12)` offset; close distance uses `(6,5,7)`. Flames and particles remain live and can differ between stills. The sheets only resize and label the unretouched captures.

![Close before and after](art-reviews/candle-surfaces/close-before-after.png)

![Raid-camera before and after](art-reviews/candle-surfaces/raid-before-after.png)

Full 1600x900 originals, dry and wet at both distances, baseline source snapshots and logs:

`C:/Users/irarm/Documents/Corvasse-review/candle-surfaces-2026-11-11/comparison.html`

`tools/render_candle_surface_review.gd` restores the saved pre-pass script and shader inside its baseline process only. The snapshots match commit `29fdd9a`'s `scripts/fx/district_surfaces.gd` and `shaders/grim_surface.gdshader`. Run with `--tag=before` or `--tag=after` and optionally `--out=<directory>`; that output directory must contain `district_surfaces_before.gd.txt` and `grim_surface_before.gdshader.txt` for baseline capture. Both final GPU logs are clean. Close, raid and wet views were inspected and the matched sheets shown before committing.

## Validation

Six suites passed: `candle_surface_art`, `district_surfaces`, `wardrobe`, `smoke`, `raid` and `scripts` (224 loaded).

The focused check uses two generated Candle Lane layouts and an untreated Weavers' Steps control. It checks original vertices, instance buffers/counts, actor meshes/materials, collision, navigation sources and the already baked navmesh; exact tub/table site placement; shared-material isolation; and dry/wet/dry updates. The existing district suite also covers the earlier salt, tannery, slaughter-yard and Quays finishes. The focused suite and GPU captures have no resource-leak warning; broader wardrobe/smoke/raid logs retain existing shutdown warnings and headless null-material noise.

Ravel's crew-context saw preview is present. The Old Baths still builds one shared room with existing furnishings; separate east-hall, boiler-room and upstairs spaces remain coder work. Unrelated files and generated `.uid` files are outside this pass.
