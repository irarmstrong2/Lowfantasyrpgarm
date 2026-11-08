class_name SectionTemplates
extends RefCounted
## Raid section layouts: 8x8 tiles of 3 m (a 24 m cell). Row 0 is the north edge (-z).
## Tiles 3 and 4 on every edge must stay walkable: they are the openings to neighbours.
##
##  .  floor            #  building block (3 m)   h  half block (cover)   c  crate
##  C  stacked crates   b  barrel                 k  keg / vat            p  pillar
##  t  long table       m  market stall           w  cart                 f  brazier (fire)
##  r  rubble (decor)   s  enemy spawn            O  officer spawn        o  supply depot
##  x  the section's special spot: player start, raid exit, quiet-room altar or cache chest
##  P  a prisoner's cage (the pens job): walls on three sides and a barred gate facing south

const TEMPLATES := {
	# --- Harbour (the Quays, Saltmarket) -----------------------------------------
	&"harbour_street": {"floor": "town/road", "rows": [
		"cc.....b",
		"c..s....",
		"........",
		"...m..s.",
		"..f.....",
		"........",
		"b.s....C",
		"bb.....C"]},
	&"harbour_quay": {"floor": "town/planks", "rows": [
		"bb...w.k",
		"........",
		".s...s..",
		"..C.....",
		".....C..",
		"..s...f.",
		"........",
		"k....r.b"]},
	&"harbour_warehouse": {"floor": "dungeon/floor_wood_large", "rows": [
		"C......C",
		"..p..p..",
		".s....s.",
		"..c..c..",
		"..c..c..",
		".s.f..s.",
		"..p..p..",
		"C......C"]},
	&"market_square": {"floor": "town/road", "rows": [
		"m......m",
		"..s..s..",
		".m....m.",
		"........",
		"...f....",
		".m....m.",
		"..s..s..",
		"m......m"]},
	# --- Low Town (Tanners' Row) ------------------------------------------------
	&"lowtown_alley": {"floor": "dungeon/floor_dirt_large", "rows": [
		"##..s.##",
		"#......#",
		"...h....",
		"..s..s..",
		"........",
		"#..f...#",
		"#.s....#",
		"##.....#"]},
	&"tannery_yard": {"floor": "dungeon/floor_tile_large", "rows": [
		"bb...b.b",
		"b.s.....",
		"..k..k..",
		"...s....",
		"........",
		"..k..k..",
		".s..f.s.",
		"b......b"]},
	# --- Special sections --------------------------------------------------------
	&"start": {"floor": "town/road", "rows": [
		"........",
		"..f.....",
		"........",
		"........",
		"........",
		".....c..",
		"..x...b.",
		"..r....."]},
	&"depot": {"floor": "dungeon/floor_wood_large", "rows": [
		"C......C",
		"..o..o..",
		".s....s.",
		"........",
		"........",
		"...o..f.",
		"..s..s..",
		"C......C"]},
	# The salt sheds' pens (A Name in the Pens): three cages along the north wall. The prisoners
	# walk out through the middle of the section, so rows 3-4 and columns 3-4 stay clear.
	&"pens": {"floor": "dungeon/floor_wood_large_dark", "rows": [
		"PPP...bb",
		"........",
		"..s...s.",
		"........",
		"........",
		".f...s.C",
		"b......C",
		"bb....CC"]},
	&"yard": {"floor": "dungeon/floor_tile_large", "rows": [
		"p......p",
		"..s..s..",
		"........",
		"...O....",
		"........",
		"..f..f..",
		"........",
		"p..x...p"]},
	&"quiet": {"floor": "dungeon/floor_wood_large", "rows": [
		"##....##",
		"#..t...#",
		"........",
		"...x....",
		"........",
		"#..f...#",
		"#......#",
		"##....##"]},
	&"cache": {"floor": "dungeon/floor_dirt_large", "rows": [
		"CC....bb",
		"C......b",
		"........",
		"...x....",
		"........",
		"c......c",
		"cc.f..bc",
		"C......C"]},
}
