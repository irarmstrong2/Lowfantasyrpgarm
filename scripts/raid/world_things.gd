extends RefCounted
## Things in a raid's world, placed after the layout is built and before the navmesh bakes, from
## the raid's seed: a notice board with the district's news (a Varn order, and what somebody
## has chalked under it; in a freed or contested district, the uprising's broadsheet instead), a
## dead courier's satchel with a letter and a few coins, and crates to
## smash for a little coin. They stand on open floor tiles in the fight sections, never by an
## opening or a fountain, and never where they'd shut a gap between props.
## Plain shapes and kit pieces for now; Codex dresses them (brief part 13).

const INTERACTABLE := preload("res://scripts/one_shot_interactable.gd")
const CRATE := "res://assets/dungeon/box_small.gltf.glb"
const SATCHEL := "res://assets/dungeon/trunk_small_A.gltf.glb"
const KIT_SCALE := 0.75
const CRATES := Vector2i(2, 3)
const CRATE_COIN := Vector2i(2, 6)
const SATCHEL_COIN := Vector2i(5, 12)
const WOOD := Color(0.36, 0.24, 0.14)
const PAPER := Color(0.82, 0.76, 0.62)
const BLOOD := Color(0.4, 0.04, 0.03)

## Each district's board: the Varn order, and what's chalked under it (a hint about its officer).
const NOTICES := {
	&"quays": ["BY ORDER OF THE CUSTOMS HOUSE: every boat counted in and counted out. Captain E. Strand.",
		"Chalked under it: \"He counts his men aloud. Make him lose count.\""],
	&"saltmarket": ["Salt is the property of the Varn Crown. Thieves will be weighed and found wanting.",
		"Scratched under it: \"Ferren shoots anyone who stands off. Get in close.\""],
	&"tanners_row": ["LEVY: all men fifteen to fifty to present at the tannery yard.",
		"Scrawled under it: \"Varga goes wild when he's cut. Wild and wide open.\""],
	&"shambles": ["Meat ration halved. Complaints to Captain Sorn.",
		"Chalked under it: \"Sorn chops after every sweep. Wait for the second blow.\""],
	&"weavers_steps": ["Every weaver to register her loom with Major Vane.",
		"Pinned under it: \"Vane fights to a count. Two cuts, then the lunge.\""],
	&"candle_lane": ["Tallow tithe due Thursday. Corporal Bollen will collect.",
		"Chalked under it: \"Dask throws her pots at anyone standing back. Stay close.\""],
	&"goldsmiths_walk": ["All gold to be assayed at the Walk gate. Unassayed gold is Varn gold.",
		"Scratched under it: \"Halm shouts for men when he bleeds. Kill him fast.\""],
	&"bourse": ["Garrison pay in scrip only. Scrip is accepted at all Varn stores.",
		"Chalked under it: \"Corbel pays for help when she's hurt. Finish it.\""],
	&"lindenhall": ["The gardens are closed to the public by order of Colonel Aster.",
		"Pencilled under it: \"Aster turns savage when he's hurt. Don't let it drag on.\""],
	&"outer_ward": ["The wall is held. The wall will be held. Maj. E. Kask.",
		"Scratched under it: \"Kask charges from a long way off. Don't stand in her line.\""],
	&"treasury": ["Visiting the cells is forbidden. Warden P. Vant.",
		"Chalked under it: \"Vant calls the guard when he's cut. Be quick about it.\""],
	&"keep": ["The Marshal's peace is kept with steel. M. Haldt.",
		"Scratched under it: \"His guard strike on his word. Break his word.\""],
}
## In a freed or contested district the uprising's broadsheet covers the Varn order, by tier:
## "printed" while the printer (Weavers' Steps) is working, else the people's own words.
const BROADSHEETS := {
	1: {"printed": ["THE FREE QUAYS. No tithe on the catch, no count at the gate, no Varn on the water.",
			"TO THE GARRISON: your captain is dead and your ships are late. Go home while the sea will have you.",
			"BREAD AT THREE PENNIES, NOT FOUR. Anyone asking Varn prices answers to the street."],
		"written": ["\"They hanged Dun Marrow here. We took him down ourselves and buried him proper.\"",
			"\"Boats out at dawn. Every boat. Nobody counts them.\"",
			"\"If the Varn come back, ring the harbour bell and bring a gaff.\""]},
	2: {"printed": ["THE LEVY IS ENDED. No man of Low Town goes to the tannery yard except for wages.",
			"WEAVERS, TANNERS, CHANDLERS: your looms and vats are your own. Register nothing.",
			"A NAME FOR EVERY ONE THEY HANGED. Bring them to the Steps and the press will set them."],
		"written": ["\"My boy came home from the levy yard. God keep whoever did it.\"",
			"\"Shop open. Credit for anyone the Varn robbed, which is everyone.\"",
			"\"Informers: we know your doors.\""]},
	3: {"printed": ["THE WALK IS OPEN. Gold weighed on honest scales again, and Varn scrip is good for kindling.",
			"TO THE SERVANTS OF THE TERRACES: your masters fled. Their larders didn't.",
			"THE COMMISSION'S LISTS ARE BURNED. Whatever you were down as, you aren't now."],
		"written": ["\"Twelve years in service. Last night I slept in the master's bed. It's too soft.\"",
			"\"The gardens are open. Bring the children, and a spade for the Colonel's roses.\"",
			"\"Not everyone up here wanted you. We did.\""]},
	4: {"printed": ["THE CELLS ARE EMPTY. Families of the taken, come to the gate: the press has the lists.",
			"THE MARSHAL'S PEACE IS OVER. Ours is quieter, and nobody hangs for it.",
			"WHAT THE VARN BUILT WITH OUR TITHES, WE KEEP."],
		"written": ["\"Eight months in the dark. Somebody tell my wife on Candle Lane I'm coming.\"",
			"\"Forty-one dead in the lower cells. We wrote down every name we could read.\"",
			"\"The wall is held. The wall will be held. By us.\""]},
}
## A dead courier's letter (one, from the raid's seed).
const LETTERS := [
	"\"Mother, the bread is grey and the people look at us like we're the weather. I'll be home by the thaw.\"",
	"\"To the quartermaster: forty men, thirty pairs of boots. Advise.\"",
	"\"Brother, they say the city is quiet. It isn't quiet. It's waiting.\"",
	"\"Orders: the patrol at the third bell is doubled. Burn this.\"",
	"\"My love, I've a ring for you off a dead woman's hand. Don't ask.\"",
	"\"Sergeant, the sergeant before you didn't come back from the cellars. Don't go down there alone.\"",
]


