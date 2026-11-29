class_name RaidScenes
extends Node
## The named enemies' scenes during a raid (docs/mockups/cycle15.html; OfficerScenes has them):
## the officer's entrance as you first step into his yard in his district's third raid, his fall
## when he dies (and the street as you get clear), and Inquirer Morrow's warning and fall. Each
## plays once a campaign (ScenePlayer.seen), never in a quest job's or a held district's raid.
##
## They play on the raid's live world: the stage below answers the camera marks round the man
## and his yard. While one plays the fight is frozen (the player, every enemy, their bolts and
## pots, the raid's jobs and screens stop processing; music and ambience go on), the HUD hides,
## and after it the camera comes back and play resumes; after an entrance you get a beat to move
## before they do.

signal scene_done(id: StringName)

## Seconds after an entrance in which you can move and they can't.
const BEAT := 1.0
## Nodes the raid's scene file has (art, light, navigation) keep running; what the raid adds at
## run time (its jobs, screens and the crew call) stops with the fight.
const KEEP_RUNNING := ["NightEnvironment", "NavigationRegion3D"]

var raid: Node3D
## The scene now playing, and its stage (null between scenes).
var scene_player: ScenePlayer
var stage: Stage
## The officer fell with his fall shown this raid: the street plays as you get out.
var street_due := false
## From the call to play() until the scene is over and the fight let go.
var _busy := false
var _frozen: Array = []
var _dying: Node


# --- When ---------------------------------------------------------------------------

## This raid has its officer's scenes: story scenes on (the campaign, or asked for), his
## operation's third raid with him in the yard (not a quest job's rearguard or a held district's).
func officer_raid() -> bool:
	return raid.story_scenes and not raid.quest_rearguard and not raid.operation.is_empty() \
		and raid._encounter() in ["", "strand", "haldt"] and OfficerScenes.has(raid.district)


func entrance_due() -> bool:
	return officer_raid() and not ScenePlayer.seen().has(String(OfficerScenes.entrance_id(raid.district)))


func warning_due() -> bool:
	return raid.story_scenes and not ScenePlayer.seen().has(String(OfficerScenes.MORROW_WARNING))


func playing() -> bool:
	return _busy


## Waits while a scene plays (the raid's end and its "get out" beat wait for a fall).
func idle() -> void:
	while playing():
		await scene_done


# --- Triggers -----------------------------------------------------------------------

## A section's fight has sprung (its men are out): his entrance in the yard, or Morrow's warning.
func on_sprung(section: Node3D) -> void:
	if playing():
		return
	var living: Array = section.enemies.filter(func(e: EnemyBase) -> bool: return is_instance_valid(e) and e.is_alive())
	var hunter: Array = living.filter(func(e: EnemyBase) -> bool: return e.get("hunter") == true)
	var officer: Array = living.filter(func(e: EnemyBase) -> bool: return e.scene_file_path.ends_with("officer.tscn") and e.get("hunter") != true)
	if section.kind == "officer" and not officer.is_empty() and entrance_due():
		# By path: this compiles before the autoloads exist.
		var state := get_node("/root/Raid")
		var crew: String = state.crew_id if state.active else "brenner"
		await play(OfficerScenes.entrance(raid.district, crew), officer[0], section, BEAT)
	elif not hunter.is_empty() and warning_due():
		await play(OfficerScenes.morrow_warning(), hunter[0], section, BEAT)


## Whether this death has a fall to show now (raid.gd waits for fall() before going on).
func has_fall(enemy: EnemyBase) -> bool:
	if not raid.story_scenes or playing():
		return false
	if enemy.get("hunter") == true:
		return not ScenePlayer.seen().has(String(OfficerScenes.MORROW_FALL))
	return enemy.scene_file_path.ends_with("officer.tscn") and officer_raid() \
		and not ScenePlayer.seen().has(String(OfficerScenes.fall_id(raid.district)))


## His death line and what he leaves behind, now; the street waits for the escape (street()).
## Morrow's plays whole.
func fall(enemy: EnemyBase) -> void:
	var section: Node3D = enemy.get("section") if enemy.get("section") else _section_of(enemy)
	if enemy.get("hunter") == true:
		await play(OfficerScenes.morrow_fall(), enemy, section)
		return
	street_due = true
	await play(OfficerScenes.part(OfficerScenes.fall(raid.district), "death"), enemy, section)


## The street coming back out and "<District> · free", as you get clear (before the results).
func street() -> void:
	if not street_due:
		return
	street_due = false
	var yard: Array = raid.sections.filter(func(s: Node3D) -> bool: return s.kind == "officer")
	var section: Node3D = yard[0] if not yard.is_empty() else null
	await play(OfficerScenes.part(OfficerScenes.fall(raid.district), "street"), null, section)


# --- Playing ------------------------------------------------------------------------

## Plays `scene` on the live world round `focus` (the man) in `section`, with the fight frozen.
## `beat`: seconds after it in which the player moves and the enemies still don't.
func play(scene: Dictionary, focus: Node3D, section: Node3D, beat := 0.0) -> void:
	if scene.is_empty() or (scene.get("shots", []) as Array).is_empty() or playing():
		return
	_busy = true
	# Out of the physics step first: bodies can't leave the world while its queries are flushing
	# (a yard's trigger, a bolt's hit), and nobody gets a further tick in.
	await get_tree().physics_frame
	stage = Stage.new()
	stage.name = "SceneStage"
	raid.add_child(stage)
	stage.setup(focus, section, raid.player)
	_freeze(focus)
	scene_player = ScenePlayer.new()
	scene_player.name = "ScenePlayer"
	scene_player.hud_root = raid
	# Last in the raid, so it hears Esc and the other keys before the raid's own screens do.
	raid.move_child(self, -1)
	add_child(scene_player)
	scene_player.play(scene, stage)
	await scene_player.finished
	var id := StringName(scene.get("id", ""))
	scene_player.queue_free()
	scene_player = null
	stage.queue_free()
	stage = null
	_busy = false
	_resume(beat)
	scene_done.emit(id)


