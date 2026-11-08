extends CanvasLayer

@export var player_path: NodePath

@onready var health_bar: ProgressBar = $Bars/Health
@onready var stamina_bar: ProgressBar = $Bars/Stamina


func _ready() -> void:
	var player := get_node(player_path)
	player.health_changed.connect(_set_bar.bind(health_bar))
	player.stamina_changed.connect(_set_bar.bind(stamina_bar))
	player.died.connect(_on_player_died)
	_set_bar(player.health, player.max_health, health_bar)
	_set_bar(player.stamina, player.max_stamina, stamina_bar)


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
