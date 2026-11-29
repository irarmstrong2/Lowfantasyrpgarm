class_name ScenePlayer
extends Node
## Plays a story scene: a list of shots (SceneData.SCENES) on a stage (a Node3D that builds the
## places and answers `mark(name)`; see scripts/cutscene/opening_stage.gd). While it plays:
## letterbox bars, the HUD hidden, words at the bottom in the game's serif, and "Hold to skip"
## (Esc, or Start on a pad, held for a second). Emits `finished(skipped)` at the end and adds
## the scene to the campaign's "scenes_seen" (for the journal's Scenes list).
##
## A shot is a Dictionary; every key but "t" is optional:
##   "t": seconds the shot lasts.
##   "words": the line at the bottom; "speaker": a name over it, in small caps.
##   "card": {"name", "desc"}: a name card at the bottom instead (a name, an ochre rule, a line).
##   "black": the screen is black (the words sit in the middle); "big": one word fills the screen.
##   "camera": {"from": mark, "to": mark} or {"path": [marks]}, "ease": linear|in|out|in_out,
##       "shake": handheld sway in metres. A camera mark is [eye, look] or [eye, look, fov]. A shot
##       without one holds the last shot's camera; a shot with one cuts to it.
##   "fade_in" / "fade_out": seconds from / to black at the shot's start / end.
##   "look": a look preset the stage applies (stage.look(name, camera): grade, fog, light, post).
##   "dof": the camera's depth of field and exposure ({"far", "far_transition", "near",
##       "near_transition", "amount", "exposure"}, or {"off": true}); kept until a shot changes it.
##   "light": a preset the stage knows (stage.light(name)), e.g. "night", "day".
##   "music": a Music mood (&"title", ...) or "off" (fades out); "ambience": loop ids for Music.
##   "sound": "bell" (a far bell) or an Sfx cue, at the shot's start.
##   "cues": [{"at": seconds, "sound": ..., "shake": metres}] later in the shot.
##   "actors": [{"id", "kind", "at", "face" (mark) or "yaw", "idle", "anim", "walk_to", "seconds",
##       "speed", "time" (when in the shot), "swing" (radians, for doors), "torch", "shade",
##       "hide"}]. A new id spawns its kind (ACTORS below, else stage.spawn(kind)); a known id
##       is the same actor again. Marks are names the stage answers, or a Vector3 as is.

signal shot_started(index: int)
signal finished(skipped: bool)

const SEEN_FLAG := "scenes_seen"
const SKIP_HOLD := 1.0
const BAR_HEIGHT := 84.0
const WORDS_FADE := 0.5
const MODEL := preload("res://scripts/character_model.gd")
const MODEL_SCALE := 0.75
const KNIGHT := "res://assets/characters/Knight.glb"
const BELL := "res://assets/audio/impact/impactBell_heavy_000.ogg"
## Existing models and how they're worn (the same as the game's own people).
const ACTORS := {
	"guard": {"model": KNIGHT, "gear": ["1H_Sword", "Round_Shield"], "hidden": ["Knight_Cape"], "tint": Color(0.75, 0.98, 0.95)},
	"varn": {"model": KNIGHT, "gear": ["1H_Sword", "Rectangle_Shield"], "hidden": ["Knight_Cape"], "tint": Color(1.05, 0.85, 0.55)},
	"brenner": {"model": KNIGHT, "gear": [], "hidden": ["Knight_Helmet"], "tint": Color(0.82, 0.95, 0.95), "costume": &"brenner"},
	"hooded": {"model": "res://assets/characters/Rogue_Hooded.glb", "gear": [], "hidden": ["Rogue_Cape"], "tint": Color(0.4, 0.4, 0.42)},
	# Jessen: the clerk's robe for now (Codex dresses her later).
	"jessen": {"model": "res://assets/costumes/clerk/Mage.tscn", "gear": [], "hidden": ["Mage_Hat"], "tint": Color(0.5, 0.5, 0.56)},
	"clerk": {"model": "res://assets/costumes/clerk/Mage.tscn", "gear": ["Spellbook"], "hidden": ["Mage_Hat", "Mage_Cape"], "tint": Color(0.62, 0.62, 0.66)},
	"docker": {"model": "res://assets/characters/Barbarian.glb", "gear": [], "hidden": ["Barbarian_Hat", "Barbarian_Cape"], "tint": Color(0.65, 0.6, 0.52)},
	"townsman": {"model": "res://assets/characters/Rogue.glb", "gear": [], "hidden": ["Rogue_Cape"], "tint": Color(0.62, 0.61, 0.57)},
	"townswoman": {"model": "res://assets/characters/Rogue_Hooded.glb", "gear": [], "hidden": ["Rogue_Cape"], "tint": Color(0.57, 0.59, 0.55)},
}

