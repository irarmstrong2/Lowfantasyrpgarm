extends SceneTree
## Compare every template against the original placement algorithm, including lamp draws.
const DECOR := preload("res://scripts/raid/raid_decor.gd")
const EXCLUSIONS := {
	&"lindenhall_garden": ["dungeon/floor_dirt_small_weeds"],
	&"lindenhall_summerhouse": ["dungeon/floor_dirt_small_weeds"],
	&"lowtown_alley": ["dungeon/floor_dirt_small_weeds"],
	&"shambles_yard": ["dungeon/floor_dirt_small_weeds"],
	&"chapel_lane": ["dungeon/floor_dirt_small_weeds"],
	&"goldsmiths_row": ["dungeon/sword_shield_broken"],
	&"bourse_floor": ["dungeon/sword_shield_broken", "dungeon/candle_melted"],
	&"treasury_vault": ["dungeon/sword_shield_broken", "dungeon/candle_melted"],
	&"keep_hall": ["dungeon/sword_shield_broken"],
}
class Recorder extends RaidKit:
	var placed: Array = []
	func add(piece: String, where: Transform3D) -> void:
		placed.append([piece, where])

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://clutter_test_%d.json" % Time.get_ticks_usec()
	var removed := {}
	var checked := 0
	for template_id in SectionTemplates.TEMPLATES:
		var template: Dictionary = SectionTemplates.TEMPLATES[template_id]
		for seed_value in range(20):
			var cell := {"pos": Vector2i(1, -2), "template": template_id, "links": [Vector2i(0,-1), Vector2i(-1,0)]}
			var old_section := Node3D.new()
			var new_section := Node3D.new()
			var old := Recorder.new()
			var updated := Recorder.new()
			_legacy(cell, template, old_section, old, seed_value)
			DECOR.cell(cell, template, new_section, updated, seed_value)
			var expected: Array = []
			for entry in old.placed:
				var at: Vector3 = entry[1].origin - old_section.position
				var row := floori((at.z + 12.0) / 3.0)
				var col := floori((at.x + 12.0) / 3.0)
				var clear_trade: bool = template_id in [&"shambles_yard", &"slaughter_hall", &"shambles_killfloor", &"tannery_yard", &"tanners_drying"] and row >= 2 and row <= 5 and col >= 2 and col <= 5
				if entry[0] == "dungeon/rubble_half" or entry[0] in EXCLUSIONS.get(template_id, []) or clear_trade:
					var key := "%s:%s" % [template_id, entry[0]]
					removed[key] = removed.get(key, 0) + 1
				else:
					expected.append(entry)
			assert(updated.placed == expected, "Unexpected placement or RNG shift in %s seed %s" % [template_id, seed_value])
			assert(old_section.get_child_count() == new_section.get_child_count(), "Lamp lights shifted")
			for i in old_section.get_child_count():
				assert(old_section.get_child(i).transform == new_section.get_child(i).transform, "Lamp transform shifted")
			old_section.free()
			new_section.free()
			checked += 1
	for template_id in [&"goldsmiths_row", &"bourse_floor", &"treasury_vault", &"keep_hall"]:
		assert(removed.get("%s:dungeon/sword_shield_broken" % template_id, 0) > 0)
	for template_id in [&"bourse_floor", &"treasury_vault"]:
		assert(removed.get("%s:dungeon/candle_melted" % template_id, 0) > 0)
	for template_id in [&"lindenhall_garden", &"lindenhall_summerhouse", &"lowtown_alley", &"shambles_yard", &"chapel_lane"]:
		assert(removed.get("%s:dungeon/floor_dirt_small_weeds" % template_id, 0) > 0)
	print("CLUTTER TEST PASSED: ", checked, " template/seed cases; only requested objects removed; all other transforms and lamp placements unchanged: ", removed)
	quit()

## The pre-change cell loop, kept as a reference, including calls for every selected item.
func _legacy(cell: Dictionary, template: Dictionary, section: Node3D, kit: RaidKit, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, cell.pos, "decor"])
	var floor: String = template.floor
	var top: float = DECOR._top_of(floor)
	var items: Array = DECOR.CLUTTER[DECOR._floor_kind(floor)]
	for row in 8:
		var line: String = template.rows[row]
		for col in 8:
			if line[col] != "." or rng.randf() > DECOR.CLUTTER_CHANCE: continue
			var local := Vector3(-12.0 + 3.0 * (col + 0.5), 0, -12.0 + 3.0 * (row + 0.5))
			_legacy_clutter(kit, items[rng.randi() % items.size()], section.position + local, top, rng)
	if floor.begins_with("town/"):
		DECOR._lamps(cell, section, kit, rng)

func _legacy_clutter(kit: RaidKit, item: Array, tile_center: Vector3, top: float, rng: RandomNumberGenerator) -> void:
	var scale := Basis.from_scale(item[1])
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var at := tile_center + Vector3(rng.randf_range(-0.9, 0.9), top + item[3], rng.randf_range(-0.9, 0.9))
	match item[2]:
		"tile":
			var quarter := Vector3(0.75 if rng.randf() < 0.5 else -0.75, top + 0.012, 0.75 if rng.randf() < 0.5 else -0.75)
			kit.add(item[0], Transform3D(Basis(Vector3.UP, rng.randi_range(0, 3) * PI * 0.5), tile_center + quarter))
		"flat": kit.add(item[0], Transform3D(turn * Basis(Vector3.RIGHT, PI * 0.5) * scale, at))
		_: kit.add(item[0], Transform3D(turn * scale, at))
