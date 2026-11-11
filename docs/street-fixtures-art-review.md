# Street-fixture continuation — 11 November 2026

The five approved rebellion looks are complete and published through `4a998ac`. This continuation finishes existing integrations and the remaining street fixtures, one separately reviewed commit at a time. Reuse existing approved models and finishes; preserve gameplay, fixture bounds and identities.

## Prisoner release event — complete

The coder's `RaidEvents.prisoner_released(body, man)` hook is already implemented. `raid_world_art.gd` now consumes it instead of detaching from a later `body.used` listener. The existing model is reparented synchronously during the dedicated event, while `Man.is_queued_for_deletion()` is still false. The original reward, one-shot post, placeholder deletion, cuffs and bounded escape route remain authoritative.

Actual baseline GPU capture exposed stale material-reference diagnostics when the prisoner was cleaned up. Clearing unused per-surface overrides beneath the existing whole-mesh clothing materials removes those diagnostics. The active materials, colours and stock head are unchanged; the final GPU capture is clean. This is an ownership/cleanup correction, not a new character look.

The focused test verifies the exact event ordering across all twelve districts and nine extra layouts, including early, blocked, repeated-release and scene-cleanup checks. `prisoner_release_art`, `wardrobe`, `smoke` and `scripts` (218 loaded) passed. Independent review found no actionable lifecycle issue. No gameplay script, scene or external asset was changed.

Matched chained/released/walking/away close and raid views: `C:/Users/irarm/Documents/Corvasse-review/prisoner-event-hook-2026-11-11/comparison.html`. Baseline source and both logs are retained there.

## Next existing fixtures

The street gibbet still needs the approved timber and fitted cord/noose treatment on its existing figure and sway. The uprising's green banner and current chalk symbol can receive an existing-asset finish separately. Preserve the current emblem, words and faction identity; new designs still require their own stills-and-yes review.
