extends Node3D
## The corpse cart: Ravel's memory of the morning after the Gate, as it was. The palace burning,
## the Varn counting bodies, and Ravel wheeling a cart of the dead to the sea-wall postern, with
## the duke's seven-year-old daughter under the sheet, drugged still. A sneak, not a fight:
## lookouts on the wall turn their heads back and forth, and standing in a lookout's sight fills
## his suspicion ("?" over him) until he calls out and they all come for the cart. Being seen
## isn't the end; the postern is open either way. Same memory look and closing card as the
## others (postern.gd), on the postern's sea wall (postern_templates.gd).

const ID := &"corpse_cart"
const TEMPLATES := preload("res://scripts/flashback/postern_templates.gd")
const OVERLAY := preload("res://scripts/flashback/memory_overlay.gd")
const CARD := "res://scripts/ui/memory_card.gd"
const HUB := "res://scenes/old_baths.tscn"
const FOOTMAN := "res://scenes/enemies/footman.tscn"
const N := Vector2i(0, -1)
const S := Vector2i(0, 1)
## A lookout sees this far, this wide either side of where he's looking, and calls out after
## this long with Ravel in sight.
const SIGHT := 6.5
const SIGHT_ARC := 50.0
const NOTICE_TIME := 1.0
## How far each lookout's head turns either way, and how long a turn takes.
const LOOK_SWING := 70.0
const LOOK_TIME := 2.6

var sections: Array = []
var nav_ready := false
var is_memory := true
var seen := false
var door: Node3D
var overlay: Node
var lookouts: Array = []
var suspicion := {}  # lookout -> 0..NOTICE_TIME

var _marks := {}  # lookout -> Label3D "?"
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
	var built := RaidGenerator.build({"seed": 11, "district": &"", "cells": cells}, self, TEMPLATES.TEMPLATES)
	sections = built.sections
	region.bake_finished.connect(func() -> void: nav_ready = true)
	region.bake_navigation_mesh(true)
	hud.reload_on_death = false
	hud.context = "memory"
	player.set_crew("ravel")
	if Campaign.crew.has("ravel"):
		player.apply_loadout(Campaign.crew_bonus("ravel"))
	player.died.connect(_on_died)
	player.global_position = built.start
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()

	door = Node3D.new()
	door.set_script(load("res://scripts/one_shot_interactable.gd"))
	door.prompt = "Wheel the cart out through the postern"
	add_child(door)
	door.global_position = sections[0].special_spot
	door.used.connect(func(_node: Node3D) -> void: _end())
	_post_lookouts()

	Music.play(&"prologue")
	Music.ambience([&"wind", &"harbour"])
	overlay = OVERLAY.new()
	add_child(overlay)
	var data: Dictionary = StoryData.FLASHBACKS[ID]
	overlay.open(data.title, data.telling, data.get("look", "warm"))
	overlay.set_tracker("Get the cart to the postern", "Keep out of the lookouts' sight")
	var marker: CanvasLayer = load("res://scripts/ui/exit_marker.gd").new()
	marker.goal = func() -> Array: return [door, "The postern"]
	add_child(marker)
	_opening.call_deferred()


