extends RefCounted
## Cosmetic one-shot only. `origin` and `forward` are world-space at the actual spray event.
static func burst(parent: Node, origin: Vector3, forward: Vector3, reach: float, half_angle_degrees: float) -> Node3D:
 if not is_instance_valid(parent) or not parent.is_inside_tree(): return null
 var flat := Vector3(forward.x,0,forward.z)
 if flat.length_squared() < 0.0001 or reach <= 0.0: return null
 var root := Node3D.new()
 root.name = "VitriolSprayVisual"
 parent.add_child(root)
 root.global_position = origin
 var spray := CPUParticles3D.new()
 spray.name = "Droplets"
 spray.amount = 42
 spray.lifetime = 0.36
 spray.one_shot = true
 spray.explosiveness = 0.96
 spray.direction = flat.normalized()
 spray.spread = clampf(half_angle_degrees,0.0,45.0)
 spray.initial_velocity_min = reach * 1.45
 spray.initial_velocity_max = reach * 2.25
 spray.gravity = Vector3(0,-6.0,0)
 spray.damping_min = 1.0
 spray.damping_max = 2.0
 spray.scale_amount_min = 0.55
 spray.scale_amount_max = 1.1
 var ramp := Gradient.new()
 ramp.offsets = PackedFloat32Array([0.0,0.65,1.0])
 ramp.colors = PackedColorArray([Color(.75,.72,.44,.8),Color(.63,.62,.39,.55),Color(.55,.54,.35,0)])
 spray.color_ramp = ramp
 var mesh := SphereMesh.new()
 mesh.radius = .07
 mesh.height = .14
 mesh.radial_segments = 6
 mesh.rings = 3
 var material := StandardMaterial3D.new()
 material.albedo_color = Color(.73,.70,.43,1)
 material.vertex_color_use_as_albedo = true
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 material.roughness = .55
 mesh.material = material
 spray.mesh = mesh
 root.add_child(spray)
 spray.emitting = true
 parent.get_tree().create_timer(.55,false).timeout.connect(func() -> void:
  if is_instance_valid(root): root.queue_free())
 return root
