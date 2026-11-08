extends Area3D
## Crossbow bolt: flies straight, hurts the player (unless they're mid-dodge), stops in walls.
## A raised shield facing it catches it: the player's take_damage turns the hit into stamina.

var direction := Vector3.FORWARD
var speed := 24.0
var damage := 25.0
var lifetime := 2.0


func _ready() -> void:
	basis = Basis.looking_at(direction)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		if body.is_invulnerable():
			return
		# Where it came from: a point back along its flight, so the shield's facing is judged against that.
		var from := global_position - direction
		if body.is_guarding(from):
			Sfx.play("bolt", global_position)
		body.take_damage(damage, from)
		queue_free()
	elif body is StaticBody3D:
		Sfx.play("bolt", global_position)
		queue_free()
