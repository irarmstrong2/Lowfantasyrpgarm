extends Node
## Visual-only material overrides for the generator's existing harbour water batches.
## Call dress(raid) after RaidGenerator.build has attached sections and Backdrop.
## No mesh, instance transforms, shared material, collision, nav source or RNG is changed.
const SHADER := preload("res://shaders/harbour_water.gdshader")
var _records: Array[Dictionary] = []

static func dress(raid: Node3D) -> Node:
 if not is_instance_valid(raid) or StringName(raid.get("district")) not in [&"quays", &"saltmarket"]: return null
 var current := raid.get_node_or_null("HarbourWaterArt")
 if current != null: return current
 var art: Node = load("res://scripts/fx/harbour_water_art.gd").new()
 art.name = "HarbourWaterArt"
 raid.add_child(art)
 art._apply(raid)
 return art

func _apply(raid: Node3D) -> void:
 var batches: Array[MultiMeshInstance3D] = []
 # Section batches use this name; horizon names can be uniquified, so inspect the backdrop's planes.
 for section: Node3D in raid.get("sections"):
  var water := section.get_node_or_null("Water") as MultiMeshInstance3D
  if water != null: batches.append(water)
 var backdrop := raid.get_node_or_null("Backdrop")
 if backdrop != null:
  for child: Node in backdrop.get_children():
   if child is MultiMeshInstance3D and child.multimesh != null and child.multimesh.mesh is PlaneMesh:
    batches.append(child)
 for water: MultiMeshInstance3D in batches:
  if water.multimesh == null or not water.multimesh.mesh is PlaneMesh: continue
  if water.material_override != null: continue # Another owner already controls this batch.
  var source := water.multimesh.mesh.material as StandardMaterial3D
  if source == null: continue
  var material := ShaderMaterial.new()
  material.shader = SHADER
  material.set_shader_parameter("water_colour", source.albedo_color)
  material.set_shader_parameter("water_sheen", source.emission if source.emission_enabled else Color.BLACK)
  material.set_shader_parameter("water_metallic", source.metallic)
  material.set_shader_parameter("water_roughness", source.roughness)
  _records.append({"batch": weakref(water), "previous": water.material_override, "applied": material})
  water.material_override = material
 set_meta("complete", true)

func _exit_tree() -> void:
 for record: Dictionary in _records:
  var batch: MultiMeshInstance3D = record.batch.get_ref()
  if is_instance_valid(batch) and batch.material_override == record.applied:
   batch.material_override = record.previous
 _records.clear()
