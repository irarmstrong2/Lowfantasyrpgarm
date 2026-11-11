extends Node3D
## One 24 m section of a raid. Walking in springs its ambush: enemies appear at the spawn
## markers and the gates shut until they're all down.

signal entered(section: Node3D)
signal cleared(section: Node3D)
signal enemy_defeated(enemy: EnemyBase)

enum State { DORMANT, FIGHTING, CLEARED }

const ENEMIES := {
	&"footman": preload("res://scenes/enemies/footman.tscn"),
	&"crossbowman": preload("res://scenes/enemies/crossbowman.tscn"),
	&"shock_trooper": preload("res://scenes/enemies/shock_trooper.tscn"),
	&"gang_tough": preload("res://scenes/enemies/gang_tough.tscn"),
	&"officer": preload("res://scenes/enemies/officer.tscn"),
	# A target job's named lieutenant (DistrictOperation): a shock trooper with a name and more blood.
	&"lieutenant": preload("res://scenes/enemies/shock_trooper.tscn"),
	# The Commission's hunter: an officer of his own (Campaign.HUNTER).
	&"hunter": preload("res://scenes/enemies/officer.tscn"),
	&"grenadier": preload("res://scenes/enemies/grenadier.tscn"),
	&"shieldman": preload("res://scenes/enemies/shieldman.tscn"),
	&"butcher": preload("res://scenes/enemies/butcher.tscn"),
	&"clerk": preload("res://scenes/enemies/clerk.tscn"),
	&"skirmisher": preload("res://scenes/enemies/skirmisher.tscn"),
	# The Terraces' own: the Commission's duellists.
	&"duellist": preload("res://scenes/enemies/duellist.tscn"),
	# The Citadel's own: a pavise screening a crossbowman.
	&"pavisier": preload("res://scenes/enemies/pavisier.tscn"),
	# The Waterside's own: harbour wardens with boathooks.
	&"warden": preload("res://scenes/enemies/warden.tscn"),
	# Low Town's own: Mother Grist's lads with their grease pots.
	&"tallow_lad": preload("res://scenes/enemies/tallow_lad.tscn"),
}
## The districts' own men, each with a tip of the same id the first time one comes on (StoryData.TIPS).
const SIGHT_TIPS: Array[StringName] = [&"warden", &"tallow_lad", &"duellist", &"pavisier"]

var kind := "combat"
var enemy_ids: Array[StringName] = []
## Directions to the neighbouring sections: on the main path, the way in first, then the way on.
var links: Array[Vector2i] = []
## Enemies held back for a job's second fight (the pens' wave), sent in by spawn_wave().
var wave: Array[StringName] = []
var spawns: Array[Vector3] = []
var officer_spawn := Vector3.ZERO
## Template "x" spot: the quiet room's seat, the cache, or anything else a scene puts there.
var special_spot := Vector3.ZERO
var gates: Array[Node3D] = []
var enemies: Array[EnemyBase] = []
var state := State.DORMANT
## The district's officer health (Low Town's are a little tougher); the raid sets it.
var officer_health := 1.0
## The officer's own trick from the Terraces up (DistrictData "officer_signature"); the raid sets it.
var officer_signature := {}
## What the officer says as you come into the yard (BarkData.OFFICERS); the raid sets it.
var officer_words := ""
## Quays operation: the captain fights only in the final liberation raid.
var encounter := ""
## A target job's lieutenant: his name over his head (the raid sets it).
var target_name := ""
## The chance a soldier in this section's fights is an elite (EnemyBase.ELITES); the raid sets it
## by tier. Never the officer, the hunter, a lieutenant or a clerk.
var elite_chance := 0.0
const NO_ELITE := [&"officer", &"hunter", &"lieutenant", &"clerk"]
const LIEUTENANT_HEALTH := 1.8

var _alive := 0