## Three lookouts on the wall, standing, heads turning back and forth over the quay.
func _post_lookouts() -> void:
	var wall: Node3D = sections[0]
	var spots: Array[Vector3] = [wall.global_position + Vector3(-7.0, 0, 3.0), wall.global_position + Vector3(0.5, 0, 6.5),
		wall.global_position + Vector3(7.5, 0, 2.0)]
	for i in spots.size():
		var guard: Node3D = load(FOOTMAN).instantiate()
		guard.respawn_time = 0.0
		$Enemies.add_child(guard)
		guard.global_position = spots[i]
		guard.reset_physics_interpolation()
		guard.bt_player.active = false
		guard.body.rotation.y = PI  # facing south, over the quay (enemies face along -z)
		var tween := guard.create_tween().set_loops()
		var swing := deg_to_rad(LOOK_SWING) * (1.0 if i % 2 == 0 else -1.0)
		tween.tween_property(guard.body, "rotation:y", PI + swing, LOOK_TIME).set_trans(Tween.TRANS_SINE)
		tween.tween_property(guard.body, "rotation:y", PI - swing, LOOK_TIME * 2.0).set_trans(Tween.TRANS_SINE)
		tween.tween_property(guard.body, "rotation:y", PI, LOOK_TIME).set_trans(Tween.TRANS_SINE)
		lookouts.append(guard)
		suspicion[guard] = 0.0
		var mark := Label3D.new()
		mark.text = "?"
		mark.font = Fx.FONT
		mark.font_size = 64
		mark.pixel_size = 0.008
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.no_depth_test = true
		mark.modulate = Color(1.0, 0.85, 0.5, 0.0)
		mark.position.y = 2.6
		guard.add_child(mark)
		_marks[guard] = mark


func _opening() -> void:
	await overlay.say("The morning after the Gate, as it was. The palace was burning and the Varn were counting bodies.")
	await overlay.say("I had a cart of them for the sea. One was breathing. Aurelie, seven years old, poppied still as the rest.", 3.2)


func _physics_process(delta: float) -> void:
	if seen or _closing or not is_instance_valid(player):
		return
	for guard: Node3D in lookouts:
		if not is_instance_valid(guard) or not guard.is_alive():
			continue
		var level: float = suspicion[guard]
		level = minf(level + delta, NOTICE_TIME) if sees(guard) else maxf(level - delta * 0.5, 0.0)
		suspicion[guard] = level
		(_marks[guard] as Label3D).modulate.a = level / NOTICE_TIME
		if level >= NOTICE_TIME:
			_spotted(guard)
			return


## Whether `guard` has Ravel in sight right now: near enough, and within his gaze.
func sees(guard: Node3D) -> bool:
	var to: Vector3 = player.global_position - guard.global_position
	to.y = 0.0
	if to.length() > SIGHT:
		return false
	var facing: Vector3 = -guard.body.global_basis.z
	facing.y = 0.0
	return facing.normalized().angle_to(to.normalized()) <= deg_to_rad(SIGHT_ARC)


## Seen: the lookout calls out, and they all come for the cart.
func _spotted(by: Node3D) -> void:
	seen = true
	by.bark("", "Halt! What's under that sheet?")
	for guard: Node3D in lookouts:
		if is_instance_valid(guard) and guard.is_alive():
			guard.create_tween().kill()
			(_marks[guard] as Label3D).modulate.a = 0.0
			guard.bt_player.active = true
	overlay.set_tracker("They've seen the cart", "Get it through the postern")
	await overlay.say("One of them lifted the sheet. I had a saw, and a reason.")


func _end() -> void:
	if _closing or not is_inside_tree():
		return
	_closing = true
	player.damage_taken_mult = 0.0
	await overlay.say("Nobody looks twice at a physician with a cart of dead." if not seen else "Out through the postern, and the sea took the rest.", 2.6)
	overlay.hide_text()
	hud.visible = false
	await get_tree().process_frame
	var still: Texture2D = null
	if DisplayServer.get_name() != "headless":
		var image := get_viewport().get_texture().get_image()
		if image:
			still = ImageTexture.create_from_image(image)
	await overlay.fade_out(1.6)
	var result := Campaign.finish_flashback(ID)
	var card: UiScreen = load(CARD).new()
	add_child(card)
	card.open(ID, result, still)


func _on_died() -> void:
	(hud.get_node("DeathText") as Label).set_deferred("visible", false)
	await overlay.say("No. It went like that. Again.", 2.0)
	get_tree().reload_current_scene()


## From the pause screen: "Leave the memory". Back to the Old Baths; nothing gained or lost.
func abandon(go_to_hub := true) -> void:
	if go_to_hub:
		get_tree().change_scene_to_file(HUB)
