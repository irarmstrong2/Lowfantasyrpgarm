extends RefCounted
## Decor laid over a raid as RaidGenerator builds it (_build_cell and _build_edge): torches on the
## tall walls, street lamps beside the town's passages, and clutter on the open floor (loose stones,
## bottles, cracked and weedy tiles, dropped arms). It draws its own random numbers, seeded from the
## layout, so a seed's map stays the same. Nothing here collides or changes the navmesh: clutter is
## small enough to walk over, and lamps stand inside the edges' colliders.

const FIRE := preload("res://scripts/fx/fire_fx.gd")
const FLICKER := preload("res://scripts/fx/flicker_light.gd")
const TRADE_FIRE_ART := preload("res://scripts/fx/trade_fire_art.gd")
const CELL := 24.0
const TILE := 3.0
const TILES := 8
const NORTH := Vector2i(0, -1)
const WEST := Vector2i(-1, 0)

## Chance that an open floor tile gets a piece of clutter.
const CLUTTER_CHANCE := 0.32
## The kit's lantern is a 4.7 m post at town scale; this brings it to about 3.3 m.
const LAMP_SCALE := 0.7
## What lies about on each kind of floor: [piece, scale, how it lies, lift]. "flat" is laid on its
## side; "tile" is a 1.5 m floor tile over a quarter of the 3 m one (dirt only: the kit's small
## stone tiles have their own borders, which show as squares on the big hex tiles and the setts).
const CLUTTER := {
	"street": [
		["dungeon/rubble_half", Vector3(0.24, 0.12, 0.24), "", 0.0],
		["town/rock-small", Vector3.ONE * 0.14, "", 0.0],
		["dungeon/bottle_A_brown", Vector3.ONE * 0.4, "flat", 0.06],
		["dungeon/bottle_B_green", Vector3.ONE * 0.4, "", 0.0],
		["dungeon/sword_shield_broken", Vector3.ONE * 0.6, "flat", 0.12]],
	"boards": [
		["dungeon/bottle_A_brown", Vector3.ONE * 0.4, "flat", 0.06],
		["dungeon/bottle_C_green", Vector3.ONE * 0.4, "", 0.0],
		["dungeon/candle_melted", Vector3.ONE * 0.5, "", 0.0],
		["dungeon/rubble_half", Vector3(0.2, 0.1, 0.2), "", 0.0],
		["dungeon/sword_shield_broken", Vector3.ONE * 0.6, "flat", 0.12]],
	"tiles": [
		["dungeon/rubble_half", Vector3(0.24, 0.12, 0.24), "", 0.0],
		["dungeon/bottle_A_labeled_brown", Vector3.ONE * 0.4, "flat", 0.06],
		["dungeon/candle_melted", Vector3.ONE * 0.5, "", 0.0],
		["dungeon/sword_shield_broken", Vector3.ONE * 0.6, "flat", 0.12]],
	"dirt": [
		["dungeon/floor_dirt_small_weeds", Vector3.ONE, "tile", 0.0],
		["dungeon/floor_dirt_small_weeds", Vector3.ONE, "tile", 0.0],
		["dungeon/rubble_half", Vector3(0.24, 0.12, 0.24), "", 0.0],
		["dungeon/bottle_B_brown", Vector3.ONE * 0.4, "flat", 0.06]],
}

static var _tops := {}  # floor piece -> height of its top surface
static var _halo: StandardMaterial3D


