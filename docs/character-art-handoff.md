# Character art handoff

Oddo and Ravel have portrait assets and `CrewData` entries. Two other screens still use
separate portrait mappings: `scripts/ui/raid_briefing.gd` only maps Brenner and Nell,
and their People entries in `scripts/story/story_data.gd` have empty portrait fields.
Please connect those to `oddo` and `ravel` when editing those screens.

Oddo's equipped bill uses the existing two-handed axe hand slot with new visual parts.
The `polearm` inventory item in `scripts/items/item_data.gd` still references a
two-handed sword as its item-view placeholder; replace that when the item art is wired.
