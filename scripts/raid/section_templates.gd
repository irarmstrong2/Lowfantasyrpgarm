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
##  v  where a rebellion job's things stand (scripts/raid/rebel_job.gd: the gallows, the
##     informer and his sign, the flour stores, the weapon racks)
##  Low Town:
##  T  work table / block     B  low rail (3 m, east-west)   S  shelved wall (3 m, east-west)
##  g  green stall            u  trunk                        X  stacked boxes
##  n  small barrels          j  broken long table            q  vat on a trestle
##  a  carved pillar          e  bench                        H  timber house (3 m)
##  W  loaded cart            Z  stone stairs, rising west (up to a house on that side)
##  The Terraces and the Citadel:
##  A  gold chest (strongbox)  D  long clothed table          E  clothed table
##  F  round fountain (6 m: keep the tiles round it open)     L  tall tree
##  I  stone pillar            N  bed frame                   Q  coin stack
##  i  shop stall              z  trunk                       J  stone balustrade (3 m, east-west)
##  y  chair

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
	# The rebellion's jobs (scripts/raid/rebel_job.gd): their things stand on the 'v' tiles.
	# The gallows: a scaffold across the two 'v' tiles on the north side, benches for the crowd.
	&"gallows": {"floor": "town/road", "rows": [
		"C......C", "..s..s..", "...vv...", "........",
		".e....e.", "........", "..s..sf.", "cc....cc"]},
	# The informer's street: houses to the north, his shop sign by the 'v' tile, stalls.
	&"collaborator": {"floor": "town/road", "rows": [
		"##H..H##", "#..s...#", "...v..s.", "........",
		".i....i.", "........", "..s..sf.", "bb....bb"]},
	# The granary: three flour stores ('v'), crates against the walls.
	&"bread": {"floor": "dungeon/floor_wood_large", "rows": [
		"CC....CC", "..v..v..", ".s....s.", "........",
		"........", "...v..f.", "..s..s..", "C......C"]},
	# The armoury: four weapon racks ('v'), shelved walls in the corners.
	&"armoury": {"floor": "dungeon/floor_tile_large", "rows": [
		"S......S", "..v..v..", ".s....s.", "........",
		"........", ".s....s.", "..v..vf.", "k......k"]},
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
	# --- The Terraces (Goldsmiths' Walk, the Bourse, Lindenhall) ----------------------
	# Shopfronts: houses with their stalls out, strongboxes by the doors.
	&"goldsmiths_row": {"floor": "town/road", "rows": [
		"H#i..i#H",
		"#..s..c#",
		"A.....sA",
		".im..gi.",
		"..b.....",
		"A..f...A",
		"#cs..u.#",
		"H#i..i#H"]},
	# The trading floor: pillars and plain counting tables among the long desks.
	&"bourse_floor": {"floor": "dungeon/floor_wood_large_dark", "rows": [
		"a......a",
		"yDys.yDy",
		".y....y.",
		"..TT.T..",
		"....s...",
		"aT....Ta",
		"f......f",
		"a.y..y.a"]},
	# The summer gardens: a fountain, tall trees, stone rails and benches.
	&"lindenhall_garden": {"floor": "dungeon/floor_dirt_large", "rows": [
		"L.I..I.L",
		"..s..s..",
		".J....J.",
		"...F....",
		".e....e.",
		".J....J.",
		"L...f..L",
		"I.L..L.I"]},
	# --- The Citadel (the Outer Ward, the Treasury, the Keep) ------------------------
	# The wall-walk: crenellated wall either end, barricades and balustrades between.
	&"ward_wallwalk": {"floor": "town/road", "rows": [
		"##h..h##",
		"#s....s#",
		"..J..J..",
		"........",
		".h.C..h.",
		"..J..J..",
		"kbf.s.bk",
		"##h..h##"]},
	# The vaults: shelved walls, gold coffers and counting surfaces.
	&"treasury_vault": {"floor": "dungeon/floor_tile_large", "rows": [
		"SSA..ASS",
		"A..s...A",
		".p.T..p.",
		"........",
		"..A..A..",
		".p..T.p.",
		".zf..s.z",
		"SSA..ASS"]},
	# The great hall: carved pillars, long tables, braziers at the high end.
	&"keep_hall": {"floor": "dungeon/floor_tile_large", "rows": [
		"a.f..f.a",
		"y.s..s.y",
		"aD....Da",
		"...EE...",
		".y....y.",
		"aD....Da",
		"...s....",
		"a.f..f.a"]},
	# A barracks: rows of beds, trunks at their feet.
	&"barracks": {"floor": "dungeon/floor_wood_large", "rows": [
		"N.N..N.N",
		"zsz..zsz",
		"........",
		".N.TT.N.",
		"........",
		"z.f..z.z",
		".s..T...",
		"N.N..N.N"]},
	# --- The officers' arenas (DistrictData "yard"): each district's last fight ------
	# Ferren's weighing yard: salt heaps and scales to hide behind from her crossbow.
	&"saltmarket_weighyard": {"floor": "town/road", "rows": [
		"C......C",
		"..s..s..",
		".X....X.",
		"...O....",
		"........",
		".X.ff.X.",
		"..t..t..",
		"C.x....C"]},
	# Varga's drying yard: hide vats and racks.
	&"tanners_drying": {"floor": "dungeon/floor_dirt_large_rocky", "rows": [
		"q......q",
		"..s..s..",
		"........",
		"...O....",
		"........",
		"..q..q..",
		"..f..f..",
		"q.x..s.q"]},
	# Sorn's killing floor: butchers' blocks and blood barrels.
	&"shambles_killfloor": {"floor": "dungeon/floor_tile_large", "rows": [
		"T......T",
		".s....s.",
		"..T..T..",
		"...O....",
		"........",
		"..T..T..",
		"k.f..f.k",
		"n.x....n"]},
	# Vane's landing at the top of the Steps: timber houses, dye vats, stalls.
	&"weavers_landing": {"floor": "town/road", "rows": [
		"HH....HH",
		"H.s..s.H",
		".q....q.",
		"...O....",
		"........",
		".g....g.",
		"..f..f..",
		"HHx...HH"]},
	# Dask's chapel: pews, carved pillars, wax barrels.
	&"candle_chapel": {"floor": "dungeon/floor_tile_large", "rows": [
		"a......a",
		"..s..s..",
		"..e..e..",
		"...O....",
		"........",
		"..e..e..",
		"..f..f..",
		"a.x....a"]},
	# Halm's assay hall: weighing tables, strongboxes, coin.
	&"goldsmiths_assay": {"floor": "dungeon/floor_wood_large_dark", "rows": [
		"p......p",
		"..s..s..",
		".D....D.",
		"...O....",
		"........",
		".Q.EE.Q.",
		"..f..f..",
		"p.x....p"]},
	# Corbel's strongroom: shelved walls, pay chests, coin.
	&"bourse_strongroom": {"floor": "dungeon/floor_tile_large", "rows": [
		"SS....SS",
		"A.s..s.A",
		"..E..E..",
		"...O....",
		"........",
		"..Q..Q..",
		"A.f..f.A",
		"SSx...SS"]},
	# Aster's summer house: a ring of pillars under the trees.
	&"lindenhall_summerhouse": {"floor": "dungeon/floor_dirt_large", "rows": [
		"L......L",
		"..s..s..",
		"........",
		"...O....",
		"........",
		"..e..e..",
		"..f..f..",
		"L.x....L"]},
	# Kask's gatehouse: a long lane between the gate towers, room for her charge.
	&"outer_gatehouse": {"floor": "town/road", "rows": [
		"##....##",
		"##s..s##",
		"#......#",
		"...O....",
		"........",
		"#.f..f.#",
		"##....##",
		"##x...##"]},
	# Vant's cell block: barred cells, trunks, pillars.
	&"treasury_cells": {"floor": "dungeon/floor_tile_large", "rows": [
		"B......B",
		"..s..s..",
		"..z..z..",
		"...O....",
		"........",
		"..B..B..",
		"p.f..f.p",
		"z.x....z"]},
	# Haldt's throne room: two rows of carved pillars, braziers at both ends.
	&"keep_throne": {"floor": "dungeon/floor_tile_large", "rows": [
		"a......a",
		"..s..s..",
		"........",
		"...O....",
		"..s..s..",
		"........",
		"..f..f..",
		"a.x....a"]},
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
		"#Z...sf#",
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
	# --- The Quays, hand-built (district_maps.gd; docs/mockups/cycle8.html, opened up) -------------
	# "map": openings sit where the place has them, not only on tiles 3 and 4. "open": an outdoor
	# place; two open places meet with no wall or gate (RaidGenerator.build). Extra codes:
	# G guard post, R patrol mark, d door (reinforcements), K crane, Y net rack, U bollard,
	# ~ water, = planks over water, V a boat's mooring (water, for Codex to dress).
	&"quays_rope_walk_n": {"map": true, "open": true, "floor": "town/road", "rows": [
		"HH......", "HH.x....", "HHe.e...", "HH......", "Hd......", "HHe.e...", "HH......", "HH......"]},
	&"quays_rope_walk_s": {"map": true, "open": true, "floor": "town/road", "rows": [
		"HH......", "HHe.e...", "HH......", "HH.G....", "HH......", "HH..c...", "HHH.....", "HHH....."]},
	&"quays_chandlers_lane": {"map": true, "open": true, "floor": "town/road", "rows": [
		"##H##H##", ".m.m.d##", "..x...G#", "....f...", "..c..R..", "..hR..h#", ".......#", ".......#"]},
	&"quays_customs_house": {"map": true, "floor": "dungeon/floor_wood_large", "rows": [
		"########", "#t.t#.t#", "#...#.x#", "..G...G#", "....#..#", "#t.t#d.#", "#d..#..#", "##..####"]},
	&"quays_customs_yard_walled": {"map": true, "floor": "town/road", "rows": [
		"########", "#Cd...C#", "#..O...#", "#.h..h.#", "#......#", "#G.f..G#", "#..x...#", "###..###"]},
	&"quays_net_menders": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", ".Y....Y.", "........", "...e....", "......G.", "HHd..k..", "HH.Y..Y.", "HH......"]},
	&"quays_fish_market_n": {"map": true, "open": true, "floor": "town/road", "rows": [
		"##..####", "#dm..m.#", "..R..R.#", "........", ".m.ff.m.", "..m..m.#", "........", "........"]},
	&"quays_fish_market_s": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", "..t..t..", "..R..R..", "........", "..c..c..", "HHt..t..", "Hd......", "........"]},
	&"quays_checkpoint": {"map": true, "floor": "town/road", "rows": [
		"###..###", "##G..G##", "##h..h##", "......d#", "...hh.##", "##G..f##", "########", "########"]},
	&"quays_warehouse": {"map": true, "floor": "dungeon/floor_wood_large", "rows": [
		"###..###", "#o.C..o#", "#..G...#", "...CC...", "........", "#..G..o#", "#C....d#", "###..###"]},
	# The warehouse after raid 1's fire: gutted, a corner to sit in.
	&"quays_warehouse_burned": {"map": true, "floor": "dungeon/floor_wood_large", "rows": [
		"###..###", "#r.r..r#", "#......#", "...r....", "........", "#..x..r#", "#r.....#", "###..###"]},
	&"quays_burned_ruin": {"map": true, "open": true, "floor": "dungeon/floor_wood_large", "rows": [
		"##r.....", "#r..x...", "#..r....", "#.....r.", "#=......", "~==~r..#", "~~~~~=.#", "~~~~~~~~"]},
	&"quays_harbour_steps": {"map": true, "open": true, "floor": "town/road", "rows": [
		"########", "..c..==~", ".x...=~~", "....==V~", "....=~~~", "...=~~V~", "Hd.=~~~~", "....=~~~"]},
	&"quays_crane_wharf": {"map": true, "open": true, "floor": "town/planks", "rows": [
		"~=....==", "~=K..C.=", "~=.G...=", "~=..w..=", "~=.G..K=", "~=....=~", "~~Hd.=~~", "~~~~~~~~"]},
	&"quays_long_quay_w": {"map": true, "open": true, "floor": "town/road", "rows": [
		"..HH....", "..Hdb.U.", "...G....", "=..c..x.", "..U..U.U", "~~~V~~~~", "~~~~~V~~", "~~~~~~~~"]},
	&"quays_long_quay_e": {"map": true, "open": true, "floor": "town/road", "rows": [
		"....=~~~", "..x=~~V~", ".G..=~~~", "....=~~~", "U.U.=~~~", "~~~~~~~~", "~~~~~V~~", "~~~~~~~~"]},
	# --- Saltmarket, hand-built (district_maps.gd; docs/mockups/cycle10.html) -------------------
	# Codes as the Quays'. Also: X stacked salt sacks, P a cage (the pens), v the gallows' two tiles;
	# the salt beds are ~ (flat brine you can't walk into).
	&"saltmarket_carters_lane": {"map": true, "open": true, "floor": "town/road", "rows": [
		"HH......", "Hd..w...", "HH.x....", "HH....G.", "Hd......", "HH..c...", "HH....W.", "HH......"]},
	&"saltmarket_permit_market_w": {"map": true, "open": true, "floor": "town/road", "rows": [
		"#H##H#H#", "#d.m..i.", "..R.....", ".m..g..m", "........", ".i..R.g.", "........", "...G...."]},
	&"saltmarket_permit_market_e": {"map": true, "open": true, "floor": "town/road", "rows": [
		"H##H##H#", ".m.d.m..", "........", "g..f..C.", "........", ".m.R.m..", "......C.", "C......."]},
	&"saltmarket_ferrens_yard": {"map": true, "floor": "town/road", "rows": [
		"########", "#C.x..C#", "#.X..X.#", "#..O...#", "#d....f#", "#.X..X.#", "#Gt..tG#", "###..###"]},
	&"saltmarket_brine_channels": {"map": true, "open": true, "floor": "town/road", "rows": [
		"H.......", "Hd..b...", "~~==~~==", "......G.", ".k..R...", "~~~==~~.", "......k.", "........"]},
	&"saltmarket_gallows_square": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", ".R....R.", "...vv...", "........", ".e.G..e.", "........", "..e..e.f", "Hd......"]},
	&"saltmarket_weighing_house": {"map": true, "floor": "dungeon/floor_wood_large", "rows": [
		"###..###", "#o.T..o#", "#..G...#", "..X..X.#", "......d#", "#.T..T.#", "#o..G..#", "###..###"]},
	# The Weighing House after raid 1's fire: gutted, a corner to sit in.
	&"saltmarket_weighing_house_burned": {"map": true, "floor": "dungeon/floor_wood_large", "rows": [
		"###..###", "#r..r.r#", "#......#", "...r...#", "....x..#", "#r.....#", "#..r..r#", "###..###"]},
	&"saltmarket_salt_gate": {"map": true, "floor": "town/road", "rows": [
		"###..###", "##G..G##", "#h....h#", "#..BB..#", "#d....f#", "#h....h#", "##G..G##", "###..###"]},
	&"saltmarket_salt_pans_n": {"map": true, "open": true, "floor": "town/road", "rows": [
		"Hd......", "........", ".~~.~~.G", ".~~.~~..", "........", ".~~.~~R.", ".~~.~~..", "....X..."]},
	&"saltmarket_salt_sheds": {"map": true, "floor": "dungeon/floor_wood_large_dark", "rows": [
		"########", "#PPP.XX#", "#......#", "........", "........", "#.G..R.#", "#X.d.CX#", "########"]},
	&"saltmarket_tally_yard": {"map": true, "open": true, "floor": "town/road", "rows": [
		"H.......", "Hd..t...", "....t.c.", "..G.....", "......w.", ".c..R...", "........", "..C....."]},
	&"saltmarket_coopers_lane": {"map": true, "open": true, "floor": "town/road", "rows": [
		"#H....HH", ".x....dH", ".b.n...H", "....G..H", ".n....bH", "...R...H", ".k..n..H", "......HH"]},
	&"saltmarket_salt_pans_s": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", ".~~.~~..", ".~~.~~..", "........", "=..x..c.", "~=......", "~~V==...", "~~~~~~~~"]},
	&"saltmarket_salt_quay_w": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", "..c..b..", ".x...U..", "........", "U..U..U.", "~~~~V~~~", "~V~~~~~~", "~~~~~~~~"]},
	&"saltmarket_salt_quay_e": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", "..Hd..x.", "..HH....", ".G...R..", "U..c..U.", "~~~~~~V~", "~~V~~~~~", "~~~~~~~~"]},
	&"saltmarket_sluice": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", "..k...~~", ".x...=~~", "....==~~", "U..=~~~~", "~~~~~~V~", "~~~~~~~~", "~~~~~~~~"]},

	# --- Tanners' Row, hand-built (district_maps.gd; docs/mockups/cycle11.html) ----------------
	# Codes as the Quays'. Also: Y a hide rack (the net rack), k a vat, q a big vat, v the levy store's
	# pike racks (raid 2), P a cage (the conscripts); the lime pits and the runoff ditch are ~.
	&"tanners_climb": {"map": true, "open": true, "floor": "town/road", "rows": [
		"HH....HH", "Hd...x.H", "HH......", "H...G...", "Hd..w...", "HH......", "H..c..R.", "H.....R."]},
	&"tanners_row_w": {"map": true, "open": true, "floor": "town/road", "rows": [
		"H#H##H#H", ".d.x..d.", "........", ".k.Y..k.", "...G....", "........", ".k..R.k.", "b......."]},
	&"tanners_row_e": {"map": true, "open": true, "floor": "town/road", "rows": [
		"#H##H#H#", "..d...d.", "........", ".Y..k..Y", "....R...", ".k....G.", "........", "b......."]},
	&"tanners_vargas_yard": {"map": true, "floor": "dungeon/floor_dirt_large_rocky", "rows": [
		"########", "#X..x.X#", "#..q...#", "#f..O..#", "#d.....#", "#.q..X.#", "#G....G#", "###..###"]},
	&"tanners_curriers_n": {"map": true, "open": true, "floor": "town/road", "rows": [
		"H.......", "Hd..e...", "HH..T...", "H...G...", "Hd......", "HH.Y..R.", "H.......", "H..e...."]},
	&"tanners_varn_post": {"map": true, "floor": "dungeon/floor_wood_large", "rows": [
		"###..###", "#ST..TS#", "#..G...#", "...T.x.#", "......d#", "#.T..T.#", "#u.G..u#", "###..###"]},
	&"tanners_bark_store": {"map": true, "floor": "dungeon/floor_wood_large_dark", "rows": [
		"###..###", "#Xv..vX#", "#d.....#", "#..G....", "#.X.....", "#....X.#", "#Sv..vS#", "###..###"]},
	&"tanners_drying_yard_n": {"map": true, "open": true, "floor": "dungeon/floor_dirt_large", "rows": [
		"........", ".Y..Y..H", "......dH", "..Y..Y.H", ".G.....H", ".Y..Y...", "....R...", "..R....."]},
	&"tanners_curriers_s": {"map": true, "open": true, "floor": "town/road", "rows": [
		"H.......", "Hd...T..", "HH......", "H.x.G...", "H.......", "Hd.Y..e.", "HH......", "H.....b."]},
	&"tanners_lime_pits": {"map": true, "open": true, "floor": "dungeon/floor_dirt_large", "rows": [
		"........", ".~~..~~.", ".~~..~~.", "...HH...", "..xHd.G.", ".~~..~~.", ".~~.R~~.", "........"]},
	&"tanners_tannery_yard": {"map": true, "open": true, "floor": "dungeon/floor_tile_large", "rows": [
		"k......k", "..q..q..", ".G......", "....R...", "..k..kG.", "..q..q..", "HHd...R.", "HH......"]},
	&"tanners_drying_yard_s": {"map": true, "open": true, "floor": "dungeon/floor_dirt_large", "rows": [
		"Y....YYY", ".....PPP", "..G.....", "........", "...R....", ".Y..Hd..", "....H.R.", "........"]},
	&"tanners_flayed_ox": {"map": true, "floor": "dungeon/floor_wood_large_dark", "rows": [
		"###..###", "#bn..Tq#", "#..y.T.#", "#.T.G...", "#d...x..", "#q.e..b#", "########", "~~~~~~~~"]},
	&"tanners_runoff_ditch": {"map": true, "open": true, "floor": "dungeon/floor_dirt_large", "rows": [
		".....~~.", "..c..~~.", ".....==.", "..x..~~.", ".....~~.", "U....==.", "~~~~~~~~", "~~~V~~~~"]},
	&"tanners_hide_wharf_w": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", ".X...w..", "...x..X.", "........", ".U...U..", "~~~=~~~~", "~V~=~~V~", "~~~~~~~~"]},
	&"tanners_hide_wharf_e": {"map": true, "open": true, "floor": "town/road", "rows": [
		"........", ".HHd..X.", ".HH...x.", "....R...", ".U..c.U.", "~~V~~~~~", "~~~~~V~~", "~~~~~~~~"]},
}
