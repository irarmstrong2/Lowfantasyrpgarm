extends Node3D
## One 24 m section of a raid. Walking in springs its ambush: enemies appear at the spawn
## markers and the gates shut until they're all down.

signal entered(section: Node3D)
signal cleared(section: Node3D)
signal enemy_defeated(enemy: EnemyBase)
## The fight has sprung and its men are out (after `entered`): a scene may play now (RaidScenes).
signal sprung(section: Node3D)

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
## What the officer says as you come into the yard (BarkData.OFFICERS); the raid sets it, and
## clears it when his entrance (RaidScenes) says it instead.
var officer_words := ""
## The hunter's shout as he comes on; off while his warning scene is still to play.
var hunter_words := true
## Quays operation: the captain fights only in the final liberation raid.
var encounter := ""
## A target job's lieutenant: his name over his head (the raid sets it).
var target_name := ""
## The chance a soldier in this section's fights is an elite (EnemyBase.ELITES); the raid sets it
## by tier. Never the officer, the hunter, a lieutenant or a clerk.
var elite_chance := 0.0
const NO_ELITE := [&"officer", &"hunter", &"lieutenant", &"clerk"]
const LIEUTENANT_HEALTH := 1.8

## A hand-built room (DistrictMaps): its men stand at posts and walk patrols before you arrive,
## and extra men come in through its doors. The generator fills these from the "G", "R" and "d" tiles.
var hand_built := false
## An outdoor place (template "open"): no gates to its open neighbours, the camera eases back here.
var open := false
var posts: Array[Dictionary] = []
var patrol_marks: Array[Vector3] = []
var doors: Array[Vector3] = []
var posted := false
var _tips_waiting: Array[StringName] = []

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
	# A hand-built room's men are already here: they turn on you rather than appear.
	if posted:
		alert_all(false)
	else:
		for i in enemy_ids.size():
			var id := enemy_ids[i]
			_spawn(id, officer_spawn if id == &"officer" else spawns[i % spawns.size()])
	# Someone shouts as the ambush springs; in the yard, the officer has words for you.
	var hunter := enemies.filter(func(e: EnemyBase) -> bool: return e.get("hunter") == true)
	var officer := enemies.filter(func(e: EnemyBase) -> bool: return e.scene_file_path.ends_with("officer.tscn") and e.get("hunter") != true)
	if not hunter.is_empty() and hunter_words:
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
	sprung.emit(self)


## A second fight in a section already entered (the pens' wave): the gates shut again until
## these are down too. `points` are where they come in.
func spawn_wave(ids: Array[StringName], points: Array[Vector3]) -> void:
	# In a hand-built room, nobody arrives in the open: they come through its doors.
	if hand_built and not doors.is_empty():
		points = doors
		Sfx.play("door", doors[0])
	if ids.is_empty() or points.is_empty():
		return
	if state != State.FIGHTING:
		state = State.FIGHTING
		for gate in gates:
			gate.hold(name)
	for i in ids.size():
		_spawn(ids[i], points[i % points.size()])


## A hand-built room's men, there from the start (the raid calls this once its rooms are built):
## each at a post facing its way, two walking between each pair of patrol marks. Nothing is sprung.
func post_guards() -> void:
	if not hand_built or posted or enemy_ids.is_empty() or (posts.is_empty() and patrol_marks.size() < 2):
		return
	posted = true
	var post_at := 0
	var marks := patrol_marks.duplicate()
	for id: StringName in enemy_ids:
		if id == &"officer":
			_spawn(id, officer_spawn, true, {"look": global_position})
		elif marks.size() >= 2:
			var a: Vector3 = marks.pop_front()
			var b: Vector3 = marks.pop_front()
			_spawn(id, a, true, {"patrol": [a, b]})
		elif not posts.is_empty():
			var post: Dictionary = posts[post_at % posts.size()]
			post_at += 1
			_spawn(id, post.at, true, {"look": post.look})
		else:
			_spawn(id, spawns[post_at % spawns.size()], true, {"look": global_position})
			post_at += 1


## Every man here turns on you: one saw you, was hurt, or you walked in. Their tips show now.
func alert_all(shout := true) -> void:
	var living := enemies.filter(func(e: EnemyBase) -> bool: return is_instance_valid(e) and e.is_alive())
	for enemy: EnemyBase in living:
		enemy.alert()
	for tip: StringName in _tips_waiting:
		Story.show_tip(tip)
	_tips_waiting.clear()
	if shout and not living.is_empty():
		living.pick_random().bark("spot")


## More men for this room (the fire's alarm, the bell): into the fight if there is one, through a
## door to wait with the others if its men are posted, or kept for when it's sprung.
func add_men(ids: Array[StringName]) -> void:
	if state == State.FIGHTING:
		spawn_wave(ids, spawns)
	elif posted and state == State.DORMANT:
		var points: Array[Vector3] = doors if not doors.is_empty() else spawns
		for i in ids.size():
			_spawn(ids[i], points[i % points.size()], true, {"look": global_position})
		if not doors.is_empty():
			Sfx.play("door", doors[0])
	elif state == State.DORMANT:
		enemy_ids.append_array(ids)


## `on_post`: a hand-built room's man, waiting (EnemyBase.alerted false) facing `post.look` or
## walking `post.patrol`, until he sees you or the room is sprung.
func _spawn(id: StringName, at: Vector3, on_post := false, post := {}) -> void:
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
	if on_post:
		enemy.alerted = false
		enemy.post_section = self
		enemy.patrol.assign(post.get("patrol", []))
	get_parent().get_node("Enemies").add_child(enemy)
	var spot := at + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	if on_post:
		# Each man after the first at a post or door stands on a ring round it: two bodies on
		# one spot are thrown apart by the physics (straight up, into the sky).
		var sharing := enemies.filter(func(e: EnemyBase) -> bool: return is_instance_valid(e) and e.global_position.distance_to(at) < 1.6).size()
		spot = at if sharing == 0 else at + Vector3(cos(sharing * 2.4), 0.0, sin(sharing * 2.4)) * 1.3
	enemy.global_position = spot
	enemy.reset_physics_interpolation()
	if on_post:
		var look: Vector3 = post.get("look", global_position) - enemy.global_position
		look.y = 0.0
		enemy.post_look = look.normalized()
		enemy.set("_watch_dir", enemy.post_look)
	enemy.defeated.connect(_on_enemy_defeated)
	enemies.append(enemy)
	_alive += 1
	# The first elite, and the first of each district's own men, get a tip (a posted man's when
	# he's alerted, not when the raid begins).
	var tips: Array[StringName] = []
	if enemy.elite != &"":
		tips.append(&"elite")
	if id in SIGHT_TIPS:
		tips.append(id)
	for tip in tips:
		if on_post:
			_tips_waiting.append(tip)
		else:
			Story.show_tip(tip)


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
