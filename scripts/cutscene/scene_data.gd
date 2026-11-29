class_name SceneData
extends RefCounted
## The story scenes (docs/mockups/cycle14.html): each is a list of shots for ScenePlayer (see the
## shot format there) and the stage it plays on. Marks ("cam_..." for the camera, the rest for
## people and things) are named by the stage, so Codex can move them without touching the shots.
## The other scenes in cycle14's SCENES are added here one at a time, each with its stage.

## The opening: about 80 seconds, the storyboard's twelve shots with its words and timings.
const OPENING := [
	# 1. Black. One bell, far off.
	{"t": 4.0, "black": true, "words": "Corvasse. One year ago.", "sound": "bell",
		"music": &"title", "ambience": [&"wind"], "light": "night", "look": "opening_night"},
	# 2. Wide, slow push: the headland at night from the water.
	{"t": 8.0, "words": "A city that sold everything, and trusted no one.", "fade_in": 2.0,
		"ambience": [&"wind", &"harbour"],
		"camera": {"from": "cam_harbour_a", "to": "cam_harbour_b", "ease": "in_out"}},
	# 3. Low over black water: Varn ships, no lights, sliding toward the harbour.
	{"t": 6.0, "words": "The Varn didn't come to the walls. They came to the water.",
		"camera": {"from": "cam_water_a", "to": "cam_water_b", "ease": "linear"},
		"actors": [
			{"id": "ship_1", "kind": "ship", "at": "ship_1_a", "walk_to": "ship_1_b", "seconds": 6.0},
			{"id": "ship_2", "kind": "ship", "at": "ship_2_a", "walk_to": "ship_2_b", "seconds": 6.0},
			{"id": "ship_3", "kind": "ship", "at": "ship_3_a", "walk_to": "ship_3_b", "seconds": 6.0}]},
	# 4. Close, from inside the wall: a postern swings out; a figure slips away, face never seen.
	{"t": 6.0, "words": "At midnight, a small door in the sea wall stood open.",
		"camera": {"from": "cam_postern_a", "to": "cam_postern_b", "ease": "out"},
		"actors": [
			{"id": "postern", "kind": "postern", "at": "postern_hinge", "yaw": 0.0, "swing": 1.6, "seconds": 2.2},
			{"id": "figure", "kind": "hooded", "shade": 0.8, "at": "postern_in", "walk_to": "postern_away", "time": 1.2, "seconds": 4.8}]},
	# 5. Cut: a brazier flares on a roof above the quays.
	{"t": 5.0, "words": "On a warehouse roof, a fire.",
		"camera": {"from": "cam_roof_a", "to": "cam_roof_b", "ease": "linear"},
		"actors": [{"id": "roof_fire", "kind": "brazier", "at": "roof_fire", "time": 0.6}]},
	# 6. Wide, ground level: the great gate grinds open; Varn soldiers flood the quays.
	{"t": 8.0, "words": "Before dawn, the Harbour Gate opened. Hours early.", "fade_out": 0.6,
		"camera": {"from": "cam_gate_a", "to": "cam_gate_b", "ease": "in_out"},
		"actors": [
			{"id": "gate_n", "kind": "gate_leaf", "at": "gate_hinge_n", "yaw": 0.0, "swing": 1.3, "seconds": 4.0},
			{"id": "gate_s", "kind": "gate_leaf", "at": "gate_hinge_s", "yaw": PI, "swing": -1.3, "seconds": 4.0},
			{"id": "varn_1", "kind": "varn", "shade": 0.8, "torch": true, "at": "varn_1_a", "walk_to": "varn_1_b", "time": 2.6, "speed": 2.6},
			{"id": "varn_2", "kind": "varn", "shade": 0.8, "at": "varn_2_a", "walk_to": "varn_2_b", "time": 2.9, "speed": 2.6},
			{"id": "varn_3", "kind": "varn", "shade": 0.8, "torch": true, "at": "varn_3_a", "walk_to": "varn_3_b", "time": 3.3, "speed": 2.6},
			{"id": "varn_4", "kind": "varn", "shade": 0.8, "at": "varn_4_a", "walk_to": "varn_4_b", "time": 3.8, "speed": 2.6},
			{"id": "varn_5", "kind": "varn", "shade": 0.8, "torch": true, "at": "varn_5_a", "walk_to": "varn_5_b", "time": 4.4, "speed": 2.6},
			{"id": "varn_6", "kind": "varn", "shade": 0.8, "at": "varn_6_a", "walk_to": "varn_6_b", "time": 4.9, "speed": 2.6}]},
	# 7. Up the keep stair, handheld: one young guard alone at the top, shield up. It ends
	# before we see who else was there.
	{"t": 8.0, "words": "On the keep stair, the duke ran. Someone was meant to hold it.", "fade_in": 0.6, "fade_out": 1.2,
		"camera": {"from": "cam_stair_a", "to": "cam_stair_b", "ease": "in_out", "shake": 0.05},
		"actors": [{"id": "stair_guard", "kind": "guard", "shade": 0.85, "idle": "Blocking", "at": "stair_top", "face": "stair_foot"}]},
	# 8. Black. The bell again, then a crowd's murmur.
	{"t": 3.0, "black": true, "words": "One year later.", "sound": "bell", "music": "off",
		"ambience": [&"crowd"], "light": "day", "look": "opening_day"},
	# 9. The square by day, grey: Commissioner Jessen on the customs house steps reads the
	# proclamation. The crowd is silent. A notice goes up on the gibbet behind her.
	{"t": 12.0, "speaker": "Jessen", "fade_in": 0.8,
		"words": "\"Hask Brenner, sergeant of the palace guard, who opened the gate, will hang on Thursday.\"",
		"camera": {"from": "cam_square_a", "to": "cam_square_b", "ease": "in_out"},
		"actors": [
			{"id": "jessen", "kind": "jessen", "at": "jessen", "face": "crowd_middle"},
			{"id": "gibbet_1", "kind": "gibbet", "at": "gibbet_1"},
			{"id": "gibbet_2", "kind": "gibbet", "at": "gibbet_2"},
			{"id": "gibbet_3", "kind": "gibbet", "at": "gibbet_3"},
			{"id": "crowd_1", "kind": "docker", "at": "crowd_1", "face": "jessen"},
			{"id": "crowd_2", "kind": "townsman", "at": "crowd_2", "face": "jessen"},
			{"id": "crowd_3", "kind": "townswoman", "at": "crowd_3", "face": "jessen"},
			{"id": "crowd_4", "kind": "docker", "at": "crowd_4", "face": "jessen"},
			{"id": "crowd_5", "kind": "townswoman", "at": "crowd_5", "face": "jessen"},
			{"id": "crowd_6", "kind": "townsman", "at": "crowd_6", "face": "jessen"},
			{"id": "notice", "kind": "notice", "at": "notice", "time": 8.0}]},
	# 10. Slow pan along the gibbet line: ropes, a board of names, a Varn clerk with a ledger.
	{"t": 5.0, "words": "Nobody has admitted it since. The Commission hangs someone every Thursday, to keep the rest honest.",
		"fade_out": 0.8,
		"camera": {"from": "cam_gibbets_a", "to": "cam_gibbets_b", "ease": "linear"},
		"actors": [{"id": "clerk", "kind": "clerk", "at": "clerk", "face": "clerk_looks"}]},
	# 11. The cell, close: Brenner, back to the wall. Outside, the bread riot rises; the door
	# shudders, then gives.
	{"t": 10.0, "words": "Thursday, then.", "fade_in": 1.0, "light": "night", "look": "opening_night",
		"camera": {"from": "cam_cell_a", "to": "cam_cell_b", "ease": "in_out"},
		"actors": [{"id": "brenner", "kind": "brenner", "idle": "Sit_Floor_Idle", "at": "brenner", "face": "cell_door"}],
		"cues": [{"at": 4.0, "sound": "hit"}, {"at": 5.5, "sound": "wall_slam", "shake": 0.03},
			{"at": 7.4, "sound": "wall_slam", "shake": 0.05}, {"at": 9.0, "sound": "door", "shake": 0.08}]},
	# 12. The word fills the screen; the breakout begins as play.
	{"t": 3.0, "black": true, "big": true, "words": "Thursday"},
]


const SCENES := {
	&"opening": {"id": &"opening", "title": "The Night of the Gate",
		"file": "res://scenes/opening.tscn", "stage": "res://scripts/cutscene/opening_stage.gd",
		"shots": OPENING},
}


## A scene by id: the ones here, or the named enemies' (OfficerScenes, cycle 15), which play in
## the raid's own world.
static func get_scene(id: StringName) -> Dictionary:
	return SCENES.get(id, OfficerScenes.get_scene(id))


## The scenes this campaign has seen, for the journal's Scenes list: [{id, title, file}], and for
## a named enemy's "officer" (his name, to list them under) and "in_world" (no file of its own).
static func replayable() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in ScenePlayer.seen():
		var scene: Dictionary = get_scene(StringName(id))
		if not scene.is_empty():
			var entry := {"id": scene.id, "title": scene.title, "file": scene.get("file", "")}
			if scene.has("officer"):
				entry.officer = scene.officer
				entry.in_world = true
			out.append(entry)
	return out
