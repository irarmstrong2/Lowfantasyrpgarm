extends RefCounted
## Hand-built sections for the keep stair memory (scripts/flashback/keep_stair.gd). Same 8 x 8
## tile format as scripts/raid/section_templates.gd.
## - foot: the hall at the foot of the keep stair. The stair itself (rows 0-1) is decor that
##   the flashback script adds and fences off; x is where Brenner starts.
## - below: the lower hall the Varn come up through. Its north row and the foot's south row
##   meet at an edge that is solid but for its middle two tiles: where the stair narrows. The
##   flashback script stands carved pillars either side of the opening. (Low walls only: the
##   camera looks from the south, and tall ones would hide Brenner.)

const TEMPLATES := {
	&"foot": {"floor": "dungeon/floor_tile_large", "rows": [
		"..####..",
		"........",
		"p......p",
		"..f..f..",
		"........",
		"...x....",
		"p......p",
		"........"]},
	&"below": {"floor": "dungeon/floor_tile_large_rocks", "rows": [
		"........",
		"........",
		".p....p.",
		"........",
		"f......f",
		"..p..p..",
		"........",
		"s..ss..s"]},
}
