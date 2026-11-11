# Art review round 2 — 10 November 2026

Continuation requested by the user. Corrections follow the new list in `docs/codex-instructions.md`, with separate commits and real before/after stills. Existing approved designs and core rig/engine remain the boundary. The conditional starting-tunic redesign is not being reopened.

## 1. One shield at Rusted — complete

Heavy stage zero hides only the stock Round_Shield geometry's render layers, shadow and GI. Its node remains in place, so the door boards and earned trophy children keep working. Later heavy tiers and every leather tier restore the saved original geometry settings. The boards carry the shared hit-flash overlay.

`shield_only_art_test` passed 36 armour/arming combinations, including same-instance changes, chain/sword/armed states, trophy anchors, original head/collision and hit flash. Actual Quays idle, guard, roll, flash and all armour stages rendered with clean GPU logs. Before/after: `C:/Users/irarm/Documents/Corvasse-review/round2-shield-2026-11-10/shield-comparison.jpg`.

Shared checks for the character corrections passed: `scripts`, `wardrobe`, `smoke`, with logs `round2-character-<suite>.log` in the same review folder. Further items are being completed and recorded individually.

Existing separate finding: Dask's seal and Varga's knot sit behind the stage-zero boards. This mounting-depth issue is preserved for a separate small correction after the six review items; it is not mixed into the shield geometry fix.

## 2. Tallow's face and hair — complete

The runner now uses a private, cropped Knight-derived head on his original Rogue rig: shorter crown, dark hair, level mouth, no long nape or earring. The shared Knight resource, Brenner, Nell, warden, outfit, jug grip and combat stay unchanged. Bone-name remapping preserves the existing head attachment and animation.

The actual current costume was captured before editing; the matching after includes close, raid and back views, throw/run/hit/death poses and the actual jug release. `warden_tallow_art_test` passed after updating only the explicitly revised Tallow head expectations. Before/after and motion sheets: `C:/Users/irarm/Documents/Corvasse-review/tallow-face-2026-11-10/`. The original head script snapshot is preserved with the before captures.

The shield correction is committed as `8886f01`.

## 3. District landmarks — complete

All twelve main landmarks now have tall silhouettes, with smaller trade fixtures replacing eligible existing props in each section. The Keep has a tall carved throne back and wider banners. Original collider/navigation data and untouched prop transforms are retained. Only the Outer Ward's wall-only gatehouse lacks an eligible smaller replacement.

Real GPU before/after comparisons and section proofs: `C:/Users/irarm/Documents/Corvasse-review/landmarks-round2-2026-11-10/gallery.html`. All twelve district placement checks and five-seed candidate checks passed with the GPU; render logs are clean. Headless MultiMesh transforms are zero, so placement assertions use the real renderer. The final common `wardrobe`, `smoke`, `raid` and `world_art` checks passed; `scripts` passed again immediately before this commit (202 scripts).

## 4. Closed dispatch chests — complete

Six closed district identities now follow the existing shell and hinge, with no change to contents, rewards or footprint. The test checks distinct sealed signatures, unchanged interiors, collision bounds and repeated dressing. `objective_art_test` passed, with only the known headless material warnings; GPU renders are clean. Shared `wardrobe` and `smoke` checks passed, and `scripts` passed immediately before this commit.

The actual pre-edit costume and matching close, raid and opened views are in `C:/Users/irarm/Documents/Corvasse-review/dispatch-chests-2026-11-10/`. The before images include the previous complete art, rather than hiding the art layer.

## 5. Courier bloodstain — complete

The same two floor planes now make a larger dark pool and small drop, above the real supporting floor. An optional blood-only shader mask gives a continuous irregular edge instead of the dry residue's tiny checker-like fragments. The default dry residue maths is unchanged. No geometry count, collision, navigation or interaction change.

Matching real close and raid stills are under `C:/Users/irarm/Documents/Corvasse-review/blood-round2-2026-11-10/before/` and `after/`. `world_art`, `wardrobe`, `smoke` and `raid` passed on this final shader, and `scripts` passed again immediately before commit. GPU output has no shader errors; the four existing material diagnostics also occur in the unchanged before render.

## 6. Halm's rings — complete, including round-3 visibility correction

Both unchanged fists now carry fitted bands, raised seals and a thumb signet. At raid distance they read as two gold hand accents; individual rings are close detail. The existing stab wind-up occludes the hands naturally. No hand enlargement, grip or weapon change.

Final before/after sheet: `C:/Users/irarm/Documents/Corvasse-review/round3-halm-2026-11-10/halm-comparison.jpg`. Idle, slice and stab views preserve the original animation. `halm_rings_art`, `scripts` (202 loaded), `wardrobe` and `smoke` passed; the GPU log is clean. The dedicated test checks both hand anchors, contact with the stock fists, unchanged meshes/skins/combat for all twelve officers and no new collision. The shared wardrobe shutdown warnings match its pre-existing 21-object/8-resource baseline.

Round-2 commits: shield `8886f01`, Tallow crop `42a0335`, landmarks `defddc4`, closed chests `fc774ca`, blood `9ca758e`. The latest review additionally requests a cap/stubble distinction for Tallow, two heavy-preview corrections, material caching, and an explicit coder-owned prisoner-release event. Halm's both-hand request is included here. The conditional worn-tunic change remains closed.

## Separate follow-up: shield trophy mounting — complete

The existing knot, seal and plume meet the contacted plank or strap surface, retaining their horizontal/vertical layout. All other shield offsets remain unchanged. Old trophy nodes are detached before queued deletion, avoiding name collisions during same-frame re-dressing.

`shield_trophy_fit_test` passed 36 armour/arming cases, all eleven trophies, same-rig refresh and repeated dressing; original head, anchors and collision remain unchanged. Final `scripts`, `wardrobe` and `smoke` passed. Before/after and equipment-switch sheets: `C:/Users/irarm/Documents/Corvasse-review/shield-trophy-fit-2026-11-10/`. The long GPU switch sequence emits four native light-index diagnostics; an isolated run of the identical sequence against the committed baseline reproduces the same four messages (`shield-trophy-committed-control.log`).
