extends RefCounted
## Hand-built sections for "Thursday", the breakout from the customs house. Same 8 x 8 tile
## format as scripts/raid/section_templates.gd; x marks the cell bed, the case file and the
## gate out.

const TEMPLATES := {
	&"cell": {"floor": "dungeon/floor_tile_large", "rows": [
		"###..###",
		"###..###",
		"###..###",
		"##....##",
		"##.x..##",
		"##..f.##",
		"########",
		"########"]},
	&"guardroom": {"floor": "dungeon/floor_tile_large", "rows": [
		"##....##",
		"#..t...#",
		"#......#",
		"#..s...#",
		"#......#",
		"#.....f#",
		"#.b..c.#",
		"##....##"]},
	&"archive": {"floor": "dungeon/floor_wood_large", "rows": [
		"pp....pp",
		"........",
		".t.s..t.",
		"........",
		"...x....",
		".t....t.",
		"p..f...p",
		"pp....pp"]},
	&"yard": {"floor": "town/road", "rows": [
		"b......b",
		"..s..s..",
		"........",
		"...h....",
		"........",
		"..f..s..",
		"........",
		"b......b"]},
	&"gate": {"floor": "town/road", "rows": [
		"########",
		"###..###",
		"##....##",
		"##.x..##",
		"##....##",
		"##f...##",
		"##....##",
		"##....##"]},
}