func _freeze(focus: Node3D) -> void:
	_frozen.clear()
	var nodes: Array[Node] = [raid.get_node("Enemies"), raid.get_node("PlayerRig")]
	for child in raid.get_children():
		if child == self or child == stage or child.owner == raid or child.name in KEEP_RUNNING or child in nodes:
			continue
		# The raid's jobs (Node) and screens (CanvasLayer) added at run time; not the world's art.
		if child.get_class() in ["Node", "CanvasLayer"] and child.get_script() != null:
			nodes.append(child)
	for node in nodes:
		if node.process_mode != Node.PROCESS_MODE_DISABLED:
			_frozen.append([node, node.process_mode])
			node.process_mode = Node.PROCESS_MODE_DISABLED
	# A dying man finishes falling while everything else waits.
	_dying = null
	if focus is EnemyBase and not (focus as EnemyBase).is_alive():
		_dying = focus
		focus.process_mode = Node.PROCESS_MODE_ALWAYS


func _resume(beat: float) -> void:
	if is_instance_valid(_dying):
		_dying.process_mode = Node.PROCESS_MODE_INHERIT
	_dying = null
	var enemies := raid.get_node("Enemies")
	var held: Array = []
	for entry: Array in _frozen:
		if not is_instance_valid(entry[0]):
			continue
		if entry[0] == enemies and beat > 0.0:
			held = entry
			continue
		(entry[0] as Node).process_mode = entry[1]
	_frozen.clear()
	if held.is_empty():
		return
	await get_tree().create_timer(beat, false).timeout
	if is_instance_valid(held[0]) and not playing():
		(held[0] as Node).process_mode = held[1]
	elif is_instance_valid(held[0]):
		# Another scene began in the beat: it lets them go when it ends.
		_frozen.append(held)


func _section_of(enemy: Node3D) -> Node3D:
	for section: Node3D in raid.sections:
		if enemy in section.enemies:
			return section
	return null


## The stage for a scene in the raid: camera marks round the man (`focus`), facing the player,
## and the way into his section for the street. Marks are [eye, look, fov].
class Stage extends Node3D:
	var marks := {}

	func setup(focus: Node3D, section: Node3D, player: Node3D) -> void:
		var middle: Vector3 = section.global_position if section else Vector3.ZERO
		var at: Vector3 = focus.global_position if is_instance_valid(focus) else middle
		var you: Vector3 = player.global_position if is_instance_valid(player) else middle + Vector3(0, 0, 6)
		var front := Vector3(you.x - at.x, 0.0, you.z - at.z)
		if front.length() < 0.5:
			front = Vector3(middle.x - at.x, 0.0, middle.z - at.z)
		front = front.normalized() if front.length() > 0.01 else Vector3.BACK
		var side := front.cross(Vector3.UP).normalized()
		var up := Vector3.UP
		# The street: the section you came in by (its first link), or the yard itself.
		var street := middle
		if section and not (section.get("links") as Array).is_empty():
			var link: Vector2i = section.links[0]
			street = middle + Vector3(link.x, 0, link.y) * RaidGenerator.CELL
		var face := at + up * 1.45
		marks = {
			"over_a": [at + front * 13.0 + side * 2.0 + up * 10.0, at, 50.0], "over_b": [at + front * 6.0 + side * 1.0 + up * 4.0, at + up * 1.2, 50.0],
			"close_a": [at + front * 2.4 + side * 0.35 + up * 1.7, face, 40.0], "close_b": [at + front * 1.9 + side * 0.2 + up * 1.6, face, 40.0],
			"hands_a": [at + front * 1.5 + side * 0.7 + up * 1.25, at + up * 1.0, 35.0], "hands_b": [at + front * 1.3 + side * 0.45 + up * 1.15, at + up * 1.0, 35.0],
			"card_a": [at + front * 3.2 + up * 1.9, at + up * 1.5, 45.0], "card_b": [at + front * 2.7 + up * 1.8, at + up * 1.5, 45.0],
			"wide_a": [you + front * 4.5 + side * 1.5 + up * 4.2, at + up * 1.0, 55.0], "wide_b": [you + front * 3.5 + side * 1.0 + up * 3.4, at + up * 1.0, 55.0],
			"low_a": [at + side * 2.4 + front * 0.6 + up * 0.5, at + up * 0.4, 45.0], "low_b": [at + side * 1.9 + front * 0.5 + up * 0.45, at + up * 0.4, 45.0],
			"insert_a": [at + up * 2.4 + front * 0.7, at, 35.0], "insert_b": [at + up * 2.0 + front * 0.6 + side * 0.2, at, 35.0],
			"stair_a": [at + front * 14.0 + up * 1.6, at + up * 2.0, 55.0], "stair_b": [at + front * 7.0 + up * 1.8, at + up * 1.8, 55.0],
			"street_a": [street + Vector3(9, 8, 9), street, 55.0], "street_b": [street + Vector3(-9, 7, 9), street, 55.0],
		}

	func mark(name: StringName) -> Variant:
		return marks.get(String(name))

	## A shot's "look" (Codex's presets, scripts/fx/scene_looks.gd).
	func look(preset: String, camera: Camera3D) -> void:
		preload("res://scripts/fx/scene_looks.gd").apply(preset, camera, self)

	## A shot's prop ("actors" with a kind that isn't a person): Codex's, scripts/fx/scene_props.gd.
	func spawn(kind: String) -> Node3D:
		return preload("res://scripts/fx/scene_props.gd").make(kind)
