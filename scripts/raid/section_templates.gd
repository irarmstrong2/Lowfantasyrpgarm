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
##  Low Town:
##  T  work table / block     B  low rail (3 m, east-west)   S  shelved wall (3 m, east-west)
##  g  green stall            u  trunk                        X  stacked boxes
##  n  small barrels          j  broken long table            q  vat on a trestle
##  a  carved pillar          e  bench                        H  timber house (3 m)
##  W  loaded cart            Z  stone stairs, rising west (up to a house on that side)

const TEMPLATES := {
	&"quays_burned_store": {"floor": "dungeon/floor_wood_large", "rows": [
		"rC....rr", "..s..s..", ".r....r.", "........",
		"........", ".r....r.", "..s..sf.", "rr....Cr"]},
	&"quays_customs_yard": {"floor": "town/road", "rows": [
		"CC....CC", "..s..s..", ".h.O..h.", "........",
		"........", ".hs..sh.", "..f..x..", "cc....cc"]},
	&"dispatches": {"floor": "dungeon/floor_wood_large", "rows": [
		"CC....CC", "..s..s..", ".t....t.", "...x....",
		"........", ".c....c.", "..s..sf.", "CC....CC"]},
	&"checkpoint": {"floor": "town/road", "rows": [
		"CC....CC", "..s..s..", ".B....B.", "........",
		"........", ".B....B.", "..s..sf.", "cc....cc"]},
	# A target job (DistrictOperation): the lieutenant and his men in an open guard yard.
	&"target": {"floor": "town/road", "rows": [
		"cc....bb", "..s..s..", ".h....h.", "...s....",
		"........", ".h....h.", "..s..sf.", "CC....CC"]},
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
	# --- Low Town (the Shambles, Weavers' Steps, Candle Lane) ---------------------------
	# The camera looks from the south-east, so the tall pieces (houses, shelved walls, stalls)
	# stand on the north and west sides and the rows nearest the camera stay low.
	# A slaughter-yard: the butchers' houses, two pens of rails, a carcass cart, blocks.
	&"shambles_yard": {"floor": "dungeon/floor_dirt_large_rocky", "rows": [
		"##H..H##",
		"#..s.fT#",
		".BB..BB.",
		".s......",
		"........",
		".BB..BB.",
		".Wf..s.n",
		"kb.....b"]},
	# The killing floor: shelved walls, butchers' blocks between the roof pillars, blood barrels.
	&"slaughter_hall": {"floor": "dungeon/floor_tile_large", "rows": [
		"SS....SS",
		"kfs..s.k",
		".Tp..pT.",
		"........",
		"...s....",
		".Tp..pT.",
		".....f..",
		"bn....nb"]},
	# The Steps: a narrow climb between lodging houses, stone stairs up to their doors, a rail
	# at each landing, a cloth stall.
	&"weavers_stairs": {"floor": "dungeon/floor_tile_large_rocks", "rows": [
		"##H..H##",
		"#Z..s.f#",
		"#BB..BB#",
		".s......",
		"......g.",
		"#BB..BB#",
		"#Zf..s.#",
		"hh....hh"]},
	# A dye works: shelves of dyes, cloth drying under the awnings, rows of vats.
	&"dye_works": {"floor": "dungeon/floor_wood_large", "rows": [
		"S.g..m.S",
		"..f.....",
		".kk..kk.",
		"..s.....",
		".....s..",
		".kk..kk.",
		"s...f...",
		"u.T..T.n"]},
	# The Tallow Men's chandlery: racks of candles, fat rendering over the fires, tables, tubs.
	&"candle_works": {"floor": "dungeon/floor_wood_large_dark", "rows": [
		"SSS..SSS",
		"..s...T.",
		".qf..fq.",
		"........",
		"...s....",
		".n....n.",
		".T..s.f.",
		"bb....bb"]},
	# A lane past a cheap chapel: its columned front, benches for the queue, a candle stall.
	&"chapel_lane": {"floor": "dungeon/floor_dirt_large", "rows": [
		"#a#..#a#",
		"..e..e..",
		".....sf.",
		".s....g.",
		"........",
		".jf.....",
		"s.....b.",
		"hh....hh"]},
	# The Shambles' cold cellar (The Lad on the Stair): one cell on the north wall among the
	# stores. As in the pens, the prisoner walks out through the middle, so rows 3-4 and
	# columns 3-4 stay clear.
	# Tanners' Row's conscript pens (The Conscripts): three cages under the drying racks. As in
	# the pens, the prisoners walk out through the middle, so rows 3-4 and columns 3-4 stay clear.
	&"conscripts": {"floor": "dungeon/floor_dirt_large", "rows": [
		"PPP..kbb",
		"........",
		"..s...s.",
		"........",
		"........",
		".k...s.b",
		"b...f..k",
		"bb....bb"]},
	&"cold_cellar": {"floor": "dungeon/floor_tile_large_rocks", "rows": [
		"#S...PS#",
		"b......b",
		"..p..s..",
		".s......",
		"........",
		"..p..p..",
		"C.f..s.C",
		"CC....bb"]},
}
