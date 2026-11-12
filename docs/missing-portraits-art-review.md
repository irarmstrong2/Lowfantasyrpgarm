# Missing portraits - 11 November 2026

Six 400x400 JPEGs now occupy the existing `gaoler`, `arlan`, `coss`, `wick`, `pells_man` and `jessen` portrait paths. They are GPU renders of existing KayKit parts, matching the current rendered portrait family. No source character model, rig, gameplay script or screen layout was changed.

The gaoler retains the existing Varn Knight helmet and palette. Arlan keeps the bareheaded Knight; Coss uses the bareheaded Mage. Wick reuses the already approved Tallow runner head and flat cap on the existing Rogue rig. Pell's man retains the hooded Rogue. Jessen uses the existing Rogue head with a dark hair/clothing palette and cool lighting. Warm side lighting and a stock dungeon wall provide a shared setting for the others. The first lighting trial was too bright; the delivered images use a lower side key and restrained fill.

![The six delivered portraits](art-reviews/missing-portraits/six-portraits.png)

## Genuine before and after

Before captures were made while all six asset paths were absent, before copying in the delivered JPEGs. After captures run the same actual dialogue, selling and journal code in isolated review saves. Before is left; after is right. These sheets only resize and label the original game frames.

The gaoler's dialogue is shown against both close and raid-camera views of the real breakout scene. Portraits are screen-space art; the world characters remain identical. Both views use the existing 32-degree FOV, with `(6,5,7)` and `(12,12,12)` offsets respectively. Live particles and idle animations can advance between captures.

![Close camera before and after](art-reviews/missing-portraits/close-before-after.png)

![Raid camera before and after](art-reviews/missing-portraits/raid-before-after.png)

Full-resolution paired captures also cover Coss, Wick and Arlan dialogue, Pell's man's 260x200 selling crop, Jessen's normal concealed journal entry, and a separately labeled known-identity diagnostic preview:

`C:/Users/irarm/Documents/Corvasse-review/missing-portraits-2026-11-11/comparison.html`

Jessen remains concealed while known only by reputation: `_build_people` passes an empty portrait id unless `Story.met` contains her. Her image loads and displays when that existing gate is satisfied. Only the diagnostic review save marks her met; normal saves and story rules are untouched. This distinction is recorded in the coder handoff. Coss's bare head and Wick's cap are visual targets for the separately queued hub dressing; the live actors have not been dressed in this portrait pass.

## Export and checks

`tools/export_missing_portraits.gd` renders the six images using the existing wardrobe shader and stock idle pose. It writes only JPEGs; `--out=<directory>` can direct a review export away from the production assets. `tools/render_missing_portrait_review.gd -- --tag=before|after` captures the actual screens. Its baseline must run before the six images exist; it never hides, deletes or swaps production assets to manufacture a baseline.

Six suites passed: `missing_portraits_art`, `wardrobe`, `smoke`, `scripts` (226 loaded), `story` and `prologue`. The focused test checks imported image dimensions; the real image widget and crop mode at 60/150/200/250 pixels; speaker and journal identity routing; and preservation of Jessen's concealed reputation state. Both final GPU review logs, the exporter and the focused test are clean. The editor import and broader wardrobe/smoke suites retain existing shutdown-resource warnings; headless suites retain null-material noise.

Only the six portrait assets and their own import descriptors, art tools/test, credits, review evidence and short documentation/handoff updates belong to this pass. Unrelated edits, generated `.uid` files and other generated import descriptors are excluded from staging. No push.