## Places them under `raid` (its sections and layout) and returns
## {"board": node, "satchel": node, "crates": [nodes], "notice": text, "letter": text}.
static func place(raid: Node3D, layout: Dictionary, sections: Array, templates: Dictionary, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "world things"])
	var spots: Array = []  # [section, local position]
	for i in layout.cells.size():
		var cell: Dictionary = layout.cells[i]
		if cell.kind != "combat":
			continue
		for local: Vector3 in open_spots(templates[cell.template]):
			spots.append([sections[i], local])
	var out := {"board": null, "satchel": null, "crates": [], "notice": "", "letter": ""}
	if spots.is_empty():
		return out
	_shuffle(spots, rng)
	var lines: Array = NOTICES.get(layout.district, NOTICES[&"quays"])
	out.notice = "%s  %s" % [lines[0], lines[1]]
	var campaign := _campaign()
	if campaign.is_contested(layout.district) or (campaign.hold.has(layout.district) and campaign.is_free(layout.district)):
		out.notice = broadsheet(layout.district, seed)
	out.letter = LETTERS[rng.randi_range(0, LETTERS.size() - 1)]
	var used := {}
	out.board = _board(_take(spots, used))
	if not spots.is_empty():
		out.satchel = _satchel(_take(spots, used))
	for c in rng.randi_range(CRATES.x, CRATES.y):
		if spots.is_empty():
			break
		out.crates.append(_crate(_take(spots, used)))
	return out


