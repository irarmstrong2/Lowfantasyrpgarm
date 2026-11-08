extends RefCounted
## Hand-built sections for the keep stair as it was (scripts/flashback/keep_stair_honest.gd), a
## square of four: the stair hall, the gallery east of it, the treasury south of the gallery, and
## the side passage that leads from the treasury back into the stair hall. Same 8 x 8 tile format
## as scripts/raid/section_templates.gd. Letters the generator doesn't know are left to the
## flashback script: "g" a strongbox, "a" where Pim Arlan stands, "e" the cellar grate out.
## - foot: the hall at the foot of the keep stair, as in Brenner's own telling (rows 0-1 are the
##   dais and the stair, which the script adds and fences off). x is where Brenner starts.
## - gallery: the long gallery to the treasury, pillared, the way out of it a narrow run south.
## - treasury: the vault. The Varn scouts come in at the gallery door (s); three strongboxes.
## - passage: the side passage, an elbow from the treasury's west door to the stair hall.
## Tall blocks (#) only on the far sides of a room: the camera looks from the south-east, and
## tall ones on the near side would hide Brenner. The near sides get half blocks (h).

const TEMPLATES := {
	&"foot": {"floor": "dungeon/floor_tile_large", "rows": [
		"..####..",
		"e.......",
		"p..a...p",
		"..fx.f..",
		"........",
		"........",
		"p......p",
		"........"]},
	&"gallery": {"floor": "dungeon/floor_tile_large", "rows": [
		"########",
		"########",
		"p..p..p.",
		"........",
		"..f.....",
		"hhh..hhh",
		"hhh..hhh",
		"hhh..hhh"]},
	&"treasury": {"floor": "dungeon/floor_tile_large", "rows": [
		"###.s###",
		"#..ss..#",
		"#g....g.",
		"...t....",
		"...t....",
		"#.......",
		"#..g..f.",
		"........"]},
	&"passage": {"floor": "dungeon/floor_tile_large", "rows": [
		"###..hhh",
		"###..hhh",
		"###..hhh",
		"###.....",
		"###.....",
		"hhhhhhhh",
		"hhhhhhhh",
		"hhhhhhhh"]},
}
