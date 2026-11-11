# Art review round 3 — 10 November 2026

The four outstanding round-2 items were committed separately as requested: landmarks `defddc4`, chests `fc774ca`, blood `9ca758e`, Halm `0766b8e`. Halm's both-hand correction is included in that final ring pass. A dedicated prisoner-release event is requested from Claude in `docs/codex-brief.md`; no gameplay file was edited. Existing shield trophies were fitted separately in `a6c92b2`.

## Tallow's distinction — complete

A fitted flat cap follows the original head bone. Dull auburn hair and subtle stubble use the existing face shader directly on the private head surface. Only hair under the cap is recessed; skull, face and eyes retain their existing vertices. Shared Knight/Rogue meshes, rig, jug, apron, attack clips, collision and behaviour remain unchanged.

Actual full-art before/after close, raid and rear stills, plus twelve motion samples: `C:/Users/irarm/Documents/Corvasse-review/tallow-flatcap-2026-11-10/tallow-flatcap-comparison.jpg` and `tallow-flatcap-motion.jpg`. The first cap's reversed crown winding was corrected before final review. Final GPU logs are clean. `warden_tallow_art` passed with two known headless material warnings; `scripts` passed with 202 scripts loaded. Shared `wardrobe` and `smoke` results are recorded in that folder.

Early heavy-armour previews and shared prop material caching are complete below. The worn starting-tunic redesign remains closed. New rebellion-job concepts await the user's pending design response.

## Urgent prisoner-placement regression — complete

After `9860548`, the prisoner event chooses its spot before street life. The original art test reproduced empty routes in the Shambles, Bourse and Keep. The planner had searched only large-object placement spots, excluding otherwise safe floor destinations. It now searches interior floor tiles and retains all existing navigation ownership, capsule sweep, section-boundary and length checks. No actor, collision, navigation, reward or gameplay script changed.

The dedicated test passes all twelve districts at seed 4242 and nine extra layouts (three seeds per affected district), including the original blocked/early/duplicate-release checks. Routes are approximately seven metres. Actual current-art before/after close and raid captures: `C:/Users/irarm/Documents/Corvasse-review/prisoner-new-spots-2026-11-10/comparison.html`. GPU logs retain only the previously recorded four material diagnostics. Shared checks are logged as `prisoner-new-spots-<suite>.log`; the explicit release-event hook remains a separate coder request.

## Early heavy-armour previews — complete

The two static early-jack assets remove medal/ribbon and buckle faces. Original cloth corners close the chest opening flush; the structural waist strip remains closed and is remapped to cloth. A snug two-strand rope and knot replace the tidy belt. The exporter supports `--early-jacks-only` to limit saves to these two assets. No worn model or tunic change is included.

Actual ItemView inspect and small-icon captures, source measurements and preservation hashes are under `C:/Users/irarm/Documents/Corvasse-review/early-jack-previews-2026-11-10/`.

`early_jack_preview` passed chest/waist ray coverage, eight-angle rope contact, knot/end bounds, live worn-mesh and skin checks, and eleven protected SHA comparisons. The other six previews, stock Knight, worn equipment/castoffs sources and wardrobe shader are byte-identical. `armour_item_assets`, `scripts` (203 loaded), `wardrobe` and `smoke` passed. The final GPU log is clean and lists only the two intended exports. The matched sheet is `early-jack-comparison.jpg` in that folder.

## Shared prop materials — complete

Exact `Color` keys share the matte base, with separate one-sided and two-sided variants. Hood and bell request the correct culling variant. Ember and lantern glow and Tallow's apron texture duplicate the base before specialization; Halm's metal variants were already private. Existing overlays stay per wrapper.

Before/after measurement covers all twelve actual raids and seven sensitive variants (hood, bell, ember, both lanterns, apron, rings). Unique effective materials fell from 383–769 to 129–153 per raid. Every captured geometry, material-property/texture-pixel signature and overlay matches. Evidence is under `C:/Users/irarm/Documents/Corvasse-review/material-cache-2026-11-10/`; `wardrobe`, `smoke`, `world_art` and `raid` passed on the frozen code. Material sharing reduces duplication; this does not combine separately created meshes or establish a frame-rate improvement.

The mean count is 513.7 to 141.8 (72.4% fewer). All fourteen matched close/raid PNG pairs are byte-identical. `art_material_cache` passed 48 exact-key, variant-isolation and overlay checks; `scripts` passed with 204 loaded. GPU logs are clean; the focused headless run has one known dummy-material diagnostic. The side-by-side evidence is `comparison.html` in the same folder.

## Street edicts — complete approved-art reuse

The existing edicts reuse the already approved notice-board builder, fitted to their original footprint. Original heading label instances and wording remain, visibly fitted to the top rail. The hook runs before the optional-event early return and guards repeated dressing. No new model design or gameplay hook is included.

`street_fixture_art` passed all twelve occupied districts without optional events (17 original headings) and a freed-district no-op, checking labels, bounds, idempotence and original collider/navigation identity. `street_life` passed through an external isolated-save wrapper; `wardrobe` and `smoke` passed. Matched close/raid stills with the target heading visible are in `C:/Users/irarm/Documents/Corvasse-review/edict-boards-2026-11-11/edict-board-comparison.jpg`. The captured original source was retained for identical corrected camera framing; no foreground art was hidden to improve the comparison. GPU logs are clean. Independent cache review also found no actionable defects or unbounded current palette growth.

## Smouldering carts — complete existing-FX reuse

A tiny FireFX subclass starts only the existing smoke system. The private preset uses size 0.80, twelve particles, the original 3.2-second lifetime/texture/lit shading/turbulence, a cool-grey ramp and a gentle updraft. Its origin plus inherited emission offset meets the actual tilted bed. The original dark, slow brazier smoke was hidden by the cart's tall rubble; the private drift and tint now give a restrained visible wisp without altering the wreck. No cart/rubble mesh, material, transform, collider, navigation, light, sound or gameplay behaviour was changed.

`street_fixture_art` passed five naturally generated carts across the twelve occupied layouts, normal-event Quays and a freed no-op, including bed-triangle contact, footprint, original resource preservation, smoke-only output, repeated dressing and cleanup. `scripts` passed with 207 loaded; `wardrobe`, `smoke`, `world_art` and `raid` passed on the frozen code. Real matched close/raid before/after views and clean GPU logs: `C:/Users/irarm/Documents/Corvasse-review/cart-smoke-2026-11-11/comparison.html`. Smoke density, rain and NPC idle poses naturally vary between frames. The original before source and initial captures are retained in that folder.

## Final continuation record — 11 November

Commits: Tallow distinction `9cf38bc`; prisoner placement regression `302e7bb`; early previews `a58d60f`; material sharing `897fdd2`; edict reuse `de1f908`; cart smoke `33c8de7`. Final street-life checks also pass through the isolated-save wrapper. Common checks and the 207-script load ran after production changes were frozen. An independent read-only review found no actionable issues in the prisoner correction or material-sharing pass.

The user approved all five proposed looks on 11 November: gallows/condemned, informer, opened grain stores, weapon racks and townsfolk. Sheet: `C:/Users/irarm/.codex/generated_images/01a1c89d-410b-7940-bdb9-7316e0f6cc62/exec-5b546894-94cc-4e48-ae9b-80c272258084.png`. The five builds are complete, using the actual stock heads/rigs and gameplay fixture bounds; `docs/rebellion-art-review.md` records the separate parts, matched views and checks. Existing approved notice-board reuse and smoke FX are complete. The dedicated release event is now connected in artist-owned FX; the crew-context saw preview and separate hub rooms remain coder handoffs in the existing brief.
