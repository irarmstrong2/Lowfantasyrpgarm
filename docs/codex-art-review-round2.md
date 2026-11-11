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
