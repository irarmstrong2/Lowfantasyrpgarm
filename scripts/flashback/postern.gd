extends Node3D
## The postern: Nell's memory of the Night of the Gate, as she tells it. The sea wall's little
## door after curfew, the bar already off, Varn scouts slipping in; she deals with them from
## the dark and goes through to find Tam's boat. Same telling as the keep stair (keep_stair.gd):
## the memory look, her narration, the closing card ("That's how she tells it."). Falling
## tells the wave again; Esc offers "Leave the memory".
## With `honest` (scenes/flashback/postern_honest.tscn) it's the postern as it was, in the cold
## look: she lifts the bar herself for the go-between's promise, the scouts she let in turn on
## her, the blows land as hard as they did, and she ends on the quay waiting for a boat.
## That telling is "postern_honest" in StoryData.FLASHBACKS.

@export var honest := false
var id := &"postern"
const TEMPLATES := preload("res://scripts/flashback/postern_templates.gd")
const OVERLAY := preload("res://scripts/flashback/memory_overlay.gd")
const CARD := "res://scripts/ui/memory_card.gd"
const HUB := "res://scenes/old_baths.tscn"
const ENEMIES := {
	&"footman": "res://scenes/enemies/footman.tscn",
	&"crossbowman": "res://scenes/enemies/crossbowman.tscn",
}
const N := Vector2i(0, -1)
const S := Vector2i(0, 1)
## In the telling, nobody lays a hand on her for long.
const TELLING := 0.65
const BREATHER := 30.0
const WAVES := [
	{"enemies": [&"footman", &"footman"],
		"start": "Somebody had lifted the bar already. Two Varn came through it, quiet as cats.",
		"clear": "They never saw me. Nobody ever does."},
	{"enemies": [&"footman", &"crossbowman", &"footman"],
		"start": "More behind them. Scouts, feeling their way along the wall with crossbows.",
		"clear": "That was all of them. That I saw."},
]
const HONEST_WAVES := [
	{"enemies": [&"footman", &"footman"],
		"start": "They came through one at a time, quiet. The last one looked at me and drew.",
		"clear": "Tam was the price, the man had said. Nobody was ever going to pay it."},
	{"enemies": [&"footman", &"crossbowman", &"footman"],
		"start": "Then the rest, with crossbows. They'd been told about me too.",
		"clear": "I could have shouted for the watch. I didn't. I went down to wait for the boat."},
]

var sections: Array = []
var nav_ready := false
var wave := 0
var is_memory := true
var ending := false
var door: Node3D
## The honest telling's postern bar: she lifts it herself.
var bar: Node3D
var overlay: Node

var _alive := 0
var _closing := false

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	get_tree().paused = false
	if honest:
		id = &"postern_honest"
	var cells := [
		{"pos": Vector2i(0, -1), "kind": "combat", "template": &"seawall", "links": [S], "enemies": []},
		{"pos": Vector2i(0, 0), "kind": "start", "template": &"quay", "links": [N], "enemies": []},
	]
	for cell: Dictionary in cells:
		var links: Array[Vector2i] = []
		links.assign(cell.links)
		cell.links = links
	var built := RaidGenerator.build({"seed": 5, "district": &"", "cells": cells}, self, TEMPLATES.TEMPLATES)
	sections = built.sections
	_build_postern()

	region.bake_finished.connect(func() -> void: nav_ready = true)
	region.bake_navigation_mesh(true)
	hud.reload_on_death = false
	hud.context = "memory"
	player.set_crew("nell")
	if Campaign.crew.has("nell"):
		player.apply_loadout(Campaign.crew_bonus("nell"))
	if not honest:
		player.damage_taken_mult *= TELLING
	player.died.connect(_on_died)
	wave = int(Campaign.flags.get("flashback_wave", 0))
	player.global_position = built.start
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()

	Music.play(&"officer")
	Music.ambience([&"wind", &"harbour"])
	overlay = OVERLAY.new()
	add_child(overlay)
	var data: Dictionary = StoryData.FLASHBACKS[id]
	overlay.open(data.title, data.telling, data.get("look", "warm"))
	if honest:
		overlay.set_tracker("Lift the bar", "Tam walks free at dawn")
	else:
		overlay.set_tracker("Get to the postern", "Tam's boat is past the sea wall")
	var marker: CanvasLayer = load("res://scripts/ui/exit_marker.gd").new()
	marker.goal = func() -> Array:
		if bar.visible:
			return [bar, "The postern bar"]
		return [door, "The quay" if honest else "The postern"] if door.visible else []
	add_child(marker)
	var tips: CanvasLayer = load("res://scripts/ui/tip_card.gd").new()
	tips.at = Vector2(515, 140)
	add_child(tips)
	_opening.call_deferred()