## Clutter over a cell's open floor; in the town, a street lamp beside its far passages.
static func cell(cell: Dictionary, template: Dictionary, section: Node3D, kit: RaidKit, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, cell.pos, "decor"])
	var floor: String = template.floor
	var top := _top_of(floor)
	var items: Array = CLUTTER[_floor_kind(floor)]
	var parent := section.get_parent()
	var keep_room: bool = parent != null and parent.get("district") == &"keep" and cell.template in [&"keep_hall", &"keep_throne", &"barracks", &"ward_wallwalk"]
	# In the other established workrooms, leave the walk-through centre swept and
	# retain the same seeded loose debris beside the walls and fixtures.
	var district: StringName = StringName(parent.get("district")) if parent != null and parent.get("district") != null else &""
	var trade_rooms := {
		&"weavers_steps": [&"dye_works", &"weavers_landing", &"weavers_stairs"],
		&"candle_lane": [&"candle_works", &"chapel_lane", &"candle_chapel"],
		&"goldsmiths_walk": [&"goldsmiths_row", &"goldsmiths_assay"],
		&"bourse": [&"bourse_floor", &"bourse_strongroom"],
		&"lindenhall": [&"lindenhall_garden", &"lindenhall_summerhouse"],
		&"outer_ward": [&"barracks", &"ward_wallwalk"],
		&"treasury": [&"treasury_vault", &"treasury_cells"],
	}
	var swept_room: bool = cell.template in trade_rooms.get(district, [])
	for row in TILES:
		var line: String = template.rows[row]
		for col in TILES:
			if line[col] != "." or rng.randf() > CLUTTER_CHANCE:
				continue
			var local := Vector3(-CELL * 0.5 + TILE * (col + 0.5), 0.0, -CELL * 0.5 + TILE * (row + 0.5))
			var item: Array = items[rng.randi() % items.size()]
			var keep := not _suppressed(cell.template, item[0])
			# Trade workrooms keep their clear central paths; debris remains near the edges.
			if cell.template in [&"shambles_yard", &"slaughter_hall", &"shambles_killfloor", &"tannery_yard", &"tanners_drying"] and row >= 2 and row <= 5 and col >= 2 and col <= 5:
				keep = false
			if (keep_room or swept_room) and row >= 2 and row <= 5 and col >= 2 and col <= 5:
				keep = false
			_clutter(kit, item, section.position + local, top, rng, keep)
	if floor.begins_with("town/"):
		_lamps(cell, section, kit, rng)
	TRADE_FIRE_ART.dress(section, district, cell)


## Torches along a tall wall's inner face (the outer north and west walls), each with a flame and a
## small shadowless light.
static func edge(pos: Vector2i, dir: Vector2i, tall: bool, kit: RaidKit, raid: Node3D) -> void:
	if not tall:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([pos, dir, "torches"])
	var outward := Vector3(dir.x, 0, dir.y)
	var along := Vector3(1, 0, 0) if dir.y != 0 else Vector3(0, 0, 1)
	var edge_center := Vector3(pos.x * CELL, 0.0, pos.y * CELL) + outward * CELL * 0.5
	var yaw := atan2(-outward.x, -outward.z)
	var spots: Array = [1, 6] if rng.randf() < 0.5 else [2, 5]
	for i: int in spots:
		if rng.randf() < 0.3:
			continue
		var mount := edge_center + along * (-CELL * 0.5 + TILE * (i + 0.5)) - outward * 0.375 + Vector3.UP * 1.8
		kit.add("dungeon/torch_mounted", Transform3D(Basis(Vector3.UP, yaw), mount))
		_flame(raid, mount - outward * 0.33 + Vector3.UP * 0.42, 0.3, 1.2, 6.5, 0.3)


## A lamp post on the edge line beside each far passage (north, west) of a town cell, inside the
## edge's collider, on the far side of the opening, so a post never stands between the camera and
## someone walking through.
static func _lamps(cell: Dictionary, section: Node3D, kit: RaidKit, rng: RandomNumberGenerator) -> void:
	for dir: Vector2i in [NORTH, WEST]:
		if not dir in cell.links or rng.randf() > 0.7:
			continue
		var side := Vector3(dir.x, 0, dir.y)
		var along := Vector3(1, 0, 0) if dir.y != 0 else Vector3(0, 0, 1)
		var local := side * CELL * 0.5 + along * (-CELL * 0.5 + TILE * 2.5)
		kit.add("town/lantern", Transform3D(Basis.from_scale(Vector3.ONE * LAMP_SCALE), section.position + local))
		# The kit's lantern is plain grey iron: the glow under its cap is what makes it a lit lamp.
		var under_cap := local + Vector3.UP * 3.62 * LAMP_SCALE
		section.add_child(_glow(under_cap, 0.6))
		var light: OmniLight3D = FLICKER.new()
		light.light_color = Color(1.0, 0.76, 0.46)
		light.light_energy = 2.0
		light.omni_range = 10.0
		light.flicker_strength = 0.08
		light.position = under_cap - Vector3.UP * 0.1
		section.add_child(light)


