extends Node3D
## The keep stair as it was (the honest telling): the Night of the Gate as it happened, told flat
## and cold. Brenner leaves Pim Arlan, nineteen, to hold the foot of the keep stair ("I'll fetch
## the others") and goes along the gallery to the treasury, which stands open, to fill his coat
## from three strongboxes. Varn scouts come in by the gallery; he gets out by the side passage,
## back past the stair, where the lad has thrown down his sword and the duke lies on the steps,
## and away through the cellars. Then the closing card: "That's how it was." The memory's words
## and look are in StoryData.FLASHBACKS; its rooms in keep_stair_honest_templates.gd.
## The blows land as hard as they did. The scouts are the only fight, so if Brenner falls he
## tells it again from there, the coat already full. Esc offers "Leave the memory" (abandon),
## back to the Old Baths with nothing lost.

const ID := &"keep_stair_honest"
const TEMPLATES := preload("res://scripts/flashback/keep_stair_honest_templates.gd")
const OVERLAY := preload("res://scripts/flashback/memory_overlay.gd")
const MODEL := preload("res://scripts/character_model.gd")
const POSED := preload("res://scripts/flashback/posed_model.gd")
const CARD := "res://scripts/ui/memory_card.gd"
const HUB := "res://scenes/old_baths.tscn"
const BOX := "res://scenes/raid/cache_chest.tscn"
const EXIT := "res://scenes/raid/raid_exit.tscn"
const SWORD := "res://assets/weapons/sword_1handed.gltf"
const ENEMIES := {
	&"footman": "res://scenes/enemies/footman.tscn",
	&"crossbowman": "res://scenes/enemies/crossbowman.tscn",
}
## Where a retelling starts: "scouts" once they've come in (before that there's nothing to fall to).
const CHECKPOINT := "flashback_honest_step"
const N := Vector2i(0, -1)
const E := Vector2i(1, 0)
const S := Vector2i(0, 1)
const W := Vector2i(-1, 0)
## The sections, in the order of `cells` in _ready.
enum Room { FOOT, GALLERY, TREASURY, PASSAGE }
enum Phase { STAIR, TREASURY, SCOUTS, ESCAPE, PAST_STAIR, ENDING }
## Crowns in each strongbox, in the order he opens them.
const CROWNS := [40, 55, 70]
const SCOUTS: Array[StringName] = [&"footman", &"crossbowman", &"footman"]
## The palace guard's colours, the duke's, and the Varn footman's (scenes/enemies/footman.tscn).
const GUARD := Color(0.75, 0.98, 0.95)
const DUKE := Color(1.0, 0.82, 0.62)
const VARN := Color(1.05, 0.85, 0.55)
## Arlan on his knees: a moment of getting up off the floor, held.
const KNEEL := ["Lie_StandUp", 1.6]

var sections: Array = []
var nav_ready := false
var phase := Phase.STAIR
var is_memory := true
var boxes: Array[Node3D] = []
var opened := 0
var coat := 0
var exit: Node3D
## Arlan at his post, and the stair as Brenner finds it on the way out (shown once the scouts come).
var arlan: Node3D
var aftermath: Array[Node3D] = []
var overlay: Node