## The uprising's broadsheet on a freed or contested district's board: the printer's line while
## that service is working, else what the people have written up themselves.
static func broadsheet(district: StringName, seed: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "broadsheet"])
	var tier := clampi(int(DistrictData.get_district(district).get("tier", 1)), 1, 4)
	var campaign := _campaign()
	var printed: bool = campaign.has_service(&"printer")
	var pool: Array = BROADSHEETS[tier]["printed" if printed else "written"]
	var line: String = pool[rng.randi_range(0, pool.size() - 1)]
	var over := "The Varn order is pasted over with the uprising's broadsheet, still wet from the Steps: " if printed \
		else "The Varn order is scratched out. Under it, in a dozen hands: "
	if campaign.is_contested(district):
		over = "The Varn have torn the broadsheet half down. What's left: " if printed \
			else "The Varn have scraped at it, but the words are still there: "
	return over + line


## The Campaign autoload, looked up at run time: other scripts preload this one (fx, tests)
## before autoload names exist, so it can't name Campaign directly.
static func _campaign() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Campaign")


## Floor tiles where a thing can stand: open ('.'), with all four neighbours open too (so it
## never closes a gap), off the edge openings, and clear of fountains.
static func open_spots(template: Dictionary) -> Array:
	var rows: Array = template.rows
	var out := []
	for y in range(1, 7):
		for x in range(1, 7):
			if rows[y][x] != ".":
				continue
			var clear := true
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				var c: String = rows[y + d.y][x + d.x]
				if c == "F" or (abs(d.x) + abs(d.y) == 1 and not c in [".", "s", "r"]):
					clear = false
			# Not in the middle of the openings' lanes (tiles 3 and 4 next to an edge).
			if (x in [3, 4] and y in [1, 6]) or (y in [3, 4] and x in [1, 6]):
				clear = false
			if clear:
				out.append(Vector3(-12.0 + 3.0 * (x + 0.5), 0.0, -12.0 + 3.0 * (y + 0.5)))
	return out


## The next spot in a section that hasn't had a thing yet (one per section where it can).
static func _take(spots: Array, used: Dictionary) -> Array:
	for i in spots.size():
		if not used.has(spots[i][0]):
			used[spots[i][0]] = true
			return spots.pop_at(i)
	return spots.pop_back()


static func _thing(spot: Array, prompt: String, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_script(INTERACTABLE)
	body.prompt = prompt
	body.add_to_group("nav_source")
	body.position = spot[1]
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	body.add_child(shape)
	(spot[0] as Node3D).add_child(body)
	return body


static func _board(spot: Array) -> StaticBody3D:
	var body := _thing(spot, "Read the notice board", Vector3(1.6, 2.0, 0.3))
	for side in [-0.7, 0.7]:
		_mesh(body, Vector3(0.12, 2.0, 0.12), Vector3(side, 1.0, 0), WOOD)
	_mesh(body, Vector3(1.6, 0.9, 0.08), Vector3(0, 1.45, 0), WOOD.darkened(0.2))
	for i in 3:
		_mesh(body, Vector3(0.36, 0.46, 0.02), Vector3(-0.48 + 0.48 * i, 1.45 + 0.06 * (i % 2), 0.05), PAPER.darkened(0.12 * i))
	return body


static func _satchel(spot: Array) -> StaticBody3D:
	var body := _thing(spot, "Search the dead courier's satchel", Vector3(0.9, 0.5, 0.7))
	var stain := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.9
	disc.bottom_radius = 0.9
	disc.height = 0.01
	disc.material = _material(BLOOD)
	stain.mesh = disc
	# Above the floor tiles' tops (the kit's thickest is under 0.12).
	stain.position = Vector3(0.3, 0.12, 0.2)
	body.add_child(stain)
	var bag: Node3D = load(SATCHEL).instantiate()
	bag.scale = Vector3.ONE * KIT_SCALE * 1.4
	bag.rotation.y = 0.6
	body.add_child(bag)
	return body


static func _crate(spot: Array) -> StaticBody3D:
	var body := _thing(spot, "Smash the crate", Vector3(0.9, 0.9, 0.9))
	var crate: Node3D = load(CRATE).instantiate()
	crate.name = "Crate"
	crate.scale = Vector3.ONE * KIT_SCALE
	body.add_child(crate)
	return body


static func _mesh(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = _material(color)
	mesh.mesh = box
	mesh.position = at
	parent.add_child(mesh)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = items[i]
		items[i] = items[j]
		items[j] = swap
