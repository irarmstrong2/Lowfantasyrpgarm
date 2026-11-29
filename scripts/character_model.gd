extends Node3D
## Wraps a KayKit character model for gameplay scripts:
## - chooses which built-in gear meshes show, and tints materials for the character's faction
## - drives an AnimationTree: directional locomotion (idle, walk, run, backpedal, strafes),
##   an upper-body shield guard layered over the legs, one-shot actions, and death
## - hit flash and telegraph glow via a shared overlay material
## Gameplay timing stays in the gameplay scripts; actions are time-scaled to fit their windows.

const LOOPING := ["Idle", "Walking_A", "Running_A", "Walking_Backwards", "Running_Strafe_Left", "Running_Strafe_Right",
	"Blocking", "2H_Melee_Idle", "Unarmed_Idle", "2H_Ranged_Aiming"]
## Clips whose root bone travels. The gameplay scripts move the body themselves, so the travel is
## taken out; otherwise the model drifts off its collision shape and snaps back as the clip ends.
const TRAVELLING := ["Dodge_Forward", "Dodge_Backward", "Dodge_Left", "Dodge_Right"]
const WARDROBE := preload("res://scripts/fx/character_wardrobe.gd")
const BRENNER_EQUIPMENT := preload("res://scripts/fx/brenner_equipment.gd")
const BRENNER_TROPHIES := preload("res://scripts/fx/brenner_trophies.gd")
const BRENNER_HEAD_DETAILS := preload("res://scripts/fx/brenner_head_details.gd")
const CREW_WEAPON_ART := preload("res://scripts/fx/crew_weapon_art.gd")
const MORROW_ART := preload("res://scripts/fx/morrow_art.gd")
const OFFICER_ART := preload("res://scripts/fx/officer_art.gd")
const DUELLIST_PAVISIER_ART := preload("res://scripts/fx/enemy_duellist_pavisier_art.gd")
const WARDEN_TALLOW_ART := preload("res://scripts/fx/enemy_warden_tallow_art.gd")
## Bones the guard layer takes over; the hips and legs keep walking underneath.
const UPPER_BODY := ["spine", "chest", "head", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "handslot.l",
	"upperarm.r", "lowerarm.r", "wrist.r", "hand.r", "handslot.r"]

@export var model: PackedScene
## Names of gear meshes on the hand slots to keep visible; every other hand-slot mesh is hidden.
@export var gear: PackedStringArray = []
## Any other meshes to hide (helmets, capes).
@export var hidden_parts: PackedStringArray = []
## Multiplied into every material's albedo: the faction colour.
@export var tint := Color(1, 1, 1)
## Optional identity for art previews; the player and soldiers are recognized automatically.
@export var costume: StringName = &""
## Ground speed that maps to the full run animation.
@export var run_speed := 5.5
@export var idle_animation := "Idle"
@export var death_animation := "Death_A"
## How fast the shield comes up and goes down (share of the full pose per second).
@export var guard_speed := 10.0

var _tree: AnimationTree
var _action: AnimationNodeAnimation
var _player: AnimationPlayer
var _skeleton_path := "Rig/Skeleton3D"
var _overlay := StandardMaterial3D.new()
var _overlay_tween: Tween
var _guard := 0.0
var _guard_target := 0.0
var _instance: Node
var _wardrobe_look: StringName = &""
var _wardrobe_surfaces: Array[Dictionary] = []
var _wardrobe_tiers := Vector2i(-1, -1) # armour, weapon
var _wardrobe_armour_id: StringName = &""


func _ready() -> void:
	_build()


## Swaps in another character after _ready (a different crew member): frees the current model
## and its AnimationTree, then builds the new one in their place.
func rebuild(scene: PackedScene, new_gear: PackedStringArray, new_hidden: PackedStringArray, new_tint: Color) -> void:
	model = scene
	gear = new_gear
	hidden_parts = new_hidden
	tint = new_tint
	if is_instance_valid(_instance):
		# The AnimationTree lives inside the instance and goes with it.
		remove_child(_instance)
		_instance.queue_free()
	_build()
	_tree.set("parameters/guard/blend_amount", _guard)


