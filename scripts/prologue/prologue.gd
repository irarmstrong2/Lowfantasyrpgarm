extends Node3D
## "Thursday": the playable breakout from the customs house cells. Each room teaches
## something: moving (the cell), striking and reading a blow (the guardroom), locking on and
## the crossbow's line (the archive, where Brenner takes his own case file), a free fight with
## dressings, running and the shield (the yard), then out through the gate to the Old Baths.
## Built from a fixed layout with RaidGenerator. Dying restarts the room you were in.

const TEMPLATES := preload("res://scripts/prologue/prologue_templates.gd")
const DIALOGUE := "res://dialogue/prologue.dialogue"
const WINDOW := "res://scripts/ui/dialogue_window.gd"
const HUB := "res://scenes/old_baths.tscn"
const ONE_SHOT := "res://scripts/one_shot_interactable.gd"
const N := Vector2i(0, -1)
const S := Vector2i(0, 1)
## How much of a blow lands here: the breakout is meant to teach, not to kill.
const GRACE := 0.7

var sections: Array = []
var exit: Node3D
var nav_ready := false
var case_file: Node3D

var _checkpoint := 0
var _start := Vector3.ZERO

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	var cells := [
		{"pos": Vector2i(0, 0), "kind": "start", "template": &"cell", "links": [N], "enemies": []},
		{"pos": Vector2i(0, -1), "kind": "combat", "template": &"guardroom", "links": [S, N], "enemies": [&"footman"]},
		{"pos": Vector2i(0, -2), "kind": "combat", "template": &"archive", "links": [S, N], "enemies": [&"crossbowman"]},
		{"pos": Vector2i(0, -3), "kind": "combat", "template": &"yard", "links": [S, N], "enemies": [&"footman", &"footman", &"gang_tough"]},
		{"pos": Vector2i(0, -4), "kind": "officer", "template": &"gate", "links": [S], "enemies": []},
	]
	for cell: Dictionary in cells:
		var links: Array[Vector2i] = []
		links.assign(cell.links)
		cell.links = links
	var built := RaidGenerator.build({"seed": 1, "district": &"", "cells": cells}, self, TEMPLATES.TEMPLATES)
	sections = built.sections
	exit = built.exit
	_start = built.start
	exit.prompt = "Out into the alleys"
	exit.used.connect(_leave)

	# Godot 4.7 drops a navmesh pushed to a region while the region's async build is still
	# running: the threaded bake can land just after the region's first (empty) build starts, and
	# the map keeps that empty build for good, leaving nothing to walk on. Built in step, the
	# baked mesh always reaches the map.
	NavigationServer3D.region_set_use_async_iterations(region.get_rid(), false)
	region.bake_finished.connect(func() -> void: nav_ready = true)
	region.bake_navigation_mesh(true)
	hud.reload_on_death = false
	hud.context = "prologue"
	Music.play(&"prologue")
	Music.ambience([&"drips"])
	player.died.connect(_on_died)
	player.damage_taken_mult = GRACE
	player.set_dressings(2)

	var watcher := preload("res://scripts/ui/tip_watcher.gd").new()
	watcher.player = player
	add_child(watcher)
	add_child(preload("res://scripts/ui/quest_tracker.gd").new())
	add_child(preload("res://scripts/ui/tip_card.gd").new())

	Story.start_quest(&"thursday")
	for section in sections:
		section.entered.connect(_on_entered)
		section.cleared.connect(_on_cleared)
	# The cell door stays shut until the riot; the archive's far door until the file is taken.
	_gate_between(0, 1).hold("story")
	_gate_between(2, 3).hold("file")

	case_file = load(ONE_SHOT).new()
	case_file.prompt = "Take your case file"
	case_file.position = sections[2].special_spot - sections[2].global_position
	case_file.used.connect(_on_case_file)
	sections[2].add_child(case_file)
	# A small table with the ledger and the duke's ring on it, lit by a candle.
	var table: Node3D = load("res://assets/dungeon/table_small.gltf.glb").instantiate()
	table.scale = Vector3.ONE * RaidKit.DUNGEON_SCALE
	case_file.add_child(table)
	var ledger := ItemModel.build(&"case_file")
	ledger.scale = Vector3.ONE * 0.45
	ledger.rotation = Vector3(-PI / 2, 0.3, 0)
	ledger.position = Vector3(-0.05, 0.86, 0)
	case_file.add_child(ledger)
	var ring := ItemModel.build(&"signet_ring")
	ring.scale = Vector3.ONE * 0.09
	ring.rotation = Vector3(-PI / 2, 0, 0)
	ring.position = Vector3(0.32, 0.79, 0.15)
	case_file.add_child(ring)
	var glint := OmniLight3D.new()
	glint.light_color = Color(1, 0.8, 0.5)
	glint.light_energy = 1.2
	glint.omni_range = 3.0
	glint.position = Vector3(0, 1.4, 0)
	case_file.add_child(glint)
	case_file.visible = false

	_checkpoint = int(Campaign.flags.get("prologue_checkpoint", 0))
	_restore(_checkpoint)
	if _checkpoint == 0:
		_opening.call_deferred()


