extends RefCounted
## Hand-built sections for Nell's memory of the postern (scripts/flashback/postern.gd). Same
## 8 x 8 tile format as scripts/raid/section_templates.gd.
## - seawall: the inside of the sea wall, its north row solid. x is the postern, a small arched
##   door the flashback script sets in the wall; the Varn scouts come in beside it (s).
## - quay: the empty quay below the wall, where Nell starts (x), among the night's crates.

const TEMPLATES := {
	&"seawall": {"floor": "dungeon/floor_tile_large_rocks", "rows": [
		"########",
		".s.x..s.",
		"..b...c.",
		"........",
		".c....f.",
		"...r....",
		".b......",
		"........"]},
	&"quay": {"floor": "town/planks", "rows": [
		"........",
		"..c...b.",
		"........",
		"b..f....",
		"........",
		"...x..k.",
		"........",
		"bb...w.b"]},
}