var scene := {}
var stage: Node3D
var camera: Camera3D
var index := -1
## Seconds into the current shot, and into the whole scene.
var time := 0.0
var elapsed := 0.0
var playing := false
var skipped := false
## Seconds the skip button has been held.
var skip_held := 0.0
## Off: nothing moves until advance() is called (tests fast-forward this way).
var auto_process := true
var actors := {}
## Tests: players made while this is on wait for advance() instead of running on their own.
static var manual_time := false
## Whose screen layers hide while it plays (the current scene when unset); a scene in a raid
## names the raid.
var hud_root: Node

var _shot := {}
var _cues: Array = []
var _pending: Array = []
var _walks: Array = []
var _swings: Array = []
var _cam_marks: Array = []
var _cam_ease := -2.0
var _cam_shake := 0.0
var _shake_kick := 0.0
var _hidden_layers: Array[CanvasLayer] = []
var _old_camera: Camera3D
var _layer: CanvasLayer
var _black: ColorRect
var _bars: Array[ColorRect] = []
var _words_box: VBoxContainer
var _speaker: Label
var _words: Label
var _middle: Label
var _big: Label
var _card: VBoxContainer
var _card_name: Label
var _card_desc: Label
var _hint: Control
var _hint_fill: ColorRect
var _bell: AudioStreamPlayer


# --- Campaign record ------------------------------------------------------------

## Scene ids seen in this campaign, oldest first (Campaign.flags, so it saves with the game).
static func seen() -> Array:
	var campaign := _campaign()
	return (campaign.flags.get(SEEN_FLAG, []) as Array).duplicate() if campaign else []


static func mark_seen(id: StringName) -> void:
	var campaign := _campaign()
	if campaign == null:
		return
	var list: Array = campaign.flags.get(SEEN_FLAG, [])
	if not list.has(String(id)):
		list.append(String(id))
	campaign.flags[SEEN_FLAG] = list


## Autoloads by path: tests compile this before the autoloads exist.
func _autoload(id: String) -> Node:
	return get_node("/root/" + id)


static func _campaign() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Campaign") if tree else null


# --- Playing --------------------------------------------------------------------

func play(scene_data: Dictionary, on_stage: Node3D) -> void:
	scene = scene_data
	stage = on_stage
	_build_ui()
	_hide_hud()
	_old_camera = get_viewport().get_camera_3d()
	camera = Camera3D.new()
	camera.name = "SceneCamera"
	camera.fov = 50.0
	camera.far = 900.0
	stage.add_child(camera)
	camera.make_current()
	playing = true
	auto_process = auto_process and not manual_time
	_start_shot(0)


func shots() -> Array:
	return scene.get("shots", [])


## Seconds the whole scene lasts.
func length() -> float:
	var total := 0.0
	for shot: Dictionary in shots():
		total += float(shot.t)
	return total


## The words on screen now, with the speaker's name first ("Jessen: ...") when there is one.
func shown_words() -> String:
	if _big.visible:
		return _big.text
	if _middle.visible:
		return _middle.text
	if _card.visible:
		return _card_name.text
	if not _words_box.visible:
		return ""
	return (_speaker.text + ": " if _speaker.visible else "") + _words.text


func skip_fraction() -> float:
	return clampf(skip_held / SKIP_HOLD, 0.0, 1.0)


func _process(delta: float) -> void:
	if playing and auto_process:
		advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	# Esc and Start belong to the scene while it plays (not the pause screen), and so do the
	# journal, the pack and the map keys: the skip is read from Input, not from events.
	if playing and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton
			or event.is_action("ui_cancel") or (InputMap.has_action("pause") and event.is_action("pause"))):
		get_viewport().set_input_as_handled()


