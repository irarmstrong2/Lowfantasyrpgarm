extends Node3D
## Wraps a KayKit character model for gameplay scripts:
## - chooses which built-in gear meshes show, and tints materials for the character's faction
## - drives an AnimationTree: idle/walk/run blended by speed, one-shot actions, and death
## - hit flash and telegraph glow via a shared overlay material
## Gameplay timing stays in the gameplay scripts; actions are time-scaled to fit their windows.

const LOOPING := ["Idle", "Walking_A", "Running_A", "Blocking", "2H_Melee_Idle", "Unarmed_Idle", "2H_Ranged_Aiming"]

@export var model: PackedScene
## Names of gear meshes on the hand slots to keep visible; every other hand-slot mesh is hidden.
@export var gear: PackedStringArray = []
## Any other meshes to hide (helmets, capes).
@export var hidden_parts: PackedStringArray = []
## Multiplied into every material's albedo: the faction colour.
@export var tint := Color(1, 1, 1)
## Ground speed that maps to the full run animation.
@export var run_speed := 5.5
@export var idle_animation := "Idle"
@export var death_animation := "Death_A"

var _tree: AnimationTree
var _action: AnimationNodeAnimation
var _player: AnimationPlayer
var _overlay := StandardMaterial3D.new()
var _overlay_tween: Tween


func _ready() -> void:
	var instance := model.instantiate()
	add_child(instance)
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.albedo_color = Color(1, 0.15, 0.05, 0)
	var materials := {}
	for mesh: MeshInstance3D in instance.find_children("*", "MeshInstance3D", true, false):
		var slot := String(mesh.get_parent().name)
		if slot.begins_with("handslot"):
			mesh.visible = mesh.name in gear
		if mesh.name in hidden_parts:
			mesh.visible = false
		mesh.material_overlay = _overlay
		for i in mesh.get_surface_override_material_count():
			var source := mesh.get_active_material(i)
			if not materials.has(source):
				var copy: BaseMaterial3D = source.duplicate()
				copy.albedo_color = copy.albedo_color * tint
				copy.roughness = maxf(copy.roughness, 0.85)
				materials[source] = copy
			mesh.set_surface_override_material(i, materials[source])
	_player = instance.find_child("AnimationPlayer", true, false)
	_build_tree()


## Horizontal speed in m/s; blends idle → walk → run.
func set_move_speed(speed: float) -> void:
	_tree.set("parameters/loco/blend_position", clampf(speed / run_speed, 0.0, 1.0))


## Plays a one-shot animation over `duration` seconds (its natural length if <= 0).
func play_action(animation_name: String, duration := -1.0) -> void:
	var animation := _player.get_animation(animation_name)
	if animation == null:
		push_warning("Missing animation %s" % animation_name)
		return
	_action.animation = animation_name
	var scale := animation.length / duration if duration > 0.0 else 1.0
	_tree.set("parameters/speed/scale", scale)
	_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func stop_action() -> void:
	_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func die() -> void:
	stop_action()
	_tree.set("parameters/state/transition_request", "dead")
	set_glow(0.0)


func revive() -> void:
	_tree.set("parameters/state/transition_request", "alive")


## Brief red flash when struck.
func flash() -> void:
	if _overlay_tween:
		_overlay_tween.kill()
	_overlay.albedo_color = Color(1, 0.12, 0.05, 0.3)
	_overlay_tween = create_tween()
	_overlay_tween.tween_property(_overlay, "albedo_color:a", 0.0, 0.2)


## Steady glow (0..1) used to telegraph an attack.
func set_glow(amount: float) -> void:
	if _overlay_tween and _overlay_tween.is_running():
		return
	_overlay.albedo_color = Color(1, 0.35, 0.05, amount * 0.28)


func _build_tree() -> void:
	for animation_name in LOOPING:
		var animation := _player.get_animation(animation_name)
		if animation:
			animation.loop_mode = Animation.LOOP_LINEAR

	var loco := AnimationNodeBlendSpace1D.new()
	loco.add_blend_point(_clip(idle_animation), 0.0, -1, &"idle")
	loco.add_blend_point(_clip("Walking_A"), 0.4, -1, &"walk")
	loco.add_blend_point(_clip("Running_A"), 1.0, -1, &"run")

	_action = _clip(idle_animation)
	var speed := AnimationNodeTimeScale.new()
	var shot := AnimationNodeOneShot.new()
	shot.fadein_time = 0.06
	shot.fadeout_time = 0.15
	var state := AnimationNodeTransition.new()
	state.xfade_time = 0.12
	state.add_input("alive")
	state.add_input("dead")

	var root := AnimationNodeBlendTree.new()
	root.add_node("loco", loco)
	root.add_node("action", _action)
	root.add_node("speed", speed)
	root.add_node("shot", shot)
	root.add_node("death", _clip(death_animation))
	root.add_node("state", state)
	root.connect_node("speed", 0, "action")
	root.connect_node("shot", 0, "loco")
	root.connect_node("shot", 1, "speed")
	root.connect_node("state", 0, "shot")
	root.connect_node("state", 1, "death")
	root.connect_node("output", 0, "state")

	_tree = AnimationTree.new()
	_tree.tree_root = root
	_player.get_parent().add_child(_tree)
	_tree.anim_player = _tree.get_path_to(_player)
	_tree.active = true
	# A Transition built in code starts on no input and outputs nothing until asked.
	_tree.set("parameters/state/transition_request", "alive")


func _clip(animation_name: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = animation_name
	return node
