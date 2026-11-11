# Approved rebellion art — 11 November 2026

The user approved all five looks from the displayed concept sheet: gallows and condemned, informer, opened grain stores, weapon racks and townsfolk. This satisfies the requested stills-and-yes gate. Build one part at a time, inspect genuine before/after close and raid views, run the relevant checks plus wardrobe/smoke/scripts, then commit only that part.

The sheet establishes clothing, materials and silhouettes. Production uses actual stock kit heads and rigs rather than the generated faces. The flour becomes a shallow powder spill rather than oversized kernels. Existing gameplay anchors, colliders, navigation, interactions, reward state and timings remain owned by Claude.

## Gallows and condemned

Complete. A braced timber scaffold, lever, iron fittings and planked deck surround the original traps. Stock Rogue, Mage and Barbarian characters keep their original heads, skins and rigs at normal scale; stock hood cloth and wrist bindings follow their poses. Original gameplay rope nodes/transforms remain, with visible fitted cords/nooses around the real collars. The scripted short drop, rescue, walk-off and visibility remain owned by the job.

The deck leaves real apertures. Only the trap-board art compensates for a rear-edge hinge, so it clears the hanging figures while the original trap node retains its scripted rotation. Cloth uses cached materials and clears unused per-surface overrides beneath its whole-mesh material, avoiding stale renderer dependencies without touching heads. Both GPU capture logs are clean.

`rebellion_gallows_art` passed actual waiting/hanged/cut/run state checks, original anchors/rewards/colliders/navigation, head/skin identity, skinned-foot and opened-door triangle clearance, cord end-cap/thickness checks and repeated dressing. `scripts` passed with 210 loaded. Actual matched views: `C:/Users/irarm/Documents/Corvasse-review/gallows-2026-11-11/comparison.html`. The same folder includes close contact and running-figure views. Independent pose/lifecycle review supplied verified controls for hinge clearance and renderer cleanup.

Shared `wardrobe`, `smoke` and `raid` suites passed on the frozen gallows implementation. No gameplay script or scene was edited.

## Informer

Complete. Plain caps, stock coat clothing, a sealed letter and trade details distinguish the chandler, goldsmith and turnkey. Their stock heads and 41-bone rigs remain intact. The existing job owns guarded/cleared states, the three choices, hanging movement, escape route and visibility cleanup. The art follows those states, fitting its visible noose to the actual collar and putting the letter away after the choice.

The actual choice UI was exercised for all nine trade/choice combinations, plus late attachment to an already hanged informer. The focused test preserves original anchors, rope resource, sign, labels, prompts, options/costs, colliders and baked navigation, and verifies repeat attachment, one completion, running/walking and cleanup. CPU-skinned kneel checks exposed boots folding below the floor; preserving their sole orientation corrected the final minimum to +0.0019 m without moving the whole figure. The gallows defaults remain unchanged.

Matched close and raid-camera views are in `C:/Users/irarm/Documents/Corvasse-review/informer-2026-11-11/comparison.html`. Both GPU capture logs are clean. The focused informer test, gallows regression, `wardrobe`, `smoke` and `scripts` (212 loaded) passed. The shared roster suite also passed during this batch. No gameplay script or scene was edited.

## Opened grain stores

Complete. Original pallets receive sealed sacks and wrapped bundles using approved goods builders. Opening reveals a torn bag and shallow flour residue at the measured floor height; the generic floating disc remains present with its original resource/transform, but hidden. The Shambles retains wrapped salt rations without flour, and Lindenhall includes the officers' wine crate.

Actual Bourse, Shambles and Lindenhall jobs, plus late attachment after opening, passed the focused test: original nodes/resources/transforms/prompts/Top/collision/navigation, footprint fit, shallow floor contact, repeated dressing and cleanup. Each store still brings two soldiers, and the job only completes once all stores are open and the real section-cleared event fires. `wardrobe`, `smoke`, `scripts` (214 loaded) and `raid` passed. Both GPU logs are clean, and independent visual review found no defects.

Matched close and raid views: `C:/Users/irarm/Documents/Corvasse-review/stores-2026-11-11/comparison.html`. No gameplay script or scene was edited.

## Weapon racks

Complete. Tanners' Row has five upright pikes; the Outer Ward mixes three approved bill item assets with two pikes. Linked chains and padlocks belong beneath original `Bar`, and weapons beneath original `Arms`; opening leaves an empty timber frame. Source mesh resources, transforms and colliders remain intact.

The full weapons fit the existing 2.1 × 0.5 m envelope and 2.05 m tip height. Independent triangle clipping exposed a small rear-blade/upper-rail intersection. Reducing only replacement rail depth to 0.08 m at z −0.02 m clears the blades and shafts while retaining the original staggered bill positions and orientation. The focused test also guards crossrail clearance and upright head-to-haft widths.

Actual Tanners' Row and Outer Ward jobs, normal and late attachment, passed: original anchors/resources/prompts/visibility, unchanged collision/navigation/timer, first and timed second reinforcement waves, no more waves after all four openings, one completion on the real cleared event, idempotence and cleanup. `wardrobe`, `smoke`, `raid` and `scripts` (216 loaded) passed. Final GPU logs are clean and independent fit/state review found no remaining defects. Matched close and raid views: `C:/Users/irarm/Documents/Corvasse-review/racks-2026-11-11/comparison.html`. No gameplay script or scene was edited.

## Townsfolk

Next. Give the four city tiers civilian clothing on existing stock bodies/heads, preserving cowering, fleeing and freed-street watching. Reuse the fitted civilian helper from the earlier parts and retain animation clearance around knees and hands.
