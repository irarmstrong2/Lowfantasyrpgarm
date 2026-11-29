extends SceneTree
const ART := preload("res://scripts/fx/thrown_knife_visual.gd")
const SPRAY := preload("res://scripts/fx/vitriol_spray_visual.gd")
class Target extends CharacterBody3D:
 var hits := 0
 var damage_taken := 0.0
 func is_alive() -> bool: return true
 func take_damage(amount: float, _from: Vector3) -> void:
  hits += 1
  damage_taken += amount
var errors: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var world := Node3D.new()
 root.add_child(world)
 current_scene = world
 var targets := []
 var knives := []
 for i in 2:
  var target := Target.new()
  target.collision_layer = 4
  target.collision_mask = 0
  target.add_to_group("enemies")
  var target_shape := CollisionShape3D.new()
  var box := BoxShape3D.new()
  box.size = Vector3(.8,1.5,.8)
  target_shape.shape = box
  target.add_child(target_shape)
  world.add_child(target)
  target.position = Vector3(i*4,1.2,-4)
  targets.append(target)
  var knife: Area3D = load("res://scripts/items/thrown_knife.gd").new()
  knife.direction = Vector3.FORWARD
  knife.damage = 13.0
  world.add_child(knife)
  knife.position = Vector3(i*4,1.2,0)
  knives.append(knife)
 var knife: Area3D = knives[1]
 var original: MeshInstance3D
 var shape: CollisionShape3D
 for child in knife.get_children():
  if child is MeshInstance3D: original = child
  if child is CollisionShape3D: shape = child
 _expect(original != null and shape != null,"projectile lacks its original mesh or shape")
 var shape_resource := shape.shape
 var before := [knife.direction,knife.speed,knife.damage,knife.lifetime,knife.collision_layer,knife.collision_mask,shape.transform,shape.shape]
 var art := ART.apply(knife,original)
 _expect(art != null and not original.visible,"visual attachment did not hide placeholder")
 _expect(ART.apply(knife,original) == art and knife.find_children("ThrownKnifeArt","Node3D",false,false).size() == 1,"attachment is not idempotent")
 _expect(not art.find_children("*","CollisionObject3D",true,false).size() and not art.find_children("*","CollisionShape3D",true,false).size(),"visual added collision")
 _expect(art.find_child("PointedBlade",true,false) != null and art.find_child("Grip",true,false) != null,"missing blade or grip")
 _expect(before == [knife.direction,knife.speed,knife.damage,knife.lifetime,knife.collision_layer,knife.collision_mask,shape.transform,shape.shape] and shape.shape == shape_resource,"attachment changed gameplay or collision")
 ART.remove(knife)
 _expect(original.visible and not knife.has_node("ThrownKnifeArt"),"removal did not restore original")
 art = ART.apply(knife,original)
 for i in 60:
  await physics_frame
  if targets[0].hits and targets[1].hits: break
 _expect(targets[0].hits == 1 and targets[1].hits == 1 and targets[0].damage_taken == 13.0 and targets[1].damage_taken == 13.0,"flight or enemy contact differs")
 await process_frame
 _expect(not is_instance_valid(knives[0]) and not is_instance_valid(knives[1]),"projectiles did not clean up after impact")
 var wall_knives := []
 for i in 2:
  var wall := StaticBody3D.new()
  wall.collision_layer = 1
  wall.collision_mask = 0
  var wall_shape := CollisionShape3D.new()
  var wall_box := BoxShape3D.new()
  wall_box.size = Vector3(1,2,.5)
  wall_shape.shape = wall_box
  wall.add_child(wall_shape)
  world.add_child(wall)
  wall.position = Vector3(8+i*4,1.2,-4)
  var thrown: Area3D = load("res://scripts/items/thrown_knife.gd").new()
  thrown.direction = Vector3.FORWARD
  world.add_child(thrown)
  thrown.position = Vector3(8+i*4,1.2,0)
  if i == 1:
   for child in thrown.get_children():
    if child is MeshInstance3D: ART.apply(thrown,child)
  wall_knives.append(thrown)
 for i in 60:
  await physics_frame
  if not is_instance_valid(wall_knives[0]) and not is_instance_valid(wall_knives[1]): break
 _expect(not is_instance_valid(wall_knives[0]) and not is_instance_valid(wall_knives[1]),"projectiles did not both stop at walls")
 var effect := SPRAY.burst(world,Vector3(0,1,0),Vector3.FORWARD,6.5,30.0)
 _expect(effect != null and effect.get_node_or_null("Droplets") != null,"missing spray")
 if effect:
  var particles: CPUParticles3D = effect.get_node("Droplets")
  _expect(particles.direction.is_equal_approx(Vector3.FORWARD) and is_equal_approx(particles.spread,30.0),"spray direction or cone differs")
  _expect(effect.find_children("*","CollisionObject3D",true,false).is_empty() and effect.find_children("*","CollisionShape3D",true,false).is_empty(),"spray has collision")
 _expect(SPRAY.burst(world,Vector3.ZERO,Vector3.ZERO,6.5,30.0) == null,"invalid facing spawned a spray")
 await create_timer(.8).timeout
 _expect(not is_instance_valid(effect),"spray did not clean up")
 world.queue_free()
 for error in errors: printerr("FAIL: ",error)
 if errors.is_empty(): print("COMBAT VISUAL TEST PASSED: projectile hit parity, collision, idempotence, cleanup and cosmetic spray")
 quit(0 if errors.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
 if not ok: errors.append(message)

