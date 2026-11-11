# Street-fixture continuation — 11 November 2026

The five approved rebellion looks are complete and published through `4a998ac`. This continuation finishes existing integrations and the remaining street fixtures, one separately reviewed commit at a time. Reuse existing approved models and finishes; preserve gameplay, fixture bounds and identities.

## Prisoner release event — complete

The coder's `RaidEvents.prisoner_released(body, man)` hook is already implemented. `raid_world_art.gd` now consumes it instead of detaching from a later `body.used` listener. The existing model is reparented synchronously during the dedicated event, while `Man.is_queued_for_deletion()` is still false. The original reward, one-shot post, placeholder deletion, cuffs and bounded escape route remain authoritative.

Actual baseline GPU capture exposed stale material-reference diagnostics when the prisoner was cleaned up. Clearing unused per-surface overrides beneath the existing whole-mesh clothing materials removes those diagnostics. The active materials, colours and stock head are unchanged; the final GPU capture is clean. This is an ownership/cleanup correction, not a new character look.

The focused test verifies the exact event ordering across all twelve districts and nine extra layouts, including early, blocked, repeated-release and scene-cleanup checks. `prisoner_release_art`, `wardrobe`, `smoke` and `scripts` (218 loaded) passed. Independent review found no actionable lifecycle issue. No gameplay script, scene or external asset was changed.

Matched chained/released/walking/away close and raid views: `C:/Users/irarm/Documents/Corvasse-review/prisoner-event-hook-2026-11-11/comparison.html`. Baseline source and both logs are retained there.

## Street gibbet — complete

The original fixture receives the approved gallows timber/iron finish and fitted cord/noose. Its existing stock figure, head, skins, materials, `Lie_Pose`, animation tree, scale and transform remain intact. The original `Hanged` pivot and sway tween remain authoritative. The original rope mesh stays as a hidden anchor; no character model is rebuilt.

The exact original TRAITOR label and board mesh remain. Only the board's forward mounting moves, using the actual posed torso triangles rather than a guessed bounding box; two fitted cords suspend it in front of the body. The straight upper cord and collar connection clear all four posed stock head variants. Independent exact triangle probes measured minimum cord-surface gaps of 3.59 cm and 4.34 cm, including the hooded head.

`street_gibbet_art` passed all twelve occupied district fixtures, all four stock families and a freed-street no-op, covering original actor/mesh/material/pose identity, lettering, collar/axis/end-cap contact at both sway limits, continued original sway, collision/navigation, idempotence and cleanup. `street_fixture_art`, `wardrobe`, `smoke` and `scripts` (220 loaded) passed. The existing fixture test now delegates the intentionally changed gibbet finish to this focused test while retaining its other fixture guards.

Both GPU logs are clean. There are 32 matched close/raid/neck/rear views across four tiers and both original sway endpoints: `C:/Users/irarm/Documents/Corvasse-review/gibbet-2026-11-11/comparison.html`. Independent visual review found no remaining actionable issue. No gameplay script, scene or external asset was changed.

## Uprising banner and chalk — complete

The existing dungeon banner mesh is reused unchanged: 205 vertices and 97 triangles, with cloth and hardware separated by its original palette UVs. The complete asset fits the original 1.05 × 1.6 × 0.03 m cloth bounds. Pole/crossbar, original cloth and marker nodes/resources/transforms remain; only the old cloth and raised marker rendering are hidden. Pigment is projected from the exact five original rectangle positions, half-sizes and angles onto actual cloth fragments. Current green and chalk colours stay unchanged. Both sides render, with a plain green back and stock PBR lighting.

Chalk retains its original five stroke meshes and exact slogan label. An opaque matte fine-grain finish replaces the old emission without mutating the shared source material. No new emblem, wording, lighting, model topology, collision or navigation is introduced.

`uprising_marks_art` passed all four tiers in free and contested conditions plus an occupied no-op, checking source node/mesh/transform/material/label identity, exact cloth bounds, original imported mesh identity, projection and rectangle data, actual cloth coverage under the current strokes, both wall axes, missing-chalk layouts, idempotence and cleanup. `street_fixture_art`, `wardrobe`, `smoke`, `raid` and `scripts` (222 loaded) passed. Independent projection/UV/bounds and visual reviews found no remaining actionable issue.

There are 40 matched views, including eight rear banner views, with clean final GPU logs: `C:/Users/irarm/Documents/Corvasse-review/uprising-marks-2026-11-11/comparison.html`. Existing scenery/torch occlusion is retained. No gameplay script, scene or external asset was changed.

## Current remaining handoffs

The requested artist-side integrations and existing street fixture finishes are complete. The main brief still has two coder dependencies: a crew-context/cache-key hook for Ravel's already prepared saw inventory preview, and separate Old Baths rooms for the already prepared furnishings. New model designs still require their own stills-and-yes review.
