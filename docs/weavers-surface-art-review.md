# Weavers' Steps dye-works floor - 11 November 2026

Old blue dye now stains the existing timber beside the dye works' vat rows. Broken pigment patches and stretched runoff retain the original plank grain and joints. The colour comes from the district's existing blue-green dye palette; the current lights and stock geometry are retained.

The pass adds one material selection and one ground-only branch to the existing opaque PBR shader. Work sites come only from `k` fixtures in actual generated `dye_works` cells. No prop, model, rig, texture asset, collision, layout or gameplay hook was added. Other sections receive no dye. A layout with no dye works supplies no work sites and stays visually untreated. Local material copies retain the existing rain update.

## In-game evidence

Before is left, after is right. Actual seed-4243 Weavers' Steps raid, identical workshop, equipment, camera and lighting settings. The raid view uses the game's 32-degree FOV and `(12,12,12)` offset; the close view uses `(6,5,7)`. The player stands clear of the guard in both captures. Live idle animations, flames and particles can advance between captures. No image retouching; the sheets only resize and label the original stills.

![Close before and after](art-reviews/weavers-surfaces/close-before-after.png)

![Raid-camera before and after](art-reviews/weavers-surfaces/raid-before-after.png)

Full 1600x900 originals, dry and wet at both distances, baseline sources and logs:

`C:/Users/irarm/Documents/Corvasse-review/weavers-surfaces-2026-11-11/comparison.html`

`tools/render_weavers_surface_review.gd` restores the saved pre-pass script and shader inside its baseline process only. Both snapshots were verified against `248a61a`. Run with `--tag=before` or `--tag=after`, optionally `--out=<directory>`; baseline capture requires `district_surfaces_before.gd.txt` and `grim_surface_before.gdshader.txt` in that output directory. Both final GPU logs are clean. Dry, wet, close and raid views were inspected, and the matched sheets shown before committing.

## Validation

Eight suites passed: `weavers_surface_art`, `candle_surface_art`, `quays_surface_art`, `district_surfaces`, `wardrobe`, `smoke`, `raid` and `scripts` (225 loaded).

The Weavers suite reuses the existing real-raid preservation checks rather than duplicating the fixture. It covers seeds 4243, 4242 and 100, plus untreated Goldsmiths' Walk. It checks exact vat locations, absence of sites when the dye works is absent, original vertices and instance buffers/counts, actors, collision, navigation sources and the already baked navmesh, source-material isolation, and dry/wet/dry updates. Goldsmiths' Walk replaces Weavers as the untreated control in the earlier checks; earlier finishes still pass. The initial broad district check incorrectly assumed every seed contained a dye works; its expectation now follows the actual layout.

Focused tests and GPU renders have no resource-leak warning. Broader suites retain existing headless null-material and resource-shutdown warnings. Unrelated changes and generated `.uid` files are outside this pass. The separately placed Old Baths rooms remain pending.
