# District atmosphere review — instruction 14c.6 (partial)

The retained pass adds small moving moths at existing street lamps in the three Terraces districts, and up to three wall banners in each Citadel raid where a suitable wall tile occurs. It creates visual-only, shadowless meshes after the navigation bake, uses no gameplay random numbers, and adds no collision, navigation source, or new light. The existing sky hook creates at most one pass and does not create one in Saltmarket.

Real raids at seed 4243, stage 3, with the normal player-camera lens, orientation and follow offset were captured at nearby authored spawns. Paired views (before on the left, after on the right) are in `C:/Users/irarm/Documents/Corvasse-review/14c-atmosphere-delivered/`: `goldsmiths_walk-Moths.png` and `outer_ward-Banner.png`. The moths read as tiny moving points at the lamp; the still cannot demonstrate their motion. The images are representative views, not an audit of every seed or every placement.

The test runs actual raids in all twelve districts with an isolated save, checks the six supported districts for their expected visual node, verifies reapplication is idempotent, and compares the raid layout, navigation vertices and polygons, collision shapes and areas before and after the visual pass. It also confirms no pass is added for the other districts, including Saltmarket. The test uses seed 4243 and does not prove visual placement across every seed or combat situation.

Not finished: Quays gulls and mist; tannery flies and steam; Low Town laundry and smoke; Weavers' dye runoff; Citadel torch smoke. Initial prototypes either read poorly at the normal camera, appeared on the wrong fixtures, or obscured play and were removed. No Saltmarket art or scene was changed.
