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

Remaining coder context: Ravel's primary saw currently shares the `sword` item id with Brenner. A distinct saw inventory entry needs its own item identity and the matching crew/UI context; globally replacing `sword` with a saw would affect Brenner. Armour item previews still use their existing stock item meshes; the approved worn leather and heavy outfits are complete in play.
