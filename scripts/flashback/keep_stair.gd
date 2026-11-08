extends Node3D
## The keep stair (frame 10): Brenner's memory of the Night of the Gate, as he tells it. The hall
## at the foot of the keep stair, where the duke's party climbs while Varn scouts come up from
## the lower hall in three waves, then more than any man could hold. The memory look, his
## narration, and a closing card: "That's how he tells it." See StoryData.FLASHBACKS.
## If Brenner falls before the end he tells it again from the wave he fell in. Esc offers
## "Leave the memory" (abandon), back to the Old Baths with nothing lost.

const ID := &"keep_stair"
const TEMPLATES := preload("res://scripts/flashback/keep_stair_templates.gd")
const OVERLAY := preload("res://scripts/flashback/memory_overlay.gd")
const CARD := "res://scripts/ui/memory_card.gd"
const HUB := "res://scenes/old_baths.tscn"
const MODEL := preload("res://scripts/character_model.gd")
const ENEMIES := {
	&"footman": "res://scenes/enemies/footman.tscn",
	&"crossbowman": "res://scenes/enemies/crossbowman.tscn",
	&"shock_trooper": "res://scenes/enemies/shock_trooper.tscn",
}
const N := Vector2i(0, -1)
const S := Vector2i(0, 1)
## In the telling, the blows land softer than they did.
const TELLING := 0.65
## Health back between waves: he always had his second wind, to hear him tell it.
const BREATHER := 35.0
## Seconds the last wave pours in before the memory fades.
const LAST_STAND := 6.0
const WAVES := [
	{"enemies": [&"footman", &"footman", &"footman"],
		"start": "They came up four abreast. I met them where the stair narrows, and not one of them got past me.",
		"clear": "Not one."},
	{"enemies": [&"footman", &"crossbowman", &"footman"],
		"start": "Then crossbows. A coward's weapon. I kept the pillars between us.",
		"clear": "The duke looked back from the top of the stair. I'll not forget that look."},
	{"enemies": [&"footman", &"shock_trooper", &"footman"],
		"start": "Then they brought up a big one, built like a door.",
		"clear": "By then I'd lost count of them. I hadn't lost the stair."},
]
const LAST_WAVE: Array[StringName] = [&"footman", &"footman", &"footman", &"crossbowman", &"footman", &"shock_trooper"]

var sections: Array = []
var nav_ready := false
var wave := 0
var is_memory := true
var ending := false

var _alive := 0
var _closing := false
var _party: Array[Node3D] = []
var overlay: Node

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	get_tree().paused = false
	var cells := [
		{"pos": Vector2i(0, -1), "kind": "start", "template": &"foot", "links": [S], "enemies": []},
		{"pos": Vector2i(0, 0), "kind": "combat", "template": &"below", "links": [N], "enemies": []},
	]
	for cell: Dictionary in cells:
		var links: Array[Vector2i] = []
		links.assign(cell.links)
		cell.links = links
	var built := RaidGenerator.build({"seed": 3, "district": &"", "cells": cells}, self, TEMPLATES.TEMPLATES)
	sections = built.sections
	_build_stair()
	_build_party()

	# Godot 4.7 drops a navmesh pushed to a region while the region's async build is still
	# running: the threaded bake can land just after the region's first (empty) build starts, and
	# the map keeps that empty build for good, leaving nothing to walk on. Built in step, the
	# baked mesh always reaches the map.
	NavigationServer3D.region_set_use_async_iterations(region.get_rid(), false)
	region.bake_finished.connect(func() -> void: nav_ready = true)
	region.bake_navigation_mesh(true)
	hud.reload_on_death = false
	hud.context = "memory"
	if Campaign.crew.has("brenner"):
		player.apply_loadout(Campaign.crew_bonus("brenner"))
	player.damage_taken_mult *= TELLING
	player.set_dressings(0)
	player.died.connect(_on_died)
	wave = int(Campaign.flags.get("flashback_wave", 0))
	player.global_position = built.start
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()

	Music.play(&"officer")
	Music.ambience([&"wind"])
	overlay = OVERLAY.new()
	add_child(overlay)
	var data: Dictionary = StoryData.FLASHBACKS[ID]
	overlay.open(data.title, data.telling)
	overlay.set_tracker("Hold the stair", "The duke's party is getting clear")
	var tips: CanvasLayer = load("res://scripts/ui/tip_card.gd").new()
	tips.at = Vector2(515, 140)
	add_child(tips)
	_opening.call_deferred()