func _gate_between(a: int, b: int) -> Node3D:
	for gate in sections[a].gates:
		if gate in sections[b].gates:
			return gate
	return null


## Back at a room after dying: earlier rooms are already behind you.
func _restore(index: int) -> void:
	var start := _start
	if index > 0:
		_gate_between(0, 1).release("story")
		for i in index:
			sections[i].enemy_ids.clear()
			sections[i].state = sections[i].State.CLEARED
		start = sections[index].global_position + Vector3(0, 0.1, 9.0)
	if Campaign.flags.has("prologue_case_file"):
		_gate_between(2, 3).release("file")
		case_file.spent = true
	player.global_position = start
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()


func _opening() -> void:
	await get_tree().create_timer(1.0).timeout
	await _talk("cell")
	Sfx.play("door", player.global_position)
	Fx.shake(0.4)
	_gate_between(0, 1).release("story")
	hud.show_message("The door gives. Go.", 3.0)
	Story.show_tip(&"move")


func _talk(cue: String) -> void:
	var window: UiScreen = load(WINDOW).new()
	add_child(window)
	window.start(load(DIALOGUE), cue)
	await window.finished


func _on_entered(section: Node3D) -> void:
	var index := sections.find(section)
	if index > _checkpoint:
		_checkpoint = index
		Campaign.flags["prologue_checkpoint"] = index
	match index:
		1:
			Story.set_flag("prologue_cell")
			Story.show_tip(&"attack")
		2:
			Story.show_tip(&"lock_on")
		3:
			Story.show_tip(&"sprint")
			Story.show_tip(&"block")


func _on_cleared(section: Node3D) -> void:
	match sections.find(section):
		2:
			if not case_file.spent:
				case_file.visible = true
				hud.show_message("Your file is on the table.", 3.0)
		3:
			exit.active = true
			hud.show_message("The yard gate is open. Get out before the riot ends.", 4.0)


func _on_case_file(_node: Node3D) -> void:
	case_file.visible = false
	Items.take_keepsake(&"case_file")
	Items.take_keepsake(&"signet_ring")
	Story.add_evidence(&"keep_stair")
	var view: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
	add_child(view)
	view.open(&"case_file")
	await view.closed
	await _talk("case_file")
	Story.set_flag("prologue_case_file")
	_gate_between(2, 3).release("file")
	hud.show_message("Evidence pinned to the case board.  (J)", 3.5)


func _leave() -> void:
	await _talk("alleys")
	Campaign.flags.erase("prologue_checkpoint")
	Story.set_flag("prologue_done")
	Campaign.save_game()
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.add_child(fade)
	add_child(layer)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 1.2)
	await tween.finished
	get_tree().change_scene_to_file(HUB)


func _on_died() -> void:
	await get_tree().create_timer(2.5).timeout
	Campaign.flags["prologue_checkpoint"] = _checkpoint
	get_tree().reload_current_scene()