func advance(delta: float) -> void:
	if not playing:
		return
	var held := Input.is_action_pressed("ui_cancel") or (InputMap.has_action("pause") and Input.is_action_pressed("pause"))
	skip_held = skip_held + delta if held else 0.0
	_hint_fill.size.x = 120.0 * skip_fraction()
	_hint.modulate.a = 1.0 if held else 0.55
	if skip_held >= SKIP_HOLD:
		skipped = true
		_finish()
		return
	time += delta
	elapsed += delta
	while playing and time >= float(_shot.t):
		time -= float(_shot.t)
		if index + 1 >= shots().size():
			_finish()
			return
		_start_shot(index + 1)
	_update()


func _start_shot(i: int) -> void:
	index = i
	_shot = shots()[i]
	var shot := _shot
	if shot.has("light") and stage.has_method("light"):
		stage.light(shot.light)
	if shot.has("music"):
		if String(shot.music) == "off":
			_autoload("Music").fade_out(2.0)
		else:
			_autoload("Music").play(StringName(shot.music))
	if shot.has("ambience"):
		_autoload("Music").ambience(shot.ambience)
	if shot.has("sound"):
		_sound(shot.sound)
	# The look (Codex's): a named preset the stage applies (grade, fog, light, post), and the
	# scene camera's depth of field and exposure.
	if shot.has("look") and stage.has_method("look"):
		stage.look(String(shot.look), camera)
	if shot.has("dof"):
		_apply_dof(shot.dof)
	if shot.has("camera"):
		var spec: Dictionary = shot.camera
		_cam_marks.clear()
		for m in spec.get("path", [spec.get("from"), spec.get("to", spec.get("from"))]):
			_cam_marks.append(_camera_mark(m))
		_cam_ease = {"linear": 1.0, "in": 2.0, "out": 0.5, "in_out": -2.0}.get(spec.get("ease", "in_out"), -2.0)
		_cam_shake = float(spec.get("shake", 0.0))
	_cues = shot.get("cues", []).duplicate()
	_pending = shot.get("actors", []).duplicate()
	_show_words(shot)
	shot_started.emit(i)
	_update()


