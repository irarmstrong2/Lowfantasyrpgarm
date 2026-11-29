# Opening film treatment: review and handoff

`opening_film_art.gd` is an opening-only presentation helper, separate from Claude's stage, shot data, player, timing and sound. It adds a subtle cool night / muted daylight screen grade and vignette beneath the cinematic UI, a graduated subtitle backing, and revised subtitle, speaker and black-card typography. A small rule fades with the existing title-card text. The existing player still determines all timing and fades. The current opening art helper is installed in both sides of the comparison; the only camera change is shot 4.

## Postern

The new moving shot uses eye/target/FOV endpoints `(60, 2.5, 57) -> (63.5, 1, 55.8), 52°` and `(60, 2.5, 58.8) -> (64.8, 1.05, 58.7), 48°`, preserving the shot duration, easing, door hinge and figure path. The silhouette becomes visible as it leaves, with the postern visible on the left earlier in the shot; the unmodified view was almost entirely blocked. A nearby existing rectangular stage object still obscures much of the doorway and the figure at the beginning. The postern also reads as a freestanding leaf rather than a door visibly set into a sea wall. Framing alone does not resolve those stage issues; Claude should review the stage geometry and the figure's entry path. No stage props were moved or removed by this pass.

## Integration hook

No shared opening or player file has been edited. In `scripts/cutscene/opening.gd`, immediately after `player.play(scene, stage)`, the manual-review equivalent is:

```gdscript
load("res://scripts/fx/opening_art.gd").install(stage, player)
load("res://scripts/fx/opening_film_art.gd").install(stage, player)
```

The second install is idempotent and parents its grade and lifecycle to the opening stage. It listens to `shot_started`, which presently fires after the player resolves camera marks and before its first camera update; it temporarily replaces `player._cam_marks` for shot 4. It also styles the player's existing private label and UI fields after `play()` builds them. These private fields are an adapter for the current player, not a stable public contract, and Claude is currently editing that file. For durable integration, expose a per-shot visual callback after camera marks are resolved and before `_update()`, accepting replacement marks/FOV, and expose presentation controls after UI creation with a scene-owned layer below subtitles. Keep the callback independent of words, cue timing, input and transitions. Remove the private-field adapter once the public hooks exist; rerun real-scene captures after integration.

## Evidence and limits

`docs/art-reviews/opening-film-polish/before` and `after` hold actual opening-player frames for all 12 shots at 50%, with 20% and 85% samples for shots 3, 4, 6, 7, 9 and 10. Both runs use the same stage dressing and seed; each matched pair has the same playback time, words, actor transforms and visibility. Shot 4 intentionally has a different camera; other sampled camera transforms and FOV match. Particles can vary between the separate runs. The manifests record camera, timing, actors and text.

Godot 4.7.2 Forward+ `tools/render_opening_film_polish.gd` passed comparisons of complete shot dictionaries (including sound cues and timings), the 24 playback samples, installation idempotence, explicit restoration of typography/override states, camera-mark restoration on removal during shot 4, cleanup of the grade and overlay, and skip followed by scene cleanup. There were no script or shader errors. The two shutdown ObjectDB warnings are the previously isolated pre-existing stage brazier allocations, documented in `docs/opening-art-objectdb-investigation.md`; no Claude-owned file was changed. Log: `C:/Users/irarm/Documents/Corvasse-review/opening-film-polish-final.log`.

This is a restrained grade/vignette, not a depth-of-field, grain or new bloom pass. Camera marks for other shots and all sounds remain as authored. Test at other aspect ratios and confirm integration after the scene player settles; these stills and the current private-field adapter do not prove every intermediate frame, audio output, replay or every viewport size.
