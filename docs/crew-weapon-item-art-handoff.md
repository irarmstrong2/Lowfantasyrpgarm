# Weapon item previews — integrated

The four approved in-hand weapon lines now have standalone item scenes exported from their actual equipped meshes. No new design or rig change is involved. `tools/export_crew_weapon_items.gd` reproduces them from the player scene; it strips only the hand placement and combat flash overlay. Cargo hooks display as a pair; the sword-cane includes its sheath.

On 10 November, the user asked to continue. `item_data.gd` was clean, so the six visual model mappings are now integrated there. The five shaped progressions use tier-specific scenes:

| Item id | Paths for tiers 0–3 |
|---|---|
| `axe` | `res://assets/items/crew_weapons/axe_0.scn` through `axe_3.scn` |
| `hooks` | `res://assets/items/crew_weapons/hooks_0.scn` through `hooks_3.scn` |
| `maul` | `res://assets/items/crew_weapons/maul_0.scn` through `maul_3.scn` |
| `cane` | `res://assets/items/crew_weapons/cane_0.scn` through `cane_3.scn` |
| `sword` | `res://assets/items/crew_weapons/sword_0.scn` through `sword_3.scn` |
| `polearm` | `res://assets/items/crew_weapons/polearm_0.scn`, the single approved bill shape and finish |

These entries use `tint: Color.WHITE`: their materials already carry the approved finish, so `ItemModel` does not apply its generic tint again. No `model_rot` override is needed. The existing `ItemData.model_path` and `ItemModel.build` support these scenes and tier arrays; no gameplay branch was added. The export tool accepts `--lines=sword,polearm` to regenerate only selected assets.

All six mappings are verified through the actual `ItemView` inspect widget and asynchronous icon baker. Before/after renders: `C:/Users/irarm/Documents/Corvasse-review/inventory-weapons-2026-11-10`. The existing item, crew-weapon art, wardrobe, smoke and scripts suites passed; the item suite's initial temper save was isolated through a review-only launcher outside the checkout.

Heavy and leather armour previews are also integrated: `res://assets/items/crew_armour/jack_0.scn` through `jack_3.scn` and `leathers_0.scn` through `leathers_3.scn`. They use white tint and zero rotation. These garment-only exports preserve the approved worn geometry/materials without a character rig or head; `tools/export_armour_items.gd` reproduces them. Actual before/after and integrated views are in `armour-items-2026-11-10` below the review folder.

Remaining coder context: Ravel's primary saw currently shares the `sword` item id with Brenner. A distinct saw inventory entry needs its own item identity or an explicit visual crew context; globally replacing `sword` with a saw would affect Brenner.

## Ravel's saw asset is ready

`res://assets/items/crew_weapons/saw_0.scn` is an export of his actual equipped handle, blade and five teeth. Source and saved/reloaded geometry, transforms and effective matte materials match across all four tiers; the existing primary saw has a single approved shape. `tools/export_ravel_saw_item.gd` reproduces the asset and its real ItemView fitting render, without changing shared sword metadata.

The narrow visual hook is: when previewing Ravel's currently worn primary `sword`, use this asset, white tint and zero rotation. Other sword previews keep their normal paths. Thread an optional crew/model context through `ItemModel.build`, `ItemView.show_item`/constructor, `ItemView.icon` and its cache key, and the currently worn tiles/inspect calls in `stores_screen.gd`. Generic unassigned pack items and pickup toasts keep the ordinary sword preview. A new gameplay item id is an alternative, but is not needed for a display-only hook. These UI/coder files were not edited by the artist.

The prepared asset's preview is `C:/Users/irarm/Documents/Corvasse-review/ravel-saw-item-2026-11-10/ravel-saw-item-view.png`; it shows the real viewer with the standalone asset supplied directly, not a falsely claimed wired inventory view.

**Wired (from Claude, 11 November):** Ravel's `CrewData` entry has `"item_looks": {&"sword": "res://assets/items/crew_weapons/saw_0.scn"}`. `ItemData.crew_look(entry, crew)` reads it; `ItemModel.build`, `ItemView.new`/`show_item` and `ItemView.icon` take an optional `crew` and use the look with white tint and zero rotation, and the icon cache keys it apart only when a look applies. The stores screen's worn tiles pass their crew member. Pack, pickup, sale and fence previews pass no crew, so they keep the sword. `items_test` checks it. The stores screen still shows only Brenner, so the saw won't appear on screen until that screen can show other crew (a UI change, mockup first). Another crew look is one more `item_looks` line.