func _update() -> void:
	# Actors whose time has come.
	for spec: Dictionary in _pending.duplicate():
		if time >= float(spec.get("time", 0.0)):
			_pending.erase(spec)
			_actor(spec)
	for cue: Dictionary in _cues.duplicate():
		if time >= float(cue.get("at", 0.0)):
			_cues.erase(cue)
			if cue.has("sound"):
				_sound(cue.sound)
			_shake_kick = maxf(_shake_kick, float(cue.get("shake", 0.0)))
	var length_now := float(_shot.t)
	# Walks and swings, as fractions of their time (so a fast-forward lands them exactly).
	for walk: Dictionary in _walks.duplicate():
		var u := clampf((elapsed - walk.start) / walk.seconds, 0.0, 1.0)
		var node: Node3D = walk.node
		if not is_instance_valid(node):
			_walks.erase(walk)
			continue
		node.global_position = (walk.from as Vector3).lerp(walk.to, u)
		if u >= 1.0:
			_walks.erase(walk)
			if node.has_method("set_move_speed"):
				node.set_move_speed(0.0)
	for swing: Dictionary in _swings.duplicate():
		var u := clampf((elapsed - swing.start) / swing.seconds, 0.0, 1.0)
		if is_instance_valid(swing.node):
			(swing.node as Node3D).rotation.y = lerpf(swing.from, swing.to, ease(u, -2.0))
		if u >= 1.0:
			_swings.erase(swing)
	# The camera.
	if not _cam_marks.is_empty():
		var u := ease(clampf(time / length_now, 0.0, 1.0), _cam_ease)
		var eye: Vector3
		var look: Vector3
		var fov := 50.0
		if _cam_marks.size() == 1:
			eye = _cam_marks[0][0]
			look = _cam_marks[0][1]
			fov = _cam_marks[0][2]
		else:
			var f := u * (_cam_marks.size() - 1)
			var k := mini(int(f), _cam_marks.size() - 2)
			var w := f - k
			eye = (_cam_marks[k][0] as Vector3).lerp(_cam_marks[k + 1][0], w)
			look = (_cam_marks[k][1] as Vector3).lerp(_cam_marks[k + 1][1], w)
			fov = lerpf(_cam_marks[k][2], _cam_marks[k + 1][2], w)
		var sway := _cam_shake + _shake_kick
		if sway > 0.0:
			eye += Vector3(sin(elapsed * 2.3) + 0.5 * sin(elapsed * 5.1), sin(elapsed * 1.7 + 1.0) + 0.4 * sin(elapsed * 6.3), 0.0) * sway
		_shake_kick = move_toward(_shake_kick, 0.0, 0.02)
		camera.fov = fov
		camera.global_position = eye
		if not eye.is_equal_approx(look):
			camera.look_at(look, Vector3.UP if absf((look - eye).normalized().y) < 0.99 else Vector3.FORWARD)
	# Black: whole shots, and fades at a shot's ends.
	var dark := 0.0
	if _shot.get("black", false):
		dark = 1.0
	else:
		var fade_in := float(_shot.get("fade_in", 0.0))
		var fade_out := float(_shot.get("fade_out", 0.0))
		if fade_in > 0.0 and time < fade_in:
			dark = 1.0 - time / fade_in
		if fade_out > 0.0 and time > length_now - fade_out:
			dark = maxf(dark, (time - (length_now - fade_out)) / fade_out)
	_black.color.a = clampf(dark, 0.0, 1.0)
	var shown := clampf(minf(time / WORDS_FADE, (length_now - time) / WORDS_FADE), 0.0, 1.0)
	for label: Control in [_words_box, _middle, _card]:
		label.modulate.a = shown
	_big.modulate.a = clampf(time / WORDS_FADE, 0.0, 1.0)


func _finish() -> void:
	if not playing:
		return
	playing = false
	_pending.clear()
	mark_seen(StringName(scene.get("id", "")))
	for item in _hidden_layers:
		if is_instance_valid(item):
			item.visible = true
	if is_instance_valid(_old_camera):
		_old_camera.make_current()
	if _layer:
		_layer.hide()
	finished.emit(skipped)


# --- Shots' parts -----------------------------------------------------------------

## A shot's "dof": {"far": metres, "far_transition", "near", "near_transition", "amount", "exposure"};
## "off": true clears it. Kept from shot to shot until another shot sets it.
func _apply_dof(spec: Dictionary) -> void:
	if spec.get("off", false):
		camera.attributes = null
		return
	var attributes := camera.attributes as CameraAttributesPractical
	if attributes == null:
		attributes = CameraAttributesPractical.new()
		camera.attributes = attributes
	attributes.dof_blur_far_enabled = spec.has("far")
	attributes.dof_blur_far_distance = float(spec.get("far", 40.0))
	attributes.dof_blur_far_transition = float(spec.get("far_transition", 8.0))
	attributes.dof_blur_near_enabled = spec.has("near")
	attributes.dof_blur_near_distance = float(spec.get("near", 1.0))
	attributes.dof_blur_near_transition = float(spec.get("near_transition", 0.5))
	attributes.dof_blur_amount = float(spec.get("amount", 0.1))
	attributes.exposure_multiplier = float(spec.get("exposure", 1.0))

func _point(m: Variant) -> Vector3:
	if m is Vector3:
		return m
	var got: Variant = stage.mark(StringName(m)) if stage.has_method("mark") else null
	if got is Array:
		return got[0]
	return got if got is Vector3 else Vector3.ZERO


func _camera_mark(m: Variant) -> Array:
	var got: Variant = m if m is Array else (stage.mark(StringName(m)) if stage.has_method("mark") else null)
	if not got is Array or got.size() < 2:
		push_warning("Scene camera mark %s is missing" % str(m))
		return [Vector3(0, 10, 10), Vector3.ZERO, 50.0]
	return [got[0], got[1], float(got[2]) if got.size() > 2 else 50.0]


