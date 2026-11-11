# Approved rebellion art — 11 November 2026

The user approved all five looks from the displayed concept sheet: gallows and condemned, informer, opened grain stores, weapon racks and townsfolk. This satisfies the requested stills-and-yes gate. Build one part at a time, inspect genuine before/after close and raid views, run the relevant checks plus wardrobe/smoke/scripts, then commit only that part.

The sheet establishes clothing, materials and silhouettes. Production uses actual stock kit heads and rigs rather than the generated faces. The flour becomes a shallow powder spill rather than oversized kernels. Existing gameplay anchors, colliders, navigation, interactions, reward state and timings remain owned by Claude.

## Gallows and condemned

Complete. A braced timber scaffold, lever, iron fittings and planked deck surround the original traps. Stock Rogue, Mage and Barbarian characters keep their original heads, skins and rigs at normal scale; stock hood cloth and wrist bindings follow their poses. Original gameplay rope nodes/transforms remain, with visible fitted cords/nooses around the real collars. The scripted short drop, rescue, walk-off and visibility remain owned by the job.

The deck leaves real apertures. Only the trap-board art compensates for a rear-edge hinge, so it clears the hanging figures while the original trap node retains its scripted rotation. Cloth uses cached materials and clears unused per-surface overrides beneath its whole-mesh material, avoiding stale renderer dependencies without touching heads. Both GPU capture logs are clean.

`rebellion_gallows_art` passed actual waiting/hanged/cut/run state checks, original anchors/rewards/colliders/navigation, head/skin identity, skinned-foot and opened-door triangle clearance, cord end-cap/thickness checks and repeated dressing. `scripts` passed with 210 loaded. Actual matched views: `C:/Users/irarm/Documents/Corvasse-review/gallows-2026-11-11/comparison.html`. The same folder includes close contact and running-figure views. Independent pose/lifecycle review supplied verified controls for hinge clearance and renderer cleanup.

Shared `wardrobe`, `smoke` and `raid` suites passed on the frozen gallows implementation. No gameplay script or scene was edited.

## Informer

Next. Use the existing waiting/choosing/hang/run/keep states, a plain cap and coat with a letter, and chandler/goldsmith/turnkey signs and trade details. Retain names, choices and original motion.

## Opened grain stores

Next. Keep original `Top` and used state, show sealed sacks while closed, then torn sacks and a low flour spill on the actual floor. Preserve waves, counters and collision.

## Weapon racks

Next. Fit existing bill geometry and simple pikes head-up within the original rack envelope, with linked chain and lock. Art follows the original `Arms` and `Bar` visibility; opening leaves an empty frame.

## Townsfolk

Next. Give the four city tiers civilian clothing on existing stock bodies/heads, preserving cowering, fleeing and freed-street watching. Reuse the fitted civilian helper from the earlier parts and retain animation clearance around knees and hands.
