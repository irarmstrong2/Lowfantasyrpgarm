# Portable Old Baths furnishings

The three approved furnishing groups are packaged as local-origin scenes for the future room layout. They copy the current purchased art, supporting map table/candles and existing lights. The current hub layout and purchase hooks are unchanged.

| Scene in `res://assets/environment/old_baths/` | Solid footprint (X × Z) | Required fitting |
|---|---|---|
| `infirmary_furnishings.scn` | 2.455 × 4.283 m | Shelf against a west wall: inward wall face at local X = -1.30 m, facing +X |
| `forge_furnishings.scn` | 2.09 × 1.59 m | Soot against an east wall: inward wall face at local X = +1.15 m, facing -X |
| `map_room_furnishings.scn` | 3.0 × 1.5 m | Freestanding table; includes papers, book, triple candle and light |

Each root has an identity transform, with its origin at the visual floor pivot. Kit feet extend 0.12 m below that pivot, as in the current hub. The infirmary's solid bounds run from `(-1.33,-0.12,-1.6625)` to `(1.125,1.72,2.6204)`. The forge's solid bounds run from `(-1.05,-0.12,-0.53)` to `(1.04,0.595,1.06)`; its soot/light dressing extends farther, recorded as `visual_bounds`. The map group's solid bounds run from `(-1.5,-0.12,-0.75)` to `(1.5,1.284737,0.75)`.

Scene metadata records the exact source pivots, solid and visual bounds, and placement notes. Source hub pivots were infirmary `(-7.4,0.12,-0.6)`, forge `(7.45,0.12,-2.9)`, and map room `(-1.5,0.12,4.0)`. Drop the new root at the destination room's visual floor height; the old room's coordinates are not baked into its children.

These scenes contain decorative meshes and lights only. They have no collision, navigation, station interaction, NPC, saved state, gameplay script or signal connection. Render-only support floors/walls shown in fitting stills are not part of the assets. `tools/export_hub_furnishings.gd` recreates them from the actual bought hub, isolates its campaign save and validates the saved/reloaded scenes.

When Claude supplies the east hall, boiler room and upstairs area, place these scenes at their room anchors under the existing purchase flags. Replace that improvement's legacy dressing at the same time so it is not duplicated; keep the actual station/NPC interaction in the coder's room wiring. The map prefab already includes its supporting table and candle/light, so do not add a second table beneath it.

Fitting stills and exact measurements: `C:/Users/irarm/Documents/Corvasse-review/hub-prefabs-2026-11-10/`.
