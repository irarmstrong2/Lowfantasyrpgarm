# 14c: raid door and placed-prop fit survey

Scope: player routes and placed doors, stalls, crates, roofs, signs, boats and cranes in the eleven districts other than Saltmarket. Old Baths was assigned separately. This survey itself changes no art, collision, navigation or layout files. A concurrent review identified the Quays stall-sign overlap and is handling the art correction separately; see `docs/14c-door-prop-fit-review.md` in the shared checkout. In particular, this survey is not a sign-off on every occurrence or a substitute for walking all routes.

## Evidence and coverage

`C:/Users/irarm/Documents/Corvasse-review/14c-fit-survey/` contains the full-resolution images and two JSON indexes. `evidence.json` describes 105 section-centre views (15 Quays, nine in each of the other ten districts), while `targets.json` describes 116 targeted views: 88 distinct section gates (eight per district) and 28 Quays template markers (reinforcement, stall, boat and crane). See the generated `survey-*.jpg`, `passages-*.jpg` and `quays-target-sheet-*.jpg` contact sheets for browsing. The PNGs and indexes identify district, cell or marker, and seed. Examples:

- `quays-target-09-stall.png`: market stalls, signs, wall and player.
- `quays-target-28-crane.png`: a hoist, cargo, planking and player.
- `quays-target-32-boat.png`: boat at the quay (the player was moved onto the water for framing, not evidence of a walkable route).
- `goldsmiths_walk-target-00-passage.png`: open section passage and market furniture at player scale.
- `weavers_steps-target-03-passage.png`: section edge with stairs and the room's props.
- `bourse-02-bourse_floor.png` and `keep-02-keep_hall.png`: placed tables, signs and crates in upper-city rooms.

These are generated stage-3 real raids, seed 4243, using the actual scene, player, world art and camera FOV, basis and follow offset. The capture moves the player for framing and freezes actor physics; it is not a recording of continuous play. Some labels and effects remain visible. Section gates were photographed in whatever state the generated raid produced, usually open; an image at a gate marker does not prove the entire opening is visible or that the closed barrier works. The Quays `d` markers identify reinforcement entry points, not necessarily the exact location of the visible leaf. Some roofs and walls obscure targets; dark scenes, small features, water effects and overlap prevent fine contact judgments. The same seed cannot cover other random room combinations, every placed object, entrance orientation, stage, or live combat state. No full traversal, collision/nav reachability, closed gate animation, or automatic fit measurement is claimed by this capture tool.

A concurrent review identified sign lettering intersecting stall uprights and is adjusting the FISH and CHANDLER signs. Our sampling was made while that art file was being edited, so the images must not be treated as a controlled before/after comparison or a uniform snapshot of the sign fix. The other visible crates, moored boats, hoists and roof silhouettes in these samples did not yield a further unambiguous fit correction. The prop silhouette or contact at every marker remains unverified; blank or obstructed views should not be treated as passes. The broad low walls around procedural section openings are open passages, rather than human-sized door leaves. The earlier Quays reinforcement-door review has dedicated door-by-door stills in `C:/Users/irarm/Documents/Corvasse-review/quays-door-scale/` and its existing test exercises all three raid stages. Further live traversal and alternate-seed inspection are needed to complete the user's requested every-door/every-prop review.

## Checks

- `tests/quays_doors_scale_test.gd`: passed headlessly across stages 1–3; checks visible reinforcement-door dimensions, wall fit, arrival opening, original collision shapes and baked navigation. It reported the known headless material messages and exit-time resource leaks.
- `tests/quays_cells_art_test.gd`: passed with the renderer across stages 1–3; checks retained collision shapes, navigation sources and baked mesh, gates and depot references, and that the dressing introduces no collision objects. A preliminary headless invocation reports it requires a renderer; the rendered run passed.
- Both survey passes completed and wrote their indexes; each uses a temporary campaign save. No gameplay geometry was edited, so the survey itself does not constitute a before/after collision comparison.

`tools/render_14c_fit_survey.gd` reproduces both passes; append `-- --targets` for gate and Quays marker views. The tool writes only to the review directory and a temporary campaign save, which it deletes on completion. Existing saves, concurrent changes and Saltmarket files were left alone. The shared checkout was actively changing during the survey; its results describe the captured build, not a fixed commit.