func _build() -> void:
	var instance := model.instantiate()
	add_child(instance)
	_instance = instance
	# A named officer may carry his own weapon (DistrictData "officer_signature" "weapon", "idle").
	var bearer := get_parent()
	while bearer and not bearer is CharacterBody3D:
		bearer = bearer.get_parent()
	if bearer and bearer.get("signature") is Dictionary and bearer.signature.has("weapon"):
		gear = PackedStringArray(bearer.signature.weapon)
		idle_animation = bearer.signature.get("idle", idle_animation)
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.albedo_color = Color(1, 0.15, 0.05, 0)
	var materials := {}
	_wardrobe_look = WARDROBE.identify(self) if WARDROBE.enabled else &""
	_wardrobe_surfaces.clear()
	_wardrobe_tiers = _equipped_tiers() if _wardrobe_look == &"brenner" else Vector2i.ZERO
	_wardrobe_armour_id = _equipped_armour_id() if _wardrobe_look == &"brenner" else &""
	if _wardrobe_look == &"brenner":
		var items := get_node_or_null("/root/Items")
		if items and not items.is_connected("changed", _refresh_wardrobe):
			items.connect("changed", _refresh_wardrobe)
		_shape_brenner_shoulders()
	for mesh: MeshInstance3D in instance.find_children("*", "MeshInstance3D", true, false):
		var slot := String(mesh.get_parent().name)
		if slot.begins_with("handslot"):
			mesh.visible = mesh.name in gear
		if mesh.name in hidden_parts:
			mesh.visible = false
		# Brenner keeps the kit's original face shape, expression and anatomy.
		mesh.material_overlay = _overlay
		for i in mesh.get_surface_override_material_count():
			var source := mesh.get_active_material(i)
			var dressed: Material = WARDROBE.material(source, mesh, model.resource_path, _wardrobe_look, _wardrobe_tiers.x, _wardrobe_tiers.y)
			if dressed:
				_wardrobe_surfaces.append({"mesh": mesh, "surface": i, "source": source})
				mesh.set_surface_override_material(i, dressed)
				continue
			if not materials.has(source):
				var copy: BaseMaterial3D = source.duplicate()
				copy.albedo_color = copy.albedo_color * (Color.WHITE if _wardrobe_look == &"brenner" and String(mesh.name).ends_with("_Head") else tint)
				copy.roughness = maxf(copy.roughness, 0.85)
				# A rim of light round the edges, so figures read against the night.
				copy.rim_enabled = true
				copy.rim = 0.5
				copy.rim_tint = 0.35
				materials[source] = copy
			mesh.set_surface_override_material(i, materials[source])
	if _wardrobe_look == &"brenner":
		BRENNER_HEAD_DETAILS.apply(instance.find_child("Knight_Head", true, false) as MeshInstance3D)
	_configure_brenner_gear()
	if _wardrobe_look == &"brenner":
		BRENNER_EQUIPMENT.apply(_instance, _wardrobe_tiers.x, _wardrobe_armour_id, _overlay)
	var owner_node := get_parent()
	while owner_node and not owner_node is CharacterBody3D:
		owner_node = owner_node.get_parent()
	if owner_node and owner_node.get("hunter") == true:
		var campaign := get_node_or_null("/root/Campaign")
		MORROW_ART.apply(self, campaign.hunter_marks() if campaign else 0)
		idle_animation = "Idle"
	elif owner_node and owner_node.get_script() and owner_node.get_script().resource_path.ends_with("/officer.gd"):
		OFFICER_ART.apply(self, owner_node, StringName(owner_node.signature.get("district", &"")))
	if owner_node and owner_node.get_script():
		var enemy_kind := StringName(owner_node.get_script().resource_path.get_file().get_basename())
		if enemy_kind in [&"duellist", &"pavisier"]:
			DUELLIST_PAVISIER_ART.apply(self, enemy_kind)
		elif enemy_kind in [&"warden", &"tallow_lad"]:
			WARDEN_TALLOW_ART.apply(self, owner_node, enemy_kind)
		load("res://scripts/fx/quays_enemy_art.gd").apply(self, owner_node, enemy_kind)
	var current_crew: String = str(owner_node.get("crew_id")) if owner_node else ""
	var ancestor := get_parent()
	var in_memory := false
	while ancestor:
		if ancestor.get("is_memory") == true:
			in_memory = true
			break
		ancestor = ancestor.get_parent()
	if current_crew in ["brenner", "nell", "oddo", "ravel"] and not in_memory:
		var weapon_art := CREW_WEAPON_ART.new()
		weapon_art.wrapper = self
		weapon_art.crew_id = current_crew
		instance.add_child(weapon_art)
	_player = instance.find_child("AnimationPlayer", true, false)
	var skeleton := instance.find_child("Skeleton3D", true, false)
	if skeleton:
		_skeleton_path = String(instance.get_path_to(skeleton))
	_build_tree()
	# Hub players use the default crew without calling Player.set_crew(). Capture this
	# instance so a same-frame switch to another crew member cannot dress their rig.
	if current_crew == "brenner" and not in_memory:
		_dress_initial_trophies.call_deferred(instance)