var _alive := 0
var _closing := false
var _party: Array[Node3D] = []
var _post: Array[Node3D] = []

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	get_tree().paused = false
	var cells := [
		{"pos": Vector2i(0, -1), "kind": "start", "template": &"foot", "links": [E, S], "enemies": []},
		{"pos": Vector2i(1, -1), "kind": "gallery", "template": &"gallery", "links": [W, S], "enemies": []},
		{"pos": Vector2i(1, 0), "kind": "treasury", "template": &"treasury", "links": [N, W], "enemies": []},
		{"pos": Vector2i(0, 0), "kind": "passage", "template": &"passage", "links": [E, N], "enemies": []},
	]
	for cell: Dictionary in cells:
		var links: Array[Vector2i] = []
		links.assign(cell.links)
		cell.links = links
	var built := RaidGenerator.build({"seed": 5, "district": &"", "cells": cells}, self, TEMPLATES.TEMPLATES)
	sections = built.sections
	_build_stair()
	_build_party()
	_build_aftermath()
	_build_treasury()
	_build_ways()
	# The side passage stays shut until the scouts are down: the only way is the gallery.
	gate(Room.FOOT, Room.PASSAGE).hold("later")
	gate(Room.TREASURY, Room.PASSAGE).hold("later")
	room(Room.TREASURY).entered.connect(_on_treasury_entered.unbind(1))

	# Regions build in step: see raid.gd.
	region.bake_finished.connect(func() -> void: nav_ready = true)
	region.bake_navigation_mesh(true)
	hud.reload_on_death = false
	hud.context = "memory"
	if Campaign.crew.has("brenner"):
		player.apply_loadout(Campaign.crew_bonus("brenner"))
	player.set_dressings(0)
	player.died.connect(_on_died)
	var retelling: bool = Campaign.flags.get(CHECKPOINT, "") == "scouts"
	if retelling:
		# Told again from the scouts: the coat's already full.
		phase = Phase.SCOUTS
		for box in boxes:
			_empty(box)
		opened = boxes.size()
		coat = _total(opened)
		player.global_position = room(Room.TREASURY).global_position + Vector3(-3.5, 0.1, 4.0)
	else:
		player.global_position = built.start
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()

	Music.play(&"raid")
	Music.ambience([&"wind", &"drips"])
	overlay = OVERLAY.new()
	add_child(overlay)
	var data: Dictionary = StoryData.FLASHBACKS[ID]
	overlay.open(data.title, data.telling, data.get("look", "cold"))
	overlay.set_tracker("The keep stair", "Fetch the others")
	var tips: CanvasLayer = load("res://scripts/ui/tip_card.gd").new()
	tips.at = Vector2(515, 140)
	add_child(tips)
	_opening.call_deferred(retelling)


func room(which: Room) -> Node3D:
	return sections[which]


## The gate in the opening between two rooms.
func gate(a: Room, b: Room) -> Node3D:
	for shared: Node3D in room(a).gates:
		if shared in room(b).gates:
			return shared
	return null


# --- The set ------------------------------------------------------------------------

## The keep stair rising north out of the hall onto a dais, fenced off; banners, carved pillars
## and torchlight. The same stair as Brenner's own telling (keep_stair.gd).
func _build_stair() -> void:
	var at: Vector3 = room(Room.FOOT).global_position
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
	kit.finish(geometry)
	var fence := StaticBody3D.new()
	fence.add_to_group("nav_source")
	add_child(fence)
	_box_shape(fence, Vector3(5.4, 3.0, 3.0), at + Vector3(0, 1.5, -7.5))
	for x: float in [-4.5, 4.5]:
		_box_shape(fence, Vector3(1.6, 3.0, 1.4), at + Vector3(x, 1.5, -5.4))
	for x: float in [-2.6, 2.6]:
		_light(at + Vector3(x, 3.4, -8.2), 1.6, 7.0)


## The duke and two of the palace guard on the top steps of the stair, looking back down it.
func _build_party() -> void:
	var at: Vector3 = room(Room.FOOT).global_position
	_party.append(_person(MODEL.new(), "Mage", ["Mage_Hat"], [], DUKE, at + Vector3(0, 2.62, -8.6), 0.0))
	for x: float in [-1.3, 1.3]:
		_party.append(_person(MODEL.new(), "Knight", [], [], GUARD, at + Vector3(x, 3.0, -9.3), 0.0))
	# Arlan at the foot of it, as he was told: bare-headed, sword and shield, facing the hall.
	var post: Vector3 = _marked(Room.FOOT, "a")[0]
	arlan = _person(MODEL.new(), "Knight", ["Knight_Helmet", "Knight_Cape"], ["1H_Sword", "Round_Shield"], GUARD, post, 0.0)
	_post = [arlan, _blocker(post, Vector3(0.8, 1.8, 0.8))]


