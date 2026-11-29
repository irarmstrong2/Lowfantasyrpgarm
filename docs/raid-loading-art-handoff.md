# Raid loading art handoff

The user approved the [three-card direction](mockups/img/raid-loading-concepts.png). These are background illustrations with no baked-in menu or progress text; the live loading card supplies its existing district, raid, officer, tip, seed and progress information.

The first six images are ready for the existing `card` override:

- Quays operation 1, “Empty the larders”: `res://assets/ui/districts/quays_01_warehouse.png` in that operation entry in `scripts/raid/district_data.gd`.
- Quays operation 2, “Take his measure”: `res://assets/ui/districts/quays_02_dispatch.png` in that operation entry.
- Quays operation 3, “Break the count”: `res://assets/ui/districts/quays_03_checkpoint.png` in that operation entry.
- Saltmarket operation 1, “Spoil the salt”: `res://assets/ui/districts/saltmarket_01_weighing_house.png` in that operation entry.
- Saltmarket quest `pens`, first job: `res://assets/ui/districts/saltmarket_quest_pens.png` in that job in `scripts/story/story_data.gd`.
- Shambles quest `lad_on_stair`, `cold_cellar` job: `res://assets/ui/districts/shambles_quest_cold_cellar.png` in that job in `scripts/story/story_data.gd`.

Claude owns those data files. Until the keys are added, the existing district pictures remain in use. The current quest merge supplies its `card`, but does not expose the quest title or objective line to the loading card; please add a presentation-only field without changing job selection. The checked Saltmarket quest card also uses a generic officer line with the wrong pronoun for Ferren; please correct the source line. Do not alter the card's minimum display time, pause, nav-ready wait or fade.

The first three pictures were checked under the real loading-card layout at 1600 × 900 and 1024 × 576, with no observed text or footer clipping. Those captures swapped in the background in a review harness: they do not prove production selection until the `card` data keys are wired.

These six cover a sample only. Each remaining operation stage, held-district raid and quest job needs its own art; see the current brief. Images were generated as illustrations and must be imported by Godot before use.