# --- The set ------------------------------------------------------------------------

## The keep stair rising north out of the hall onto a dais, fenced off; banners and torches.
func _build_stair() -> void:
	var foot: Node3D = sections[0]
	var at := foot.global_position
	var kit := RaidKit.new()
	var geometry := Node3D.new()
	geometry.name = "Stair"
	add_child(geometry)
	# The kit's stair climbs toward -z from its low end: top at the dais (z -9), foot at z -6.
	kit.add("dungeon/stairs_wide", Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -9.0)))
	for x: float in [-7.5, 7.5]:
		kit.add("dungeon/banner_patternA_red", Transform3D(Basis.IDENTITY, at + Vector3(x, 0, -11.6)))
	for x: float in [-4.5, 4.5]:
		kit.add("dungeon/pillar_decorated", Transform3D(Basis.IDENTITY, at + Vector3(x, 0, -5.4)))
	# Where the stair narrows: carved pillars either side of the opening to the lower hall (the
	# edge itself is a low rail, solid but for that opening).
	for x: float in [-4.1, 4.1]:
		kit.add("dungeon/pillar_decorated", Transform3D(Basis.IDENTITY, at + Vector3(x, 0, 11.6)))
	kit.finish(geometry)
	var fence := StaticBody3D.new()
	fence.add_to_group("nav_source")
	add_child(fence)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.4, 3.0, 3.0)
	shape.shape = box
	shape.position = at + Vector3(0, 1.5, -7.5)
	fence.add_child(shape)
	for spot: Vector3 in [Vector3(-4.5, 1.5, -5.4), Vector3(4.5, 1.5, -5.4), Vector3(-4.1, 1.5, 11.6), Vector3(4.1, 1.5, 11.6)]:
		var pillar := CollisionShape3D.new()
		var post := BoxShape3D.new()
		post.size = Vector3(1.6, 3.0, 1.4)
		pillar.shape = post
		pillar.position = at + spot
		fence.add_child(pillar)
	# Torchlight on the stair, warm as the memory.
	for x: float in [-2.6, 2.6]:
		var light := OmniLight3D.new()
		light.light_color = Color(1, 0.62, 0.3)
		light.light_energy = 1.6
		light.omni_range = 7.0
		light.position = at + Vector3(x, 3.4, -8.2)
		add_child(light)


## The duke and two of the palace guard at the foot of the stair, about to climb.
func _build_party() -> void:
	var at: Vector3 = sections[0].global_position
	var people := [
		["res://assets/characters/Mage.glb", ["Mage_Hat"], Color(1.0, 0.82, 0.62), Vector3(0, 0, -4.6)],
		["res://assets/characters/Knight.glb", [], Color(0.75, 0.98, 0.95), Vector3(-1.2, 0, -3.8)],
		["res://assets/characters/Knight.glb", [], Color(0.75, 0.98, 0.95), Vector3(1.2, 0, -3.8)],
	]
	for person: Array in people:
		var model: Node3D = MODEL.new()
		model.model = load(person[0])
		model.hidden_parts = PackedStringArray(person[1])
		model.tint = person[2]
		model.scale = Vector3.ONE * 0.75
		model.position = at + person[3]
		model.rotation.y = PI
		add_child(model)
		_party.append(model)


## Up the stair and over the dais, out of sight. The duke goes first.
func _party_climbs() -> void:
	var at: Vector3 = sections[0].global_position
	for i in _party.size():
		var model := _party[i]
		var x := model.position.x - at.x
		var route := [at + Vector3(x * 0.5, 0, -6.0), at + Vector3(x * 0.5, 3.0, -9.0), at + Vector3(x * 0.5, 3.0, -10.6)]
		var tween := create_tween()
		tween.tween_interval(0.5 * i)
		var from := model.position
		for point: Vector3 in route:
			var flat := Vector3(point.x - from.x, 0, point.z - from.z)
			var seconds := from.distance_to(point) / 1.4
			tween.tween_callback(func() -> void:
				model.rotation.y = atan2(flat.x, flat.z)
				model.set_move_speed(1.4))
			tween.tween_property(model, "position", point, seconds)
			from = point
		tween.tween_callback(func() -> void: model.set_move_speed(0.0))