## A soft warm halo that always faces the camera.
static func _glow(at: Vector3, size: float) -> MeshInstance3D:
	if _halo == null:
		var dot := GradientTexture2D.new()
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(1.0, 0.5)
		dot.gradient = Gradient.new()
		dot.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		dot.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_halo = StandardMaterial3D.new()
		_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_halo.albedo_texture = dot
		_halo.albedo_color = Color(1.3, 0.9, 0.5)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var glow := MeshInstance3D.new()
	glow.mesh = quad
	glow.material_override = _halo
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position = at
	return glow


static func _suppressed(template: StringName, piece: String) -> bool:
	# Keep the selection and random draws, but do not scatter the boulder as floor debris.
	if piece == "dungeon/rubble_half":
		return true
	# These raised square dirt meshes read as loose slabs on the surrounding dirt floors.
	if template in [&"lindenhall_garden", &"lindenhall_summerhouse", &"lowtown_alley", &"shambles_yard", &"chapel_lane"] and piece == "dungeon/floor_dirt_small_weeds":
		return true
	if template in [&"goldsmiths_row", &"bourse_floor", &"treasury_vault", &"keep_hall"] and piece == "dungeon/sword_shield_broken":
		return true
	return template in [&"bourse_floor", &"treasury_vault"] and piece == "dungeon/candle_melted"


static func _clutter(kit: RaidKit, item: Array, tile_center: Vector3, top: float, rng: RandomNumberGenerator, visible := true) -> void:
	var scale := Basis.from_scale(item[1])
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var at := tile_center + Vector3(rng.randf_range(-0.9, 0.9), top + item[3], rng.randf_range(-0.9, 0.9))
	match item[2]:
		"tile":
			# Over one quarter of the big tile, a hair above it so the two don't flicker.
			var quarter := Vector3(0.75 if rng.randf() < 0.5 else -0.75, top + 0.012, 0.75 if rng.randf() < 0.5 else -0.75)
			var yaw := rng.randi_range(0, 3) * PI * 0.5
			if visible: kit.add(item[0], Transform3D(Basis(Vector3.UP, yaw), tile_center + quarter))
		"flat":
			if visible: kit.add(item[0], Transform3D(turn * Basis(Vector3.RIGHT, PI * 0.5) * scale, at))
		_:
			if visible: kit.add(item[0], Transform3D(turn * scale, at))


## A flame with its own light, under `parent` at `at` (parent-local).
static func _flame(parent: Node3D, at: Vector3, size: float, energy: float, reach: float, flicker: float,
		colour := Color(1.0, 0.62, 0.32)) -> void:
	var fire: Node3D = FIRE.new()
	fire.size = size
	fire.area = Vector3(0.03, 0.01, 0.03)
	fire.smoke = false
	fire.position = at
	parent.add_child(fire)
	var light: OmniLight3D = FLICKER.new()
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	light.flicker_strength = flicker
	light.position = at + Vector3.UP * 0.2
	parent.add_child(light)


static func _floor_kind(floor: String) -> String:
	if floor.begins_with("town/road"):
		return "street"
	if floor.begins_with("town/planks") or floor.contains("wood"):
		return "boards"
	if floor.contains("dirt"):
		return "dirt"
	return "tiles"


## How high a floor piece's top surface sits, so clutter rests on it rather than in it.
static func _top_of(piece: String) -> float:
	if _tops.has(piece):
		return _tops[piece]
	var path := "res://assets/%s.gltf.glb" % piece
	if not ResourceLoader.exists(path):
		path = "res://assets/%s.glb" % piece
	var top := 0.0
	if ResourceLoader.exists(path):
		var root: Node3D = load(path).instantiate()
		for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (part.transform * part.mesh.get_aabb()).end.y)
		root.free()
	_tops[piece] = top * (0.75 if piece.begins_with("dungeon/") else 3.0)
	return _tops[piece]