func _dress_initial_trophies(built_instance: Node) -> void:
	if built_instance != _instance or not is_instance_valid(built_instance):
		return
	var actor := get_parent()
	while actor and not actor is CharacterBody3D:
		if actor.get("is_memory") == true:
			return
		actor = actor.get_parent()
	if actor == null or actor.get("crew_id") != "brenner":
		return
	var ancestor := actor.get_parent()
	while ancestor:
		if ancestor.get("is_memory") == true:
			return
		ancestor = ancestor.get_parent()
	var campaign := get_node_or_null("/root/Campaign")
	if campaign:
		BRENNER_TROPHIES.dress(self, campaign.trophies())


## Changes only the appearance when the equipped pieces change; never rebuild the rig mid-action.
func _equipped_tiers() -> Vector2i:
	var items := get_node_or_null("/root/Items")
	if items == null:
		return Vector2i.ZERO
	var worn: Dictionary = items.wearing("brenner")
	# Armour: the stage his look has reached (a Named piece keeps it; Items.armour_stage).
	return Vector2i(items.armour_stage("brenner"), WARDROBE.visual_tier(worn.get("weapon", {})))


func _equipped_armour_id() -> StringName:
	var items := get_node_or_null("/root/Items")
	if items == null:
		return &""
	return StringName(items.wearing("brenner").get("armour", {}).get("id", &""))


func _shape_brenner_shoulders() -> void:
	var skeleton := _instance.find_child("Skeleton3D", true, false) as Skeleton3D
	for name in ["Knight_ArmLeft", "Knight_ArmRight"]:
		var arm := _instance.find_child(name, true, false) as MeshInstance3D
		if arm:
			WARDROBE.shape_shoulder(arm, skeleton, 0 if _wardrobe_armour_id == &"leathers" else _wardrobe_tiers.x)


## Reuse the Knight's sword, shields and cape. These are appearances, not extra gear slots.
func _configure_brenner_gear() -> void:
	if _wardrobe_look != &"brenner" or not is_instance_valid(_instance):
		return
	var sword := _instance.find_child("1H_Sword", true, false) as MeshInstance3D
	if sword:
		var sword_scale: float = WARDROBE.SWORD_SCALE[_wardrobe_tiers.y]
		sword.scale = Vector3(sword_scale, sword_scale, 1.0)
		BRENNER_EQUIPMENT.blade(sword, _wardrobe_tiers.y)
	var round := _instance.find_child("Round_Shield", true, false) as MeshInstance3D
	var badge := _instance.find_child("Badge_Shield", true, false) as MeshInstance3D
	if round and badge and "Round_Shield" in gear:
		var light_armour := _wardrobe_armour_id == &"leathers"
		var shield_scale: float = 1.0 if light_armour else WARDROBE.SHIELD_SCALE[_wardrobe_tiers.x]
		round.scale = Vector3.ONE * shield_scale
		badge.scale = Vector3.ONE * shield_scale
		round.visible = (light_armour or _wardrobe_tiers.x < 2) and "Round_Shield" not in hidden_parts
		badge.visible = not light_armour and _wardrobe_tiers.x >= 2 and "Badge_Shield" not in hidden_parts
	var cape := _instance.find_child("Knight_Cape", true, false) as MeshInstance3D
	if cape and "Knight_Cape" not in hidden_parts:
		cape.visible = _wardrobe_tiers.x >= 1 and _wardrobe_armour_id != &"leathers"
		cape.scale = WARDROBE.CAPE_SCALE[_wardrobe_tiers.x]
		BRENNER_EQUIPMENT.mantle(cape, _wardrobe_tiers.x)


func _refresh_wardrobe() -> void:
	if _wardrobe_look != &"brenner" or not WARDROBE.enabled or not is_instance_valid(_instance):
		return
	var tiers := _equipped_tiers()
	var armour_id := _equipped_armour_id()
	if tiers == _wardrobe_tiers and armour_id == _wardrobe_armour_id:
		return
	var armour_changed := tiers.x != _wardrobe_tiers.x or armour_id != _wardrobe_armour_id
	_wardrobe_tiers = tiers
	_wardrobe_armour_id = armour_id
	if armour_changed:
		_shape_brenner_shoulders()
	for entry: Dictionary in _wardrobe_surfaces:
		var mesh: MeshInstance3D = entry.mesh
		if is_instance_valid(mesh):
			var dressed: Material = WARDROBE.material(entry.source, mesh, model.resource_path, _wardrobe_look, tiers.x, tiers.y)
			mesh.set_surface_override_material(entry.surface, dressed)
	_configure_brenner_gear()
	if armour_changed:
		BRENNER_EQUIPMENT.apply(_instance, tiers.x, armour_id, _overlay)
		var campaign := get_node_or_null("/root/Campaign")
		if campaign and get_tree().current_scene and get_tree().current_scene.get("is_memory") != true:
			BRENNER_TROPHIES.dress.call_deferred(self, campaign.trophies())


