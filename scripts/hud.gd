extends CanvasLayer

@export var player_path: NodePath

@onready var health_bar: ProgressBar = $Bars/Health
@onready var stamina_bar: ProgressBar = $Bars/Stamina
@onready var vignette: ColorRect = $Vignette

var _last_health := -1.0
var _vignette_tween: Tween


func _ready() -> void:
	var player := get_node(player_path)
	player.health_changed.connect(_set_bar.bind(health_bar))
	player.health_changed.connect(_on_health_changed)
	player.stamina_changed.connect(_set_bar.bind(stamina_bar))
	player.died.connect(_on_player_died)
	_set_bar(player.health, player.max_health, health_bar)
	_set_bar(player.stamina, player.max_stamina, stamina_bar)
	_last_health = player.health


## Flashes the red vignette on damage; it lingers faintly below 30% health.
func _on_health_changed(current: float, maximum: float) -> void:
	var resting := 0.35 if current / maximum < 0.3 else 0.0
	var material: ShaderMaterial = vignette.material
	if _vignette_tween:
		_vignette_tween.kill()
	if _last_health >= 0.0 and current < _last_health:
		material.set_shader_parameter("intensity", 0.9)
	_vignette_tween = create_tween()
	_vignette_tween.tween_method(func(v: float) -> void: material.set_shader_parameter("intensity", v),
		material.get_shader_parameter("intensity"), resting, 0.6)
	_last_health = current


func _on_player_died() -> void:
	var text: Label = $DeathText
	text.visible = true
	text.modulate.a = 0.0
	create_tween().tween_property(text, "modulate:a", 1.0, 1.2)
	await get_tree().create_timer(3.5).timeout
	get_tree().reload_current_scene()


func _set_bar(current: float, maximum: float, bar: ProgressBar) -> void:
	bar.max_value = maximum
	bar.value = current