## The little arched door in the sea wall, a cold light through it, and the way through (hidden
## until the scouts are dealt with).
func _build_postern() -> void:
	var at: Vector3 = sections[0].special_spot
	var kit := RaidKit.new()
	var geometry := Node3D.new()
	geometry.name = "Postern"
	add_child(geometry)
	kit.add("dungeon/wall_arched", Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -1.4)))
	kit.finish(geometry)
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 0.75, 0.85)
	light.light_energy = 1.2
	light.omni_range = 6.0
	light.position = at + Vector3(0, 2.2, -0.6)
	add_child(light)
	door = Node3D.new()
	door.set_script(load("res://scripts/one_shot_interactable.gd"))
	door.prompt = "Go down to the quay" if honest else "Slip through the postern"
	door.position = at
	door.visible = false
	add_child(door)
	door.used.connect(func(_node: Node3D) -> void: _end())
	bar = Node3D.new()
	bar.set_script(load("res://scripts/one_shot_interactable.gd"))
	bar.prompt = "Lift the bar"
	bar.position = at
	bar.visible = false
	add_child(bar)
	bar.used.connect(func(_node: Node3D) -> void: _lift())


# --- The telling ----------------------------------------------------------------------

func _opening() -> void:
	Story.show_tip(&"memory")
	if honest and not Campaign.flags.has("flashback_bar"):
		await overlay.say("The Night of the Gate, as it was. A man in a Varn coat found me on the docks a week before.")
		await overlay.say("Lift the postern bar at midnight, he said, and Tam walks off a Varn ship at dawn.")
		bar.visible = true
		return
	if honest:
		await get_tree().create_timer(1.0, false).timeout
	elif wave == 0:
		await overlay.say("The Night of the Gate. Tam's boat was moored past the sea wall, and after curfew the postern's the only way out.")
		await overlay.say("Nowhere near the sea wall. Well. Near it.", 2.4)
	else:
		await get_tree().create_timer(1.0, false).timeout
	while not nav_ready:
		await get_tree().process_frame
	_start_wave(wave)


## The honest telling: she lifts the bar, and the ones she let in come for her.
func _lift() -> void:
	bar.visible = false
	Campaign.flags["flashback_bar"] = true
	await overlay.say("I lifted it myself. Nobody had to make me.", 2.6)
	while not nav_ready:
		await get_tree().process_frame
	_start_wave(0)


func _waves() -> Array:
	return HONEST_WAVES if honest else WAVES


func _start_wave(index: int) -> void:
	wave = index
	Campaign.flags["flashback_wave"] = index
	var count := "wave %d of %d" % [index + 1, _waves().size()]
	if honest:
		overlay.set_tracker("The ones you let in", "They were told about you", count)
	else:
		overlay.set_tracker("Deal with the scouts", "Strike from behind", count)
	var points: Array[Vector3] = sections[0].spawns
	var ids: Array = _waves()[index].enemies
	for i in ids.size():
		var enemy: EnemyBase = load(ENEMIES[ids[i]]).instantiate()
		enemy.respawn_time = 0.0
		$Enemies.add_child(enemy)
		enemy.global_position = points[i % points.size()] + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
		enemy.reset_physics_interpolation()
		enemy.defeated.connect(_on_enemy_defeated)
		_alive += 1
	await overlay.say(_waves()[index].start)


func _on_enemy_defeated(_enemy: EnemyBase) -> void:
	_alive -= 1
	if _alive <= 0 and not ending:
		_on_wave_cleared()


func _on_wave_cleared() -> void:
	if not player.is_alive():
		return
	player.heal(BREATHER)
	await overlay.say(_waves()[wave].clear)
	if not player.is_alive():
		return
	if wave + 1 < _waves().size():
		_start_wave(wave + 1)
		return
	ending = true
	door.visible = true
	if honest:
		overlay.set_tracker("Wait for Tam's boat", "Dawn")
		await overlay.say("Behind me the scouts were opening the Harbour Gate. I watched the water.")
		return
	overlay.set_tracker("Slip through the postern", "Tam's boat is on the other side")
	await overlay.say("All I wanted was the boat. All I ever wanted was the boat.")


func _end() -> void:
	if _closing or not is_inside_tree():
		return
	_closing = true
	player.damage_taken_mult = 0.0
	overlay.hide_text()
	hud.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	var still: Texture2D = null
	if DisplayServer.get_name() != "headless":
		var image := get_viewport().get_texture().get_image()
		if image:
			still = ImageTexture.create_from_image(image)
	await overlay.fade_out(1.6)
	Campaign.flags.erase("flashback_wave")
	Campaign.flags.erase("flashback_bar")
	var result := Campaign.finish_flashback(id)
	var card: UiScreen = load(CARD).new()
	add_child(card)
	card.open(id, result, still)


func _on_died() -> void:
	(hud.get_node("DeathText") as Label).set_deferred("visible", false)
	await overlay.say("No. It went like that. Again." if honest else "No. That's not how it went.", 2.0)
	Campaign.flags["flashback_wave"] = wave
	get_tree().reload_current_scene()


## From the pause screen: "Leave the memory". Back to the Old Baths; nothing gained or lost.
func abandon(go_to_hub := true) -> void:
	Campaign.flags.erase("flashback_wave")
	Campaign.flags.erase("flashback_bar")
	if go_to_hub:
		get_tree().change_scene_to_file(HUB)