func _process(delta: float) -> void:
	if _guard != _guard_target:
		_guard = move_toward(_guard, _guard_target, guard_speed * delta)
		_tree.set("parameters/guard/blend_amount", _guard)


## Ground velocity in the body's own frame, in run-speed units: x is rightward, y is forward.
## Blends idle, walk, run, backpedal and the two strafes; past 1 (a sprint) the run cycle quickens.
func set_move_vector(local: Vector2) -> void:
	var length := local.length()
	_tree.set("parameters/loco/blend_position", local / maxf(length, 1.0))
	_tree.set("parameters/loco_rate/scale", 1.0 + maxf(length - 1.0, 0.0) * 0.6)


## Horizontal speed in m/s, straight ahead; blends idle → walk → run.
func set_move_speed(speed: float) -> void:
	set_move_vector(Vector2(0.0, clampf(speed / run_speed, 0.0, 1.0)))


## Raises or lowers the shield: an upper-body pose over whatever the legs are doing.
func set_guard(up: bool) -> void:
	_guard_target = 1.0 if up else 0.0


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


## Name of the one-shot animation most recently started.
func current_action() -> String:
	return String(_action.animation)


func stop_action() -> void:
	_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func die() -> void:
	stop_action()
	_tree.set("parameters/state/transition_request", "dead")
	set_glow(0.0)
	_guard_target = 0.0
	_guard = 0.0
	_tree.set("parameters/guard/blend_amount", 0.0)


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
	for animation_name in TRAVELLING:
		_keep_root_in_place(_player.get_animation(animation_name))

	# Locomotion in the body's frame: forward is +y, right is +x.
	var loco := AnimationNodeBlendSpace2D.new()
	loco.add_blend_point(_clip(idle_animation), Vector2.ZERO, -1, &"idle")
	loco.add_blend_point(_clip("Walking_A"), Vector2(0.0, 0.4), -1, &"walk")
	loco.add_blend_point(_clip("Running_A"), Vector2(0.0, 1.0), -1, &"run")
	loco.add_blend_point(_clip("Walking_Backwards"), Vector2(0.0, -0.7), -1, &"back")
	loco.add_blend_point(_clip("Running_Strafe_Left"), Vector2(-1.0, 0.0), -1, &"strafe_left")
	loco.add_blend_point(_clip("Running_Strafe_Right"), Vector2(1.0, 0.0), -1, &"strafe_right")
	var loco_rate := AnimationNodeTimeScale.new()

	# The guard: the shield pose blended over the upper body only.
	var guard := AnimationNodeBlend2.new()
	guard.filter_enabled = true
	for bone in UPPER_BODY:
		guard.set_filter_path(NodePath("%s:%s" % [_skeleton_path, bone]), true)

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
	root.add_node("loco_rate", loco_rate)
	root.add_node("guard_pose", _clip("Blocking"))
	root.add_node("guard", guard)
	root.add_node("action", _action)
	root.add_node("speed", speed)
	root.add_node("shot", shot)
	root.add_node("death", _clip(death_animation))
	root.add_node("state", state)
	root.connect_node("loco_rate", 0, "loco")
	root.connect_node("guard", 0, "loco_rate")
	root.connect_node("guard", 1, "guard_pose")
	root.connect_node("speed", 0, "action")
	root.connect_node("shot", 0, "guard")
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


## Flattens a clip's root-bone travel on the ground (keeping any bob). Every instance of a model
## shares its animations, so this runs once per clip and is harmless to repeat.
func _keep_root_in_place(animation: Animation) -> void:
	if animation == null:
		return
	var track := animation.find_track(NodePath("%s:root" % _skeleton_path), Animation.TYPE_POSITION_3D)
	if track < 0:
		return
	for key in animation.track_get_key_count(track):
		var at: Vector3 = animation.track_get_key_value(track, key)
		animation.track_set_key_value(track, key, Vector3(0.0, at.y, 0.0))


func _clip(animation_name: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = animation_name
	return node
