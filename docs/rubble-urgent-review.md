# Rubble boulder replacement — 28 November

The raid `r` marker now draws a batch of fallen masonry and dark timbers in place of the dungeon boulder. Its existing collider and navigation source are untouched. Street barricades use broken timber beside their existing barrier and crate; the burned cart retains its cart and gains charred timber. Small floor copies are suppressed after the original random selection, leaving later clutter and lamp placements unchanged.

## Matched views

All views use a generated raid, seed 4242, stage 2, with the raid camera's 32° field of view and (12,12,12) offset. The barricade was staged on an open tile of the generated raid after its navmesh baked, because the seed's naturally generated fixture is a burned cart. Floor views centre on the same seeded rubble selection.

- Quays burned warehouse: [before](art-reviews/rubble-urgent/quays-cover-before.png), [after](art-reviews/rubble-urgent/quays-cover-after.png).
- Saltmarket burned Weighing House: [before](art-reviews/rubble-urgent/saltmarket-cover-before.png), [after](art-reviews/rubble-urgent/saltmarket-cover-after.png).
- Saltmarket burned cart: [before](art-reviews/rubble-urgent/saltmarket-BurnedCart-before.png), [after](art-reviews/rubble-urgent/saltmarket-BurnedCart-after.png).
- Staged Saltmarket barricade: [before](art-reviews/rubble-urgent/saltmarket-staged-barricade-before.png), [after](art-reviews/rubble-urgent/saltmarket-staged-barricade-after.png).
- Saltmarket floor scatter: [before](art-reviews/rubble-urgent/saltmarket-floor-before.png), [after](art-reviews/rubble-urgent/saltmarket-floor-after.png).

## Checks and limits

- The visual assembly bounds are 2.28 × 1.18 × 2.28 m against the original 2.4 × 1.2 × 2.4 m base collider. A grid at each of six heights from 0.1 to 1.1 m requires at least 70% of sample points to lie inside the visible pieces. Six affected templates contain 30 generated `r` boxes; each was checked against the generated collision shape, and a physics ray hits the top of a real box in every template. Existing generator rules can extend a collider to close narrow gaps against adjacent walls or cover; those rules remain unchanged.
- The clutter comparison passed 1,600 template/seed combinations, with only the small boulders and prior exclusions removed; all remaining transforms and lamp placements matched. Both street fixtures retain their original collision sizes, nav-source groups and random generator state.
- Saltmarket art/navigation checks passed for stages 1–3 and the pens, including navmesh paths, collision counts and job interactions. The existing street-life suite reports `BurnedCart can be reached (1.5 m off)`; the same failure was reproduced with the original street visuals. The separate Saltmarket map test expects older objective positions and pens templates and fails against the current concurrent map work. The existing cover-placement test asserts on its older cover/coffer expectations; it does not exercise the rubble cover.
- The model replacement is visual only. The map, gameplay, authored Saltmarket art and the generator were not edited.
