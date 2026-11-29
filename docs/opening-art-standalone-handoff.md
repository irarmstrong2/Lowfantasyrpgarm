# Opening art: standalone handoff

The standalone `scripts/fx/opening_art.gd` dresses the actual opening stage without modifying its scripts, shot data, camera, timing or words. It keeps ship and door actor roots and their existing motion, hides only the original stand-in meshes, and adds low dark hulls and furled rigging, planked iron-bound postern and gate leaves, stair framing, a restrained water light and extra roof-fire glow. Varn, the hooded figure and the stair guard use a private untextured dark head material to conceal their faces. Jessen retains the existing animated actor and head, with Commission-black clothing, a badge and a small handkerchief. It does not replace her model with the portrait model, pose her hand at her nose, or supply detailed handheld torch geometry; those are visual limitations.

## Hook for Claude

In `scripts/cutscene/opening.gd`, after `player.play(scene, stage)` in `_ready()`, call:

```gdscript
load("res://scripts/fx/opening_art.gd").install(stage, player)
```

Install only for the opening. The helper parents itself to the stage, observes the already-started first shot and future `shot_started`/`child_entered_tree` events, including delayed actors, and tolerates a repeat installation. It does not need per-shot calls. It restores touched original materials/visibility if explicitly freed, and removes its own additions with the stage. This hook has not been added to Claude's code; the captures install it manually in the separate harness.

## Framing handoff

Shot 4's approved camera is already obstructed in the unmodified baseline: the postern fills the centre and nearby wall or pier geometry blocks the lower-right view; the departing figure cannot be reviewed clearly at the sampled times. Dressing keeps the existing hinge and camera unchanged, so this needs a camera/stage mark or nearby geometry adjustment by Claude. Shot 6 also has a foreground obstruction at the right edge. Do not move the marks in this art helper.

## Matched evidence and checks

`docs/art-reviews/opening-art-standalone/before` and `after` contain actual scene-player frames with subtitles and letterboxing for all twelve shots at 50%; shots 3, 4, 6, 7, 9 and 10 are additionally captured at 20% and 85%. The two runs use identical seed, manual playback steps and existing cameras. The JSON manifests record shot time, text, camera and actor transforms; animated particles can differ between separate runs. `tools/render_opening_art_standalone.gd` reproduces the captures with the actual scene, the first run without the helper and the second with it. Use a rendering backend, for example `godot --path . -s res://tools/render_opening_art_standalone.gd -- --out=<new-folder>`.

The Godot 4.7.2 Forward+ run passed: all 24 sample states matched in shot time, words, camera transform/FOV, actor transforms and visibility; all intended actors were dressed; the helper was idempotent; original mesh visibility and materials were restored on explicit removal; added ship geometry and actor markers were removed; and holding skip still finished the scene. The run had no script or shader errors, but reported two ObjectDB instances leaked on shutdown. A subsequent controlled investigation traced both to the opening stage brazier factory; see `docs/opening-art-objectdb-investigation.md`. Log: `C:/Users/irarm/Documents/Corvasse-review/opening-art-standalone-final.log`. This does not prove every intermediate frame, full replay/prologue behavior, or the blocked postern composition.
