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