func _party_gone() -> void:
	for model in _party:
		var tween := create_tween()
		tween.tween_property(model, "position:y", model.position.y + 0.4, 0.8)
		tween.tween_callback(model.hide)


## Told again from a later wave: the party is already up the stair (or gone).
func _party_at_top() -> void:
	var at: Vector3 = sections[0].global_position
	for model in _party:
		if wave >= 2:
			model.hide()
		else:
			model.position = at + Vector3((model.position.x - at.x) * 0.5, 3.0, -10.6)
			model.rotation.y = 0.0


# --- The telling ----------------------------------------------------------------------

func _opening() -> void:
	Story.show_tip(&"memory")
	if wave == 0:
		await overlay.say("The Night of the Gate. The duke had to get up the keep stair and over the walls, and somebody had to hold the foot of it.")
		await overlay.say("That was me. Who else was there?", 2.4)
	else:
		_party_at_top()
		await get_tree().create_timer(1.0, false).timeout
	while not nav_ready:
		await get_tree().process_frame
	_start_wave(wave)


func _start_wave(index: int) -> void:
	wave = index
	Campaign.flags["flashback_wave"] = index
	overlay.set_tracker("Hold the stair", "The duke's party is getting clear" if index < 2 else "The duke is nearly clear",
		"wave %d of %d" % [index + 1, WAVES.size()])
	if index == 0:
		_party_climbs()
	elif _party[0].visible and index >= 2:
		_party_gone()
	var spawned := _spawn(WAVES[index].enemies)
	await overlay.say(WAVES[index].start)
	if spawned == 0:
		_on_wave_cleared()


func _spawn(ids: Array) -> int:
	var points: Array[Vector3] = sections[1].spawns
	for i in ids.size():
		var enemy: EnemyBase = load(ENEMIES[ids[i]]).instantiate()
		enemy.respawn_time = 0.0
		$Enemies.add_child(enemy)
		enemy.global_position = points[i % points.size()] + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
		enemy.reset_physics_interpolation()
		enemy.defeated.connect(_on_enemy_defeated)
		_alive += 1
	return ids.size()


func _on_enemy_defeated(_enemy: EnemyBase) -> void:
	_alive -= 1
	if _alive <= 0 and not ending:
		_on_wave_cleared()


func _on_wave_cleared() -> void:
	if not player.is_alive():
		return
	player.heal(BREATHER)
	await overlay.say(WAVES[wave].clear)
	if not player.is_alive() or ending:
		return
	if wave + 1 < WAVES.size():
		_start_wave(wave + 1)
	else:
		_last_stand()


## More than any man could hold: they pour in, and the memory fades before the end of it.
func _last_stand() -> void:
	ending = true
	if _party[0].visible:
		_party_gone()
	overlay.set_tracker("Hold the stair", "The duke is clear")
	_spawn(LAST_WAVE)
	await overlay.say("They kept coming. More than any man could hold.", LAST_STAND - 1.0)
	_end()


func _end() -> void:
	if _closing or not is_inside_tree():
		return
	_closing = true
	player.damage_taken_mult = 0.0
	# The last of the scene, for the card's backdrop (none without a screen, as in tests).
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
	if ending:
		# Overwhelmed at the last, as he tells it: the memory ends here either way.
		_end()
		return
	await overlay.say("No. That's not how it went.", 2.0)
	Campaign.flags["flashback_wave"] = wave
	get_tree().reload_current_scene()


## From the pause screen: "Leave the memory". Back to the Old Baths; nothing gained or lost.
func abandon(go_to_hub := true) -> void:
	Campaign.flags.erase("flashback_wave")
	if go_to_hub:
		get_tree().change_scene_to_file(HUB)