func _actor(spec: Dictionary) -> void:
	var id := String(spec.get("id", spec.get("kind", "")))
	var node: Node3D = actors.get(id)
	if node == null or not is_instance_valid(node):
		node = _make_actor(String(spec.get("kind", "")), spec)
		if node == null:
			return
		node.name = id.to_pascal_case()
		actors[id] = node
		stage.add_child(node)
	if spec.has("at"):
		node.global_position = _point(spec.at)
	if spec.has("yaw"):
		node.rotation.y = float(spec.yaw)
	if spec.has("face"):
		var to := _point(spec.face) - node.global_position
		if Vector2(to.x, to.z).length() > 0.01:
			node.rotation.y = atan2(to.x, to.z)
	if spec.get("hide", false):
		node.hide()
	else:
		node.show()
	if spec.has("anim") and node.has_method("play_action"):
		node.play_action(String(spec.anim), float(spec.get("anim_seconds", -1.0)))
	if spec.has("swing"):
		_swings.append({"node": node, "from": node.rotation.y, "to": node.rotation.y + float(spec.swing),
			"start": elapsed, "seconds": maxf(float(spec.get("seconds", 2.0)), 0.01)})
	if spec.has("walk_to"):
		var to := _point(spec.walk_to)
		var from := node.global_position
		var speed := float(spec.get("speed", 1.3))
		var seconds := float(spec.get("seconds", from.distance_to(to) / maxf(speed, 0.1)))
		var flat := Vector3(to.x - from.x, 0, to.z - from.z)
		if flat.length() > 0.01:
			node.rotation.y = atan2(flat.x, flat.z)
		if node.has_method("set_move_speed"):
			node.set_move_speed(from.distance_to(to) / maxf(seconds, 0.01))
		_walks.append({"node": node, "from": from, "to": to, "start": elapsed, "seconds": maxf(seconds, 0.01)})


func _make_actor(kind: String, spec: Dictionary) -> Node3D:
	if ACTORS.has(kind):
		var look: Dictionary = ACTORS[kind]
		var model: Node3D = MODEL.new()
		model.model = load(look.model)
		model.gear = PackedStringArray(look.gear)
		model.hidden_parts = PackedStringArray(look.hidden)
		model.tint = (look.tint as Color).darkened(float(spec.get("shade", 0.0)))
		model.costume = look.get("costume", &"")
		if spec.has("idle"):
			model.idle_animation = String(spec.idle)
		model.scale = Vector3.ONE * MODEL_SCALE
		if spec.get("torch", false):
			var torch := OmniLight3D.new()
			torch.light_color = Color(1.0, 0.55, 0.25)
			torch.light_energy = 1.6
			torch.omni_range = 5.0
			# Held behind, so the face stays dark (silhouettes on the night).
			torch.position = Vector3(0.5, 2.6, -0.5)
			model.add_child(torch)
		return model
	if stage.has_method("spawn"):
		return stage.spawn(kind)
	push_warning("Scene actor kind %s is unknown" % kind)
	return null


func _sound(sound: Variant) -> void:
	if String(sound) == "bell":
		if _bell == null:
			_bell = AudioStreamPlayer.new()
			_bell.bus = &"SFX"
			_bell.stream = load(BELL)
			_bell.pitch_scale = 0.42
			_bell.volume_db = -6.0
			add_child(_bell)
		_bell.play()
	elif camera:
		_autoload("Sfx").play(String(sound), camera.global_position + -camera.global_transform.basis.z * 3.0)


func _show_words(shot: Dictionary) -> void:
	var words := String(shot.get("words", ""))
	var big: bool = shot.get("big", false)
	var black: bool = shot.get("black", false)
	_big.visible = big and words != ""
	_big.text = words
	_middle.visible = black and not big and words != ""
	_middle.text = words
	var card: Dictionary = shot.get("card", {})
	_card.visible = not card.is_empty()
	_card_name.text = String(card.get("name", ""))
	_card_desc.text = String(card.get("desc", ""))
	_card_desc.visible = _card_desc.text != ""
	_words_box.visible = not black and not big and words != "" and card.is_empty()
	_words.text = words
	_speaker.text = String(shot.get("speaker", ""))
	_speaker.visible = _speaker.text != ""


