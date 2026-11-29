# Dropped items and Old Baths: fit review

28 November 2026. Saltmarket was excluded. This review uses the actual Old Baths and a seeded Quays raid, with the player, lighting and normal player-camera projection. `tools/review_drops_hub_fit.gd` creates an isolated campaign, takes the views, and does not alter the player's save. The camera is positioned at the normal follow offset; the player is placed at each inspection point. HUD layers are hidden. The raid movement frame uses scripted input, not a human playthrough.

## Findings

* Officer and shock-trooper loot is collected directly by `Items.pick_up`; those drops do not create ground item models. The inventory models are a separate presentation. The breakout has physical sword and plank pickups, and another concurrent change is working on their fit; this review does not claim to verify them. No gameplay change was made.
* The hall, infirmary, forge and upstairs map room were captured before and after purchase at the same camera positions. The visible furniture appears proportionate to the player and supported in these views. The bought cots replace bedrolls, and the map table changes to the purchased version. No visual adjustment was justified by these frames; the pairs compare purchase states, not a before/after fix.
* Eleven non-Saltmarket trophies were attached together to Brenner in a live Quays raid; idle and scripted movement frames were captured at the normal camera scale. No conspicuous detached or oversized object is apparent at that scale. Many small details are too small or occluded to individually judge contact from these views. This complements, rather than replaces, the earlier close pose audit. Combat, dodging and a human playthrough were not repeated here.

Views: `C:/Users/irarm/Documents/Corvasse-review/drops-hub-fit/`, including `unbought-*`, `purchased-*`, `raid-trophies.png`, and `raid-trophies-moving.png`. The furnishing views cover the main room and three upgrade rooms, not every possible NPC/service combination. The isolated render used the concurrent working tree, including the then-uncommitted district atmosphere script; rerun it after the other work settles. The screenshot tool checks for that dependency before loading the raid.

## Checks

`old_baths_rooms_test.gd` passed walking, stair, interaction, purchase, reload and navigation checks. `hub_improvements_art_test.gd` passed the purchase/restore, station and collision checks. `items_test.gd` passed. Headless runs emit the project's known null-material and exit resource warnings. No art or gameplay files were changed.
