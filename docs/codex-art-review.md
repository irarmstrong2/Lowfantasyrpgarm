# Art corrections approved — 10 November 2026

The newer corrections from Claude's rendered review are tracked separately in `docs/codex-art-review-round2.md`.

The user explicitly chose the **untouched stock KayKit Knight** shape, haircut and body proportions, then authorized **only the scar and darker hair colour** on 10 November. Keep the original mesh, mouth and expression. Keep the approved new armour. Leathers are a complete alternative set that replaces the torso, arm armour, greaves and heavy cape; they must never become a recolour over plate.

## Fix list completed

| Item | Commit | Result |
|---|---|---|
| 1 | `4947e6f` | Original Knight head mesh, skin weights, palette and body proportions. No face repaint or custom limb-length modifier. |
| 2 | `1879452` | Dull cast-off tunic, surface patch/stains, worn belt and damaged hem. Later mail/plate retained. |
| 3 | `ceadeaf` | Readable officer coats and history props; Sorn carries his cleaver, Kask carries an upright wall shield through the existing attack poses. |
| 4 | `0bd31af` | Distinct axe, hooks, maul and cane tiers; Oddo uses the existing two-handed idle for the maul. |
| 5 | `e0f0f22` | Morrow gains visible sword-hand wraps, a shin brace, then an integrated cheek scar and torn coat. |

No push. Each fix was rendered before and after and committed separately. Gameplay attack timing, reach, collision and combat profiles were not changed. The user authorized three art agents to assist; their changes were reviewed before committing.

Review gallery: `C:/Users/irarm/Documents/Corvasse-review/art-fixes-review-2026-11-10.html`. Source stills and logs sit alongside it in `stock-knight-2026-11-10`, `castoffs-2026-11-10`, `officer-fixes-2026-11-10`, `weapon-fixes-2026-11-10` and `morrow-fixes-2026-11-10`.

Checks passed: `stock_knight_art`, `castoffs_art`, `leathers_art`, `officer_art`, `officer_readability`, `crew_weapon_art`, `weapon_tier_readability`, `morrow_art`, `morrow_mark_readability`, plus final shared `wardrobe`, `smoke`, `scripts`, `raid` and `roster`. The final shared suites ran after all three agents froze their art changes. The original Knight/armour/leather integration also received an independent read-only review.

## Preserved work and next step

The user approved fixes 1–5 and explicitly said to continue on 10 November 2026. That review gate is satisfied. The prior concept approvals for the revised hooded leathers and environment/objective sheets remain valid; do not ask the user to approve those same concepts again.

The completed leather fitting work is committed as `cb054ab` in `brenner_leathers.gd`, its shader/test, and the small equipment/wrapper hooks. All four stages now fit the stock head and rig. The leather swap test passes, including switching back to the heavy set and retaining trophy anchors. The four-stage in-game gallery is `C:/Users/irarm/Documents/Corvasse-review/leathers-final-2026-11-10/four-stages.jpg`.

The completed Old Baths furnishing pass is committed as `0c89c61` in `hub_improvements_art.gd`, `environment_art_parts.gd`, `work_residue.gdshader` and the visual-only hook in `old_baths.gd`. Its purchase/restore test and in-game before/after views passed. The comparison is `C:/Users/irarm/Documents/Corvasse-review/hub-final-2026-11-10/comparison.jpg`.

Part 13 is complete: twelve fixture landmarks, twelve supply skins, six dispatch interiors, world objects, event dressing and a distinct lieutenant. All are visual children of the existing raid scene. The specific art tests pass. Landmarks also passed actual GPU checks in all twelve districts: exactly one fixture replaced, all other placements/collisions/navigation preserved. Headless Godot does not retain MultiMesh instance transforms, so its landmark test covers builders and candidate selection only. Review directories: `landmarks-2026-11-10`, `objectives-2026-11-10` and `world-art-2026-11-10` below the same Corvasse-review folder.

After integration, `wardrobe`, `smoke`, `scripts`, `raid` and `roster` each passed once. Logs are `integrated-<suite>.log` in the review folder.

Follow-up 3a is already covered by `ceadeaf`: Ferren's stock and both crossbow arms project beyond her coat, and Strand's board hangs visibly below his cloak. All twelve raid-distance stills are assembled in `officer-fixes-2026-11-10/all-twelve-raid-labeled.jpg`.

Follow-up 5a moves Morrow's shortened final-mark coat tail onto the exposed side, away from his satchel, and cuts the underlying skirt to match. The missing section now reveals the braced leg in the raid view. Before/after and walking/attack stills are in `morrow-hem-2026-11-10`; `morrow_mark_readability` and the shared suites passed.

Follow-ups 1a–1b are complete: Brenner has darker brown-grey hair with grey temples and a pale healed scar through one brow into the cheek. The helper retains the exact original head mesh resource, every vertex, UV, normal, bone weight, stock skin texture, mouth and hit-flash overlay. A small material lookup attaches the surface colour to the original face in motion; there is no face shell. Specific tests `brenner_head_details`, `stock_knight_art` and `leathers_art` pass. Matched flat light and actual Quays stills are in `brenner-surface-2026-11-10/surface-comparison.jpg`.

The user approved the four new enemy looks on 10 November: Commission duellist, harbour warden, Tallow lad and Varn pavisier. Concept: `C:/Users/irarm/.codex/generated_images/01a1be1b-e8f5-7651-b7ca-bcb49fb7e1b8/exec-fe818450-a8e2-4639-8774-01430c3c8609.png`. They are built on the existing rigs, through two scoped FX helpers and the character wrapper's visual hook. The duellist replaces plate with civilian coat parts and a thin blade. The warden has fitted oilskins, hat and boathook; the Tallow lad has a smock, pot sack and sealed clay jug. The pavisier has a tall painted wooden shield and uses the existing guard layer while active. Body collision, action timings and damage profiles remain unchanged. Review folders: `duellist-pavisier-2026-11-10`, `warden-tallow-2026-11-10` and actual district views in `new-enemy-raids-2026-11-10`.

