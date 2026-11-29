extends Node
## Opt-in cinematic treatment, owned by the temporary raid SceneStage.
## install(stage, player, focus, raid_player, district) may be called before or immediately
## after ScenePlayer.play(); it never modifies scene data, raid collision or the live actor.
const PROPS := preload("res://scripts/fx/officer_scene_props.gd")
const SUPPORTED := [&"quays", &"outer_ward"]
var stage: Node3D
var player: Node
var insert: Node3D
var original_marks := {}

static func install(on_stage: Node3D, scene_player: Node, focus: Node3D, raid_player: Node3D, district: StringName) -> Node:
	if not is_instance_valid(on_stage) or not is_instance_valid(scene_player) or not is_instance_valid(focus) or district not in SUPPORTED:
		return null
	var existing := on_stage.get_node_or_null("OfficerSceneArt")
	if existing: return existing
	var helper: Node = load("res://scripts/fx/officer_scene_art.gd").new()
	helper.name = "OfficerSceneArt"
	on_stage.add_child(helper)
	helper._attach(on_stage, scene_player, focus, raid_player, district)
	return helper

func _attach(on_stage: Node3D, scene_player: Node, focus: Node3D, raid_player: Node3D, district: StringName) -> void:
	stage = on_stage
	player = scene_player
	original_marks = stage.marks.duplicate(true)
	var at := focus.global_position
	var front := Vector3.BACK
	if is_instance_valid(raid_player):
		front = raid_player.global_position - at
		front.y = 0
		front = front.normalized() if front.length() > 0.1 else Vector3.BACK
	var side := front.cross(Vector3.UP).normalized()
	var up := Vector3.UP
	# A tighter but still contextual introduction; favor the existing tally / shield.
	stage.marks.over_a = [at + front * 8.0 + side * 1.3 + up * 5.0, at + up * 0.9, 42.0]
	stage.marks.over_b = [at + front * 5.4 + side * 0.8 + up * 3.2, at + up * 1.0, 40.0]
	if district == &"quays":
		var board := focus.find_child("StrandTallyBoard", true, false) as Node3D
		var subject := board.global_position if board else at + up * 0.65
		var board_front := board.global_basis.z.normalized() if board else front
		stage.marks.hands_a = [subject + board_front * 1.8 + up * 0.25, subject, 34.0]
		stage.marks.hands_b = [subject + board_front * 1.6 + up * 0.20, subject, 34.0]
	else:
		stage.marks.close_a = [at + front * 0.7 + side * 3.4 + up * 1.6, at + up * 1.10, 39.0]
		stage.marks.close_b = [at + front * 0.6 + side * 3.0 + up * 1.5, at + up * 1.10, 39.0]
	insert = PROPS.make(&"strand_tally" if district == &"quays" else &"kask_list")
	add_child(insert)
	# Preview height: collision floor and its rendered surface need not coincide.
	insert.global_position = at + front * 0.8 + side * 0.55 + up * 0.22
	insert.rotation.y = atan2(front.x, front.z)
	insert.hide()
	var target := insert.global_position
	stage.marks.insert_a = [target + up * 1.55 + front * 0.35, target, 32.0]
	stage.marks.insert_b = [target + up * 1.3 + front * 0.25, target, 32.0]
	player.shot_started.connect(_shot)
	if player.playing:
		_refresh_current_camera()
		_shot(int(player.index))

func _shot(index: int) -> void:
	if not is_instance_valid(player) or not is_instance_valid(insert): return
	var shot: Dictionary = player.shots()[index]
	insert.visible = String(player.scene.get("id", "")).begins_with("fall_") and shot.get("part", "") == "death" and String(shot.get("camera", {}).get("from", "")) == "insert_a"

func _refresh_current_camera() -> void:
	var shot: Dictionary = player.shots()[player.index]
	if not shot.has("camera"): return
	var spec: Dictionary = shot.camera
	var resolved := []
	for mark in spec.get("path", [spec.get("from"), spec.get("to", spec.get("from"))]):
		resolved.append(player._camera_mark(mark))
	player._cam_marks = resolved
	player.advance(0.0)

func _exit_tree() -> void:
	if is_instance_valid(player) and player.shot_started.is_connected(_shot): player.shot_started.disconnect(_shot)
	if is_instance_valid(stage):
		stage.marks = original_marks
		if is_instance_valid(player) and player.playing: _refresh_current_camera()
