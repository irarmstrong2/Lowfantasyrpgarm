extends Node3D
## The sea wall: Oddo's memory of the Night of the Gate, told as it was once Nell's postern has
## come out. He stood the wall-walk with a pike; scouts came along it from the postern; then a
## fire on a warehouse roof, Council colours on the gable, and the Harbour Gate opening. He put
## down his pike and ran. Same shape as the postern (postern.gd), on its sea wall
## (postern_templates.gd): the cold look, his narration, two waves, then the way off the wall and
## the closing card. Falling tells the wave again; Esc offers "Leave the memory".

const ID := &"signal_fire"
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
const BREATHER := 30.0
const WAVES := [
	{"enemies": [&"footman", &"footman"],
		"start": "They came along the wall-walk from the postern, quiet. I had a pike and nobody to tell.",
		"clear": "Then I looked over the harbour. There was a fire on a warehouse roof. Council colours on the gable."},
	{"enemies": [&"footman", &"crossbowman", &"footman"],
		"start": "More of them, and the Harbour Gate groaning open behind me. The fire was a signal. Somebody lit it.",
		"clear": "I put down my pike. I'm not proud. I'm alive."},
]

var sections: Array = []
var nav_ready := false
var wave := 0
var is_memory := true
var ending := false
var door: Node3D
var fire: OmniLight3D
var overlay: Node

var _alive := 0
var _closing := false

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	get_tree().paused = false
	var cells := [
		{"pos": Vector2i(0, -1), "kind": "combat", "template": &"seawall", "links": [S], "enemies": []},
		{"pos": Vector2i(0, 0), "kind": "start", "template": &"quay", "links": [N], "enemies": []},
	]
	for cell: Dictionary in cells:
		var links: Array[Vector2i] = []
		links.assign(cell.links)
		cell.links = links
	var built := RaidGenerator.build({"seed": 7, "district": &"", "cells": cells}, self, TEMPLATES.TEMPLATES)
	sections = built.sections
	_build_wall()

	region.bake_finished.connect(func() -> void: nav_ready = true)
	region.bake_navigation_mesh(true)
	hud.reload_on_death = false
	hud.context = "memory"
	player.set_crew("oddo")
	if Campaign.crew.has("oddo"):
		player.apply_loadout(Campaign.crew_bonus("oddo"))
	player.died.connect(_on_died)
	wave = int(Campaign.flags.get("flashback_wave", 0))
	# He tells it from the wall-walk, by the postern.
	player.global_position = sections[0].global_position + Vector3(0, 0.1, 6.0)
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()

	Music.play(&"officer")
	Music.ambience([&"wind", &"harbour"])
	overlay = OVERLAY.new()
	add_child(overlay)
	var data: Dictionary = StoryData.FLASHBACKS[ID]
	overlay.open(data.title, data.telling, data.get("look", "warm"))
	overlay.set_tracker("Stand the wall", "Third company, sea wall")
	var marker: CanvasLayer = load("res://scripts/ui/exit_marker.gd").new()
	marker.goal = func() -> Array: return [door, "Off the wall"] if door.visible else []
	add_child(marker)
	_opening.call_deferred()


## The way off the wall (down to the quay, hidden until the end) and the signal fire across the
## harbour, dark until he sees it.
func _build_wall() -> void:
	door = Node3D.new()
	door.set_script(load("res://scripts/one_shot_interactable.gd"))
	door.prompt = "Put down the pike and run"
	add_child(door)
	door.global_position = sections[1].special_spot
	door.visible = false
	door.used.connect(func(_node: Node3D) -> void: _end())
	fire = OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.2)
	fire.light_energy = 0.0
	fire.omni_range = 14.0
	add_child(fire)
	fire.global_position = sections[0].global_position + Vector3(9.0, 7.0, -16.0)


func _opening() -> void:
	if wave == 0:
		await overlay.say("The Night of the Gate, as it was. I stood the sea wall for third company. Nobody else did by midnight.")
		await overlay.say("I told the Varn I fought on it till it fell. I'll tell you the rest.", 2.6)
	else:
		_light_fire()
		await get_tree().create_timer(1.0, false).timeout
	while not nav_ready:
		await get_tree().process_frame
	_start_wave(wave)


func _start_wave(index: int) -> void:
	wave = index
	Campaign.flags["flashback_wave"] = index
	overlay.set_tracker("The wall-walk", "Hold, or don't", "wave %d of %d" % [index + 1, WAVES.size()])
	var points: Array[Vector3] = sections[0].spawns
	var ids: Array = WAVES[index].enemies
	for i in ids.size():
		var enemy: EnemyBase = load(ENEMIES[ids[i]]).instantiate()
		enemy.respawn_time = 0.0
		$Enemies.add_child(enemy)
		enemy.global_position = points[i % points.size()] + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
		enemy.reset_physics_interpolation()
		enemy.defeated.connect(_on_enemy_defeated)
		_alive += 1
	await overlay.say(WAVES[index].start)


func _on_enemy_defeated(_enemy: EnemyBase) -> void:
	_alive -= 1
	if _alive <= 0 and not ending:
		_on_wave_cleared()


func _on_wave_cleared() -> void:
	if not player.is_alive():
		return
	player.heal(BREATHER)
	if wave == 0:
		_light_fire()
	await overlay.say(WAVES[wave].clear)
	if not player.is_alive():
		return
	if wave + 1 < WAVES.size():
		_start_wave(wave + 1)
		return
	ending = true
	door.visible = true
	overlay.set_tracker("Off the wall", "Down to the quay")


## The signal fire across the harbour, lit and flickering.
func _light_fire() -> void:
	if fire.light_energy > 0.0:
		return
	var tween := create_tween().set_loops()
	tween.tween_property(fire, "light_energy", 3.2, 0.35)
	tween.tween_property(fire, "light_energy", 2.2, 0.45)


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
	var result := Campaign.finish_flashback(ID)
	var card: UiScreen = load(CARD).new()
	add_child(card)
	card.open(ID, result, still)


func _on_died() -> void:
	(hud.get_node("DeathText") as Label).set_deferred("visible", false)
	await overlay.say("No. It went like that. Again.", 2.0)
	Campaign.flags["flashback_wave"] = wave
	get_tree().reload_current_scene()


## From the pause screen: "Leave the memory". Back to the Old Baths; nothing gained or lost.
func abandon(go_to_hub := true) -> void:
	Campaign.flags.erase("flashback_wave")
	if go_to_hub:
		get_tree().change_scene_to_file(HUB)