Additional local commits: district/world art `dda339d`; Morrow's exposed hem `95dbafa`; standalone item assets `c308b86`; Brenner's surface-only finish `54c55b3`; four approved enemy looks `7672c4f`. The combined review gallery is `C:/Users/irarm/Documents/Corvasse-review/approved-art-progress-2026-11-10.html`.

Final enemy integration passed `duellist_pavisier_art` and `warden_tallow_art`, then `wardrobe`, `smoke` and `scripts` after both helpers were frozen. Actual district captures rendered cleanly for all four enemies. Head surface checks also passed their final `wardrobe`, `smoke` and `scripts` run. No push was made.

The user subsequently authorized a push. GitHub `main` was verified at `6696a06`, including the interleaved committed work. The next continuation integrates six weapon preview mappings: all four axe/hooks/maul/cane/sword stages and Oddo's existing bill. The primary sword and bill assets are exported from the actual equipped models. Stats, names and moves are unchanged. The actual inspect widget and icon baker rendered every mapped tier before and after; `items`, `crew_weapon_art`, `wardrobe`, `smoke` and `scripts` passed. Images/logs are under `inventory-weapons-2026-11-10` and `inventory-final-*.log` in the review folder. No new test modifies Claude's active item suite.

The next art continuation also integrates eight armour item scenes: heavy `jack_0–3.scn` and light `leathers_0–3.scn` in `assets/items/crew_armour/`. Each is a static garment-only export of the approved worn look; no head, limbs, rig, scripts, weapons or trophies enter the item scene. All eight pass their load/bounds check and actual metadata-driven ItemView render. Comparison and integrated stills are in `armour-items-2026-11-10`; its GPU render log is clean.

Ravel's existing bone saw is also exported as `saw_0.scn`, with exact geometry/material checks across all four equipped tiers and saved-asset reload. Its real ItemView fitting is in `ravel-saw-item-2026-11-10`; the source shared sword metadata remains unchanged. A precise crew-context/cache-key integration note is in `docs/crew-weapon-item-art-handoff.md` for Claude's UI work.

## Handoff to Claude

The current Old Baths is still one 18 × 18 room. The brief's east infirmary, boiler room and upstairs map room do not yet exist in `old_baths.gd`. The current dressing remains in the existing work areas. Three portable furnishing scenes are now ready in `assets/environment/old_baths/`, with original materials/lights and no gameplay/collision/navigation. Saved-asset and fitting checks passed. `docs/old-baths-furnishing-assets.md` records exact anchor and wall requirements for the room layout; neutral fitting stills are in `hub-prefabs-2026-11-10`.

The prisoner walk-away is now complete as visual FX: `prisoner_release_art.gd` synchronously detaches the existing model before `Man` is freed, removes cuffs and follows a short safe in-section route using existing clips. All twelve district fixtures at seed 4242 walk successfully; the explicit blocked-exit case safely idles. Duplicate release, immediate-release/deferred-chain race, static collision, navigation identity, original reward, and scene cleanup checks pass. Stills are in `prisoner-release-2026-11-10`; `world_art`, `wardrobe`, `smoke`, `scripts`, `raid` and isolated `items` also pass. The four GPU material messages appear identically in the unchanged before and new after captures; no new renderer warning is introduced.

A concurrent ItemData parse error was unblocked with the single type annotation `var base: Dictionary = entry.duplicate()` in `summary`. That line was left with Claude's item changes, later committed in `4fecb7a`, and is excluded from art commits.

During the sixth-skill edits, `player.gd` declared `second_wind` and `_second_wind_used` twice. Only the two newly duplicated declarations were removed to unblock art rendering; the original declarations and all gameplay code remain. This correction is left with Claude's player changes, outside art commits. The coder should review the two separate Second wind effect blocks while finishing that feature.

Claude's concurrent gameplay/configuration edits and unrelated generated UID files remain outside these art commits.

## Review rounds 2–3 continuation

The six second-review fixes are now separately committed: shield `8886f01`, Tallow crop `42a0335`, taller landmarks `defddc4`, sealed chests `fc774ca`, blood pool `9ca758e`, and both-hand Halm signets `0766b8e`. Existing plank-shield trophies are fitted separately in `a6c92b2`. Detailed evidence, test results and the remaining third-review requests are in `docs/codex-art-review-round2.md`. GitHub main was verified at `9ca758ec210bf518ebfb483efd3d0652bec28701`; subsequent finished corrections will be pushed under the user's existing authorization.

The updated brief requests a dedicated coder-owned prisoner-release event to replace listener-order reliance. No gameplay file was edited for that request. The combined local gallery now uses the newer district/chest/blood views and records the current prisoner walk and prepared inventory assets. Rebellion-job concepts still await the user's pending design response; no model from that new sheet has been built.

The next continuation completed review round 3: Tallow's fitted cap and surface stubble, two early inventory-only rope-belt corrections, a prisoner-route regression fix for the newer placement order, and exact-colour material sharing. Actual twelve-raid material counts average 513.7 to 141.8, with identical visual properties and fourteen byte-identical render pairs. Existing street edicts now reuse the approved board finish, and burned carts reuse smoke-only FX. Individual commits, final checks and matching stills are recorded in `docs/codex-art-review-round3.md`. The combined gallery has been refreshed through these passes; all its local image/link targets were verified. The five new-model concepts remain pending, respecting the user's stills-before-building requirement.