## The stair as he finds it on the way out, hidden until then: the duke on the steps, the lad on
## his knees with his sword on the floor, and a Varn footman standing over him.
func _build_aftermath() -> void:
	var at: Vector3 = room(Room.FOOT).global_position
	var post: Vector3 = _marked(Room.FOOT, "a")[0]
	# On his back, head up the bottom steps, where he fell.
	var duke: Node3D = MODEL.new()
	duke.idle_animation = "Death_A_Pose"
	_person(duke, "Mage", ["Mage_Hat"], [], DUKE, at + Vector3(0.8, 0.1, -5.3), 0.0)
	duke.rotation.x = 0.35
	var kneeling: Node3D = POSED.new()
	kneeling.pose_clip = KNEEL[0]
	kneeling.pose_time = KNEEL[1]
	_person(kneeling, "Knight", ["Knight_Helmet", "Knight_Cape"], [], GUARD, post + Vector3(-0.3, 0, 0.8), 0.5)
	# Flat on the floor in front of him, lying across the view so it reads as dropped.
	var sword: Node3D = load(SWORD).instantiate()
	sword.position = post + Vector3(0.3, 0.05, 1.8)
	sword.rotation = Vector3(PI * 0.5, 2.36, 0)
	sword.scale = Vector3.ONE * 0.75
	add_child(sword)
	var standing_over := post + Vector3(1.1, 0, 0.1)
	var footman: Node3D = MODEL.new()
	_person(footman, "Knight", ["Knight_Cape"], ["1H_Sword", "Rectangle_Shield"], VARN, standing_over, atan2(-1.4, 0.7))
	aftermath = [duke, kneeling, sword, footman,
		_blocker(post + Vector3(-0.3, 0, 0.8), Vector3(0.9, 1.0, 0.9)), _blocker(standing_over, Vector3(0.8, 1.8, 0.8))]
	for node in aftermath:
		_set_present(node, false)


## The treasury: three strongboxes to fill a coat from, the counting table, the duke's banners.
func _build_treasury() -> void:
	var at: Vector3 = room(Room.TREASURY).global_position
	for spot: Vector3 in _marked(Room.TREASURY, "g"):
		var box: Node3D = load(BOX).instantiate()
		box.prompt = "Fill your coat"
		box.position = spot
		box.rotation.y = PI if spot.z > at.z else 0.0
		add_child(box)
		# A strongbox fit for a duke: the gilded chest in place of the raid's plain one.
		var plain: Node3D = box.get_node("Chest")
		var gilded: Node3D = load("res://assets/dungeon/chest_gold.glb").instantiate()
		gilded.transform = plain.transform
		box.remove_child(plain)
		plain.queue_free()
		box.add_child(gilded)
		box.used.connect(_on_box_used)
		boxes.append(box)
	var kit := RaidKit.new()
	var geometry := Node3D.new()
	geometry.name = "Treasury"
	add_child(geometry)
	for x: float in [-7.5, 7.5]:
		kit.add("dungeon/banner_patternA_red", Transform3D(Basis.IDENTITY, at + Vector3(x, 0, -8.6)))
	kit.add("dungeon/coin_stack_large", Transform3D(Basis.IDENTITY, at + Vector3(-1.5, 0.8, -2.2)))
	kit.add("dungeon/coin_stack_medium", Transform3D(Basis(Vector3.UP, 0.7), at + Vector3(-1.4, 0.8, 0.6)))
	kit.add("dungeon/candle_triple", Transform3D(Basis.IDENTITY, at + Vector3(-1.6, 0.8, 2.4)))
	kit.add("dungeon/coin_stack_small", Transform3D(Basis.IDENTITY, at + Vector3(5.6, 0, -6.8)))
	kit.add("dungeon/chest_gold", Transform3D(Basis(Vector3.UP, 0.3), at + Vector3(-9.6, 0, 7.6)))
	kit.add("dungeon/trunk_large_A", Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(9.7, 0, 1.5)))
	kit.finish(geometry)
	_light(at + Vector3(-1.6, 1.9, 2.4), 1.2, 6.0)
	_light(at + Vector3(4.5, 2.6, -5.0), 0.9, 7.0)