func _ready() -> void:
	# Inset trigger so the player is well inside before the gates shut behind them.
	var trigger := Area3D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(RaidGenerator.CELL - 7.0, 4.0, RaidGenerator.CELL - 7.0)
	shape.shape = box
	shape.position.y = 2.0
	trigger.add_child(shape)
	add_child(trigger)
	trigger.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if state != State.DORMANT or not body.is_in_group("player"):
		return
	entered.emit(self)
	if enemy_ids.is_empty():
		state = State.CLEARED
		cleared.emit(self)
		return
	state = State.FIGHTING
	for gate in gates:
		gate.hold(name)
	Sfx.play("door", body.global_position)
	for i in enemy_ids.size():
		var id := enemy_ids[i]
		_spawn(id, officer_spawn if id == &"officer" else spawns[i % spawns.size()])
	# Someone shouts as the ambush springs; in the yard, the officer has words for you.
	var hunter := enemies.filter(func(e: EnemyBase) -> bool: return e.get("hunter") == true)
	var officer := enemies.filter(func(e: EnemyBase) -> bool: return e.scene_file_path.ends_with("officer.tscn") and e.get("hunter") != true)
	if not hunter.is_empty():
		var lines: Array = Campaign.HUNTER.lines
		hunter[0].bark("", lines[mini(Campaign.hunter_marks(), lines.size() - 1)])
	elif not officer.is_empty() and officer_words != "":
		officer[0].bark("", officer_words)
	elif not enemies.is_empty():
		enemies.pick_random().bark("spot")
	if encounter in ["strand", "haldt"]:
		for enemy in enemies:
			if enemy.get("commands_enabled") == true:
				enemy.escort.assign(enemies.filter(func(other: EnemyBase) -> bool: return other != enemy))


## A second fight in a section already entered (the pens' wave): the gates shut again until
## these are down too. `points` are where they come in.
func spawn_wave(ids: Array[StringName], points: Array[Vector3]) -> void:
	if ids.is_empty() or points.is_empty():
		return
	if state != State.FIGHTING:
		state = State.FIGHTING
		for gate in gates:
			gate.hold(name)
	for i in ids.size():
		_spawn(ids[i], points[i % points.size()])


func _spawn(id: StringName, at: Vector3) -> void:
	# One Commission clerk to an ambush; any more come as footmen.
	if id == &"clerk" and enemies.any(func(other: EnemyBase) -> bool: return is_instance_valid(other) and other.has_signal("whistled")):
		id = &"footman"
	var enemy: EnemyBase = ENEMIES[id].instantiate()
	if "section" in enemy:
		enemy.section = self
	enemy.respawn_time = 0.0
	if id == &"officer":
		enemy.max_health *= officer_health
		enemy.signature = officer_signature
		if encounter in ["strand", "haldt"]:
			enemy.commands_enabled = true
	elif kind != "officer" and not id in NO_ELITE and randf() < elite_chance:
		var traits: Array = EnemyBase.ELITES.keys()
		enemy.apply_elite(traits[randi() % traits.size()])
	if id == &"lieutenant":
		enemy.max_health *= LIEUTENANT_HEALTH
		enemy.set_meta(&"lieutenant", true)
		var tag := Label3D.new()
		tag.text = target_name if target_name != "" else "The lieutenant"
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.pixel_size = 0.006
		tag.font_size = 40
		tag.outline_size = 10
		tag.modulate = Color(0.92, 0.72, 0.36)
		tag.position = Vector3(0, 2.9, 0)
		enemy.add_child(tag)
	elif id == &"hunter":
		enemy.hunter = true
		enemy.max_health *= float(Campaign.HUNTER.health) * (1.0 + float(Campaign.HUNTER.per_escape) * Campaign.hunter_marks())
		enemy.signature = Campaign.HUNTER.signature
		if Raid.active:
			Raid.hunter = maxi(Raid.hunter, Raid.HUNTER_MET)
	get_parent().get_node("Enemies").add_child(enemy)
	enemy.global_position = at + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	enemy.reset_physics_interpolation()
	enemy.defeated.connect(_on_enemy_defeated)
	enemies.append(enemy)
	_alive += 1
	# The first elite, and the first of each district's own men, get a tip.
	if enemy.elite != &"":
		Story.show_tip(&"elite")
	if id in SIGHT_TIPS:
		Story.show_tip(id)


func _on_enemy_defeated(enemy: EnemyBase) -> void:
	_alive -= 1
	enemy_defeated.emit(enemy)
	var living := enemies.filter(func(e: EnemyBase) -> bool: return is_instance_valid(e) and e.is_alive())
	if not living.is_empty() and randf() < 0.5:
		living.pick_random().bark("ally_down")
	if _alive > 0:
		return
	state = State.CLEARED
	for gate in gates:
		gate.release(name)
	Sfx.play("door", global_position)
	cleared.emit(self)


func living_count() -> int:
	return _alive