# --- The screen -------------------------------------------------------------------

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "SceneScreen"
	_layer.layer = 90
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.make()
	_layer.add_child(root)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 1)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 1)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = BAR_HEIGHT
		else:
			bar.offset_top = -BAR_HEIGHT
		root.add_child(bar)
		_bars.append(bar)

	_words_box = VBoxContainer.new()
	_words_box.alignment = BoxContainer.ALIGNMENT_END
	_words_box.add_theme_constant_override("separation", 6)
	_words_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_words_box.offset_left = 220
	_words_box.offset_right = -220
	_words_box.offset_top = -BAR_HEIGHT - 150
	_words_box.offset_bottom = -BAR_HEIGHT - 18
	_words_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_words_box)
	_speaker = UiTheme.text("", 22, UiTheme.OCHRE, "sc", false)
	_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words_box.add_child(_speaker)
	_words = UiTheme.text("", 31, UiTheme.PARCHMENT, "italic", true)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_words.add_theme_constant_override("shadow_offset_x", 0)
	_words.add_theme_constant_override("shadow_offset_y", 2)
	_words.add_theme_constant_override("shadow_outline_size", 8)
	_words_box.add_child(_words)

	_middle = UiTheme.text("", 40, UiTheme.PARCHMENT, "sc", true)
	_middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_middle.offset_left = 200
	_middle.offset_right = -200
	_middle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_middle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_middle)
	_big = UiTheme.text("", 96, UiTheme.PARCHMENT, "sc", false)
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_big)

	# A name card (cycle 15): the name in small caps, a short ochre rule, one line under it.
	_card = VBoxContainer.new()
	_card.alignment = BoxContainer.ALIGNMENT_END
	_card.add_theme_constant_override("separation", 8)
	_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_card.offset_left = 220
	_card.offset_right = -220
	_card.offset_top = -BAR_HEIGHT - 170
	_card.offset_bottom = -BAR_HEIGHT - 18
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	root.add_child(_card)
	_card_name = UiTheme.text("", 44, UiTheme.PARCHMENT, "sc", false)
	_card_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_card_name.add_theme_constant_override("shadow_outline_size", 8)
	_card.add_child(_card_name)
	var rule := ColorRect.new()
	rule.color = UiTheme.OCHRE
	rule.custom_minimum_size = Vector2(90, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card.add_child(rule)
	_card_desc = UiTheme.text("", 24, UiTheme.PARCHMENT, "italic", true)
	_card_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_desc.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_card_desc.add_theme_constant_override("shadow_outline_size", 8)
	_card.add_child(_card_desc)

	# "Hold to skip", small, in the bottom bar; a thin line fills while it's held.
	_hint = VBoxContainer.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.offset_left = -260
	_hint.offset_top = -BAR_HEIGHT + 18
	_hint.offset_right = -40
	_hint.offset_bottom = -12
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hint)
	var pad := not Input.get_connected_joypads().is_empty()
	var row := UiTheme.key_hint("Start" if pad else "Esc", "Hold to skip", 17)
	row.alignment = BoxContainer.ALIGNMENT_END
	_hint.add_child(row)
	var track := Control.new()
	track.custom_minimum_size = Vector2(120, 2)
	track.size_flags_horizontal = Control.SIZE_SHRINK_END
	_hint.add_child(track)
	_hint_fill = ColorRect.new()
	_hint_fill.color = UiTheme.OCHRE
	_hint_fill.size = Vector2(0, 2)
	track.add_child(_hint_fill)
	# Opening-only presentation receives named controls without depending on private fields.
	if String(scene.get("id", "")) == "opening":
		set_meta("opening_visual_controls", {"words": _words, "speaker": _speaker,
			"middle": _middle, "big": _big, "words_box": _words_box})


## Every other screen layer of the current scene goes away while the scene plays (the HUD,
## markers, the quest tracker) and comes back after.
func _hide_hud() -> void:
	var current := hud_root if is_instance_valid(hud_root) else get_tree().current_scene
	if current == null:
		return
	for node in current.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if layer != _layer and layer.visible and not _layer.is_ancestor_of(layer):
			layer.visible = false
			_hidden_layers.append(layer)
