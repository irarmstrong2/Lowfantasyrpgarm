extends Control
## Screen-space health and poise bars that track a 3D enemy. Shown once the enemy is hurt
## or while the player is locked on to it; hidden when it dies or is off-camera.

@export var target: Node3D
## Height above the enemy's origin where the bars sit.
@export var height := 2.3

@onready var health_bar: ProgressBar = $Health
@onready var poise_bar: ProgressBar = $Poise


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var anchor := target.global_position + Vector3.UP * height
	var hurt: bool = target.health < target.max_health
	visible = camera != null and target.is_alive() and (hurt or target.targeted) \
		and not camera.is_position_behind(anchor)
	if not visible:
		return
	position = camera.unproject_position(anchor) - Vector2(size.x * 0.5, size.y)
	health_bar.value = 100.0 * target.health / target.max_health
	poise_bar.value = 100.0 * target.poise / target.max_poise