## Light along the gallery and the side passage, and the cellar grate out of the stair hall.
func _build_ways() -> void:
	var gallery: Vector3 = room(Room.GALLERY).global_position
	for x: float in [-6.0, 6.0]:
		_light(gallery + Vector3(x, 2.6, -5.6), 1.0, 7.0)
	var passage: Vector3 = room(Room.PASSAGE).global_position
	_light(passage + Vector3(0.0, 2.4, -5.0), 0.8, 7.0)
	_light(passage + Vector3(4.0, 2.4, 0.0), 0.8, 7.0)
	exit = load(EXIT).instantiate()
	exit.position = _marked(Room.FOOT, "e")[0]
	add_child(exit)
	exit.used.connect(_end)


func _person(model: Node3D, kind: String, hidden: Array, gear: Array, tint: Color, at: Vector3, facing: float) -> Node3D:
	model.model = load("res://assets/characters/%s.glb" % kind)
	model.hidden_parts = PackedStringArray(hidden)
	model.gear = PackedStringArray(gear)
	model.tint = tint
	model.scale = Vector3.ONE * 0.75
	model.position = at
	model.rotation.y = facing
	add_child(model)
	return model


## Something solid where a person stands, so Brenner doesn't walk through them.
func _blocker(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	_box_shape(body, size, at + Vector3(0, size.y * 0.5, 0))
	return body


func _box_shape(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)


func _light(at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.62, 0.3)
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	add_child(light)


## Shows or hides a person or prop (and turns a blocker's collision on or off with it).
func _set_present(node: Node3D, present: bool) -> void:
	node.visible = present
	for shape: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred("disabled", not present)


## World positions of the tiles a room's template marks with `mark` ("g", "a", "e").
func _marked(which: Room, mark: String) -> Array[Vector3]:
	var template: StringName = [&"foot", &"gallery", &"treasury", &"passage"][which]
	var rows: Array = TEMPLATES.TEMPLATES[template].rows
	var centre: Vector3 = room(which).global_position
	var spots: Array[Vector3] = []
	for row in rows.size():
		var line: String = rows[row]
		for col in line.length():
			if line[col] == mark:
				var half := RaidGenerator.CELL * 0.5
				spots.append(centre + Vector3(-half + RaidGenerator.TILE * (col + 0.5), 0.0, -half + RaidGenerator.TILE * (row + 0.5)))
	return spots


## Once the scouts are in: the stair as he'll find it, out of sight from the treasury.
func _show_aftermath() -> void:
	for model in _party:
		model.hide()
	for node in _post:
		_set_present(node, false)
	for node in aftermath:
		_set_present(node, true)


# --- The telling ----------------------------------------------------------------------

func _opening(retelling: bool) -> void:
	Story.show_tip(&"memory")
	if retelling:
		overlay.show_tally(_coat_text())
		await get_tree().create_timer(0.8, false).timeout
		_start_scouts()
		return
	overlay.say("I told the lad to hold the stair. I said I'd fetch the others.")


func _on_treasury_entered() -> void:
	if phase == Phase.STAIR:
		_enter_treasury()


func _enter_treasury() -> void:
	phase = Phase.TREASURY
	overlay.set_tracker("The treasury", "Fill your coat", "0 of %d" % boxes.size())
	overlay.say("The doors were open. Nobody on them.")


func _on_box_used(box: Node3D) -> void:
	if phase < Phase.TREASURY:
		_enter_treasury()
	if phase != Phase.TREASURY:
		return
	var crowns: int = CROWNS[mini(opened, CROWNS.size() - 1)]
	opened += 1
	coat += crowns
	_empty(box)
	Sfx.play("coins", box.global_position)
	overlay.show_tally(_coat_text(), "+%d crowns" % crowns)
	overlay.set_tracker("The treasury", "Fill your coat", "%d of %d" % [opened, boxes.size()])
	if opened >= boxes.size():
		_start_scouts()


## A strongbox emptied: nothing left to take, nothing glinting.
func _empty(box: Node3D) -> void:
	box.spent = true
	var glint := box.get_node_or_null("Glint")
	if glint:
		glint.visible = false


func _total(count: int) -> int:
	var total := 0
	for i in mini(count, CROWNS.size()):
		total += CROWNS[i]
	return total


func _coat_text() -> String:
	return "In his coat: %d crowns" % coat


## The scouts come in by the gallery, behind him. From here on a fall is told again from here.
func _start_scouts() -> void:
	phase = Phase.SCOUTS
	Campaign.flags[CHECKPOINT] = "scouts"
	_show_aftermath()
	gate(Room.GALLERY, Room.TREASURY).hold("gallery")
	overlay.set_tracker("The treasury", "Varn scouts, in by the gallery")
	Music.combat(true)
	while not nav_ready:
		await get_tree().process_frame
	if phase != Phase.SCOUTS or not player.is_alive():
		return
	_spawn(SCOUTS, room(Room.TREASURY).spawns)
	overlay.say("They came in by the gallery. I didn't stay to count them.")


func _spawn(ids: Array[StringName], points: Array[Vector3]) -> void:
	for i in ids.size():
		var enemy: EnemyBase = load(ENEMIES[ids[i]]).instantiate()
		enemy.respawn_time = 0.0
		$Enemies.add_child(enemy)
		enemy.global_position = points[i % points.size()] + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
		enemy.reset_physics_interpolation()
		enemy.defeated.connect(_on_enemy_defeated)
		_alive += 1


func _on_enemy_defeated(_enemy: EnemyBase) -> void:
	_alive -= 1
	if _alive <= 0 and phase == Phase.SCOUTS and player.is_alive():
		_scouts_down()


## The way out: not back along the gallery, where there are more of them, but the side passage.
func _scouts_down() -> void:
	phase = Phase.ESCAPE
	Music.combat(false)
	gate(Room.TREASURY, Room.PASSAGE).release("later")
	gate(Room.FOOT, Room.PASSAGE).release("later")
	overlay.set_tracker("Get out", "By the side passage, back past the stair")
	overlay.say("There were more in the gallery. I went the other way.")


func _physics_process(_delta: float) -> void:
	if phase == Phase.ESCAPE and _in_stair_hall(player.global_position):
		_past_stair()


## Back in the stair hall from the side passage, near enough to see the foot of the stair.
func _in_stair_hall(at: Vector3) -> bool:
	var local := at - room(Room.FOOT).global_position
	return absf(local.x) < RaidGenerator.CELL * 0.5 and local.z < 3.0 and local.z > -RaidGenerator.CELL * 0.5


func _past_stair() -> void:
	phase = Phase.PAST_STAIR
	exit.active = true
	overlay.set_tracker("Get out", "Slip away through the cellars")
	overlay.say("The lad had thrown down his sword. The duke hadn't got clear.")


func _end() -> void:
	if _closing or not is_inside_tree():
		return
	_closing = true
	phase = Phase.ENDING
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
	Campaign.flags.erase(CHECKPOINT)
	var result := Campaign.finish_flashback(ID)
	var card: UiScreen = load(CARD).new()
	add_child(card)
	card.open(ID, result, still)


func _on_died() -> void:
	(hud.get_node("DeathText") as Label).set_deferred("visible", false)
	if _closing:
		return
	if phase >= Phase.SCOUTS:
		Campaign.flags[CHECKPOINT] = "scouts"
	overlay.say("No. I got out.", 2.0)
	# A timer rather than the line itself, so nothing said meanwhile can hold up the retelling.
	await get_tree().create_timer(3.0, false).timeout
	if is_inside_tree() and not _closing:
		get_tree().reload_current_scene()


## From the pause screen: "Leave the memory". Back to the Old Baths; nothing gained or lost.
func abandon(go_to_hub := true) -> void:
	Campaign.flags.erase(CHECKPOINT)
	if go_to_hub:
		get_tree().change_scene_to_file(HUB)
