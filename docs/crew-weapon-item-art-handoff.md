# Alternate weapon item previews

The four approved in-hand weapon lines now have standalone item scenes exported from their actual equipped meshes. No new design or rig change is involved. `tools/export_crew_weapon_items.gd` reproduces them from the player scene; it strips only the hand placement and combat flash overlay. Cargo hooks display as a pair; the sword-cane includes its sheath.

Claude owns the active item-data edits. Please replace each line's current `model` with a four-element `models` array:

| Item id | Paths for tiers 0–3 |
|---|---|
| `axe` | `res://assets/items/crew_weapons/axe_0.scn` through `axe_3.scn` |
| `hooks` | `res://assets/items/crew_weapons/hooks_0.scn` through `hooks_3.scn` |
| `maul` | `res://assets/items/crew_weapons/maul_0.scn` through `maul_3.scn` |
| `cane` | `res://assets/items/crew_weapons/cane_0.scn` through `cane_3.scn` |

Set `tint: Color.WHITE` for these entries: their materials already carry the approved tier darkening, so `ItemModel` must not apply its generic tint again. No `model_rot` override is needed. The existing `ItemData.model_path` and `ItemModel.build` support these scenes and tier arrays; no new gameplay branch is needed.

Until these metadata replacements are made, the inventory and pickup toast continue to use their old placeholders. In-hand weapons already work correctly. Review renders: `C:/Users/irarm/Documents/Corvasse-review/weapon-items-2026-11-10`.
