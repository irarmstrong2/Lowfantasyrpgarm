extends SceneTree
## Sweeping selected trade-room centres must not shift edge debris or passage lamps.
const DECOR := preload("res://scripts/raid/raid_decor.gd")
const ROOMS := {
	&"weavers_steps": &"dye_works", &"candle_lane": &"candle_works",
	&"goldsmiths_walk": &"goldsmiths_row", &"bourse": &"bourse_floor",
	&"lindenhall": &"lindenhall_summerhouse", &"outer_ward": &"barracks",
	&"treasury": &"treasury_vault",
}
class Probe extends Node3D:
	var district: StringName
class Recorder extends RaidKit:
	var placed: Array = []
	func add(piece: String, where: Transform3D) -> void:
		placed.append([piece, where])

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var checked := 0
	var removed := 0
	for district: StringName in ROOMS:
		var template_id: StringName = ROOMS[district]
		var template: Dictionary = SectionTemplates.TEMPLATES[template_id]
		for seed_value in range(20):
			var cell := {"pos": Vector2i.ZERO, "template": template_id, "links": [Vector2i(0, -1), Vector2i(-1, 0)]}
			var parent := Probe.new()
			parent.district = district
			var actual_section := Node3D.new()
			parent.add_child(actual_section)
			var baseline_section := Node3D.new()
			var baseline := Recorder.new()
			var actual := Recorder.new()
			DECOR.cell(cell, template, baseline_section, baseline, seed_value)
			DECOR.cell(cell, template, actual_section, actual, seed_value)
			var expected: Array = []
			for entry: Array in baseline.placed:
				var at: Vector3 = entry[1].origin
				var row := floori((at.z + 12.0) / 3.0)
				var col := floori((at.x + 12.0) / 3.0)
				if row >= 2 and row <= 5 and col >= 2 and col <= 5:
					removed += 1
				else:
					expected.append(entry)
			if actual.placed != expected or actual_section.get_child_count() != baseline_section.get_child_count():
				printerr("FAIL: edge debris or lamp count changed for ", district, " seed ", seed_value)
				quit(1)
				return
			for i in baseline_section.get_child_count():
				if actual_section.get_child(i).transform != baseline_section.get_child(i).transform:
					printerr("FAIL: passage lamp shifted for ", district, " seed ", seed_value)
					quit(1)
					return
			parent.free()
			baseline_section.free()
			checked += 1
	if removed == 0:
		printerr("FAIL: no central clutter was swept")
		quit(1)
		return
	print("DISTRICT SWEPT CLUTTER PASSED: ", checked, " rooms, ", removed, " central pieces removed; edges and lamps retained")
	quit()
