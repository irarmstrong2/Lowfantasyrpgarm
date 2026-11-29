extends Area3D
## Nell's thrown knife (CrewData move "nell_thrown_knife"): a crossbow bolt the other way. It flies
## straight, hurts the first enemy it meets, spoils a crossbowman's aim (interrupt_aim) and stops
## in walls. Player._throw_knife makes one.

var direction := Vector3.FORWARD
var speed := 22.0
var damage := 12.0
var lifetime := 0.8


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4  # walls and enemies
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	shape.shape = ball
	add_child(shape)
	var mesh := MeshInstance3D.new()
	var blade := BoxMesh.new()
	blade.size = Vector3(0.05, 0.03, 0.32)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.6, 0.6, 0.62)
	material.metallic = 0.8
	blade.material = material
	mesh.mesh = blade
	add_child(mesh)
	basis = Basis.looking_at(direction)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("enemies") and body.has_method("take_damage"):
		if body.has_method("is_alive") and not body.is_alive():
			return
		# A crossbowman taking aim loses the shot first, so a stagger can't hide it.
		if body.has_method("interrupt_aim"):
			body.interrupt_aim()
		# From back along its flight, so a shield facing it turns it.
		body.take_damage(damage, global_position - direction)
		queue_free()
	elif body is StaticBody3D:
		Sfx.play("bolt", global_position)
		queue_free()
