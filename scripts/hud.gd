extends CanvasLayer
## The player's HUD: the frame (scripts/ui/hud_frame.gd: medallion, health, stamina,
## dressings, key hints, the district), the damage vignette, the interact prompt, messages
## across the top and the death text.

const FRAME := preload("res://scripts/ui/hud_frame.gd")

@export var player_path: NodePath
## The sandbox restarts itself on death; raids and the hub handle death themselves.
@export var reload_on_death := true
## Set by the scene in its _ready: "raid", "hub" or "prologue" (which keys the frame hints at),
## and the raid's district for the banner.
var context := "raid"
var district: StringName = &""
var frame: Control

@onready var vignette: ColorRect = $Vignette
@onready var prompt: Label = $Prompt
@onready var message: Label = $Message

var _last_health := -1.0
var _vignette_tween: Tween
var _message_tween: Tween
## The arrival band (show_band), built on first use.
var band: Band
var _band_tween: Tween


func _ready() -> void:
	var player := get_node(player_path)
	player.health_changed.connect(_on_health_changed)
	player.died.connect(_on_player_died)
	player.interact_target_changed.connect(_on_interact_target_changed)
	_last_health = player.health
	# After the scene's own _ready, which sets the context and district.
	_build_frame.call_deferred(player)


func _build_frame(player: Node) -> void:
	frame = FRAME.new()
	frame.context = context
	frame.district = district
	add_child(frame)
	move_child(frame, vignette.get_index() + 1)
	frame.bind(player)


## Flashes the red vignette on damage; it lingers faintly below 30% health.
func _on_health_changed(current: float, maximum: float) -> void:
	var resting := 0.35 if current / maximum < 0.3 else 0.0
	var material: ShaderMaterial = vignette.material
	if _vignette_tween:
		_vignette_tween.kill()
	if _last_health >= 0.0 and current < _last_health:
		material.set_shader_parameter("intensity", 0.9)
	_vignette_tween = create_tween()
	var from: Variant = material.get_shader_parameter("intensity")
	_vignette_tween.tween_method(func(v: float) -> void: material.set_shader_parameter("intensity", v),
		from if from != null else 0.0, resting, 0.6)
	_last_health = current


## A line of text across the top of the screen that fades after `seconds`.
func show_message(text: String, seconds := 3.0) -> void:
	if _message_tween:
		_message_tween.kill()
	message.text = text
	message.visible = true
	message.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(seconds)
	_message_tween.tween_property(message, "modulate:a", 0.0, 0.8)


## The raid's arrival line (cycle 13): a slim band at the top for `seconds`, clear of the street;
## the tracker carries the job after it.
func show_band(text: String, seconds := 4.0) -> void:
	if band == null:
		band = Band.new()
		add_child(band)
	if _band_tween:
		_band_tween.kill()
	band.words.text = text
	band.visible = true
	band.modulate.a = 1.0
	band.fit()
	_band_tween = create_tween()
	_band_tween.tween_interval(seconds)
	_band_tween.tween_property(band, "modulate:a", 0.0, 0.8)
	_band_tween.tween_callback(band.hide)


## The band: soot fading out at both ends behind one line of small capitals.
class Band extends Control:
	var words: Label

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		words = UiTheme.text("", 22, UiTheme.PARCHMENT, "sc", false)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_theme_constant_override("outline_size", 6)
		words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		add_child(words)

	## At least the middle fifth of the screen wide, more for a long line, 29 px from the top.
	func fit() -> void:
		var line := words.get_combined_minimum_size()
		size = Vector2(maxf(640.0, line.x + 200.0), line.y + 16.0)
		position = Vector2(800.0 - size.x * 0.5, 29.0)
		words.position = Vector2((size.x - line.x) * 0.5, 8.0)
		words.size = line
		queue_redraw()

	func _draw() -> void:
		var soot := Color(0.047, 0.043, 0.039, 0.75)
		var clear := Color(soot, 0.0)
		var fade := size.x * 0.2
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(fade, 0), Vector2(fade, size.y), Vector2(0, size.y)]),
			PackedColorArray([clear, soot, soot, clear]))
		draw_rect(Rect2(fade, 0, size.x - fade * 2.0, size.y), soot)
		draw_polygon(PackedVector2Array([Vector2(size.x - fade, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(size.x - fade, size.y)]),
			PackedColorArray([soot, clear, clear, soot]))


func _on_interact_target_changed(target: Node3D) -> void:
	prompt.visible = target != null
	if target:
		prompt.text = "%s  ·  %s" % [Settings.key_text("interact"), target.prompt]


func _on_player_died() -> void:
	var text: Label = $DeathText
	text.visible = true
	text.modulate.a = 0.0
	create_tween().tween_property(text, "modulate:a", 1.0, 1.2)
	if not reload_on_death:
		return
	await get_tree().create_timer(3.5).timeout
	get_tree().reload_current_scene()
