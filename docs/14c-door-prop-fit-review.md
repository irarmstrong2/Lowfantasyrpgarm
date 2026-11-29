# 14c door and placed-prop fit review

## Scope and method

This is a sampled review, not proof that every player-walked doorway or prop fits. Saltmarket was excluded. The capture tool builds the actual raid scene using a fresh, uniquely named temporary campaign save, waits for navigation and district art, places Brenner for framing, freezes actors, and uses the live player camera's FOV (32 degrees), orientation and follow offset (13.27172, 13.27172, 13.27172). The player is teleported for stills; these are not walked routes or combat recordings. Save files are removed on normal completion. Captures and machine-readable locations are in `C:/Users/irarm/Documents/Corvasse-review/14c-fit/`.

The prop pass sampled seed 4243, stage 3: 39 marker views across Quays (6), Tanners' Row (3), Shambles (3), Weavers' Steps (4), Candle Lane (3), Goldsmiths' Walk (4), Bourse (4), Lindenhall (3), Outer Ward (3), Treasury (3), and Keep (3). `evidence-all-before.json` identifies each cell, row, column and marker. It selects the first wall, small crate, stacked crate, stall, boat and crane marker present per district, not every instance; marker replacements can mean a selected marker no longer shows its original kit prop. Stage 1 and stage 3 each have one first-section gate view per district (`*-gate-stage1.png`, `*-gate-stage3.png`; JSON files record positions). Those samples are operation stages, not a verified sweep of distinct raid-size settings. Most pictured passages are open section edges; the Quays stage-3 view is occluded by roofs. No claim is made about all openings, closed gate states or walking through them.

## Findings and correction

In the Quays Chandlers' Lane, the front uprights crossed the trade-sign boards and lettering. Both the FISH and CHANDLER signs now sit 0.40 m farther toward the front of their stall. `quays-sign-before.png` and `quays-109.png` are matched seed, location, player and camera views before and after; lighting or actor animation can differ. The lettering is visible on both pictured chandlers' stalls. The adjusted signs remain visual-only; their new position is checked against all eight matching stall markers in the generated Quays raid. The fish sign was checked by placement, not separately photographed in this pass.

In the sampled views, the small Quays boats sit at the water surface and the crane reads as a small dock hoist beside Brenner. The photographed crates and stalls generally rest on their ground surfaces; their positions and shape are often authored cover. The Quays roof and wall samples show no definite detached roof in the views inspected, but roofs can hide the player at a passage. The upper and lower district samples include different props and room lighting; they do not amount to a full audit of every roof, sign or prop variant. The boat view places the player over water solely to frame scale and is not a reachable gameplay position. A marker can also be visually replaced by a district landmark, so its screenshot cannot establish the size of the original underlying prop.

No collision, navigation, authored map, generator, district data, Saltmarket, or other shared gameplay file was changed. No changes were made to gate or reinforcement-door art. Previous Quays door sizing and Weavers stair checks are recorded in the earlier 14c work; this pass did not independently walk or visually inspect every reinforcement door. Different raid-size settings, remaining seeds and stages, all doorway variants, all fish signs, and a live playthrough remain to be reviewed.

## Verification

- `tests/quays_sign_fit_test.gd`: generated stage-3 raid, isolated save; checks eight sign label positions and no art collision nodes.
- `tests/quays_cells_art_test.gd`: stages 1–3 with art toggled, checks existing colliders, navigation sources and baked navigation are retained, and gates/objectives are unchanged.
- `tests/quays_doors_scale_test.gd`: existing stage 1–3 reinforcement-door geometry, opening behaviour, and collision/nav checks. These are numeric checks, not a substitute for walking every player passage.

Test output is saved alongside the evidence. Godot emits known headless material warnings.

A separate concurrent survey, `docs/14c-door-prop-fit-survey.md`, records broader stage-3 section, gate and Quays marker views; its sign captures span concurrent edits and are not a matched baseline for this correction.
