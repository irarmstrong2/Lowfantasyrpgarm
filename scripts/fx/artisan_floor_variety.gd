extends Node
## Optional visual-only floor finish. Call after DistrictSurfaces and FloorCorrection finish.
## No new geometry, collision, navigation, or layout. Materials are private to this raid.
const ROOMS := {
 &"weavers_steps": {&"dye_works": 1, &"weavers_stairs": 2},
 &"candle_lane": {&"candle_works": 3, &"chapel_lane": 4},
}
const PIECES := {
 &"weavers_steps": ["dungeon/floor_wood_large", "dungeon/floor_tile_large"],
 &"candle_lane": ["dungeon/floor_wood_large_dark", "dungeon/floor_dirt_large"],
}
const MARKER := "// Damp on the floors:"
const UNIFORMS := "uniform vec4 artisan_floor_rooms[32];\nuniform int artisan_floor_count = 0;\n"
const DETAILS := """
 // Localized floor variety; fragment colour only, constrained to existing ground.
 float af_floor = floor_up * (1.0 - smoothstep(0.09, 0.16, world_position.y));
 vec2 af_p = world_position.xz;
 for (int k = 0; k < artisan_floor_count; k++) {
  vec4 room = artisan_floor_rooms[k];
  vec2 q = af_p - room.xy;
  float inside = (1.0 - smoothstep(10.0, 11.5, max(abs(q.x), abs(q.y)))) * af_floor;
  if (inside <= 0.0) { continue; }
  float n = fbm(vec3(af_p.x * 0.58, 4.0, af_p.y * 0.58));
  float route = (1.0 - smoothstep(1.15, 3.2, abs(q.x + 0.3 * sin(q.y * 0.45)))) * (0.6 + 0.4 * n) * inside;
  // A worn route through the room, interrupted by the original boards or stone joints.
  colour = mix(colour, colour * vec3(0.66, 0.64, 0.59), route * 0.53);
  if (room.z < 1.5) {
   // A flush slatted wash channel between the dye vats.
   float channel = (1.0 - smoothstep(0.16, 0.28, abs(q.x - 2.2))) * (1.0 - smoothstep(5.6, 6.5, abs(q.y))) * inside;
   float slat = 1.0 - smoothstep(0.04, 0.085, abs(fract(q.y * 1.6) - 0.5));
   colour = mix(colour, vec3(0.035, 0.045, 0.045) + slat * vec3(0.07, 0.075, 0.065), channel * 0.88);
  }
  if (room.z > 3.5) {
   // Broken stone setts emerge through the chapel lane dirt beside the worn route.
   float island = (1.0 - smoothstep(0.5, 1.08, length((q - vec2(-3.7, -2.5)) / vec2(4.5, 4.3)) + (n - 0.4) * 0.5)) * inside;
   vec2 stone = setts(af_p / 0.70);
   float seam = 1.0 - smoothstep(0.025, 0.09, stone.x);
   vec3 paving = vec3(0.30, 0.29, 0.25) * (0.72 + stone.y * 0.42) * (1.0 - seam * 0.5);
   colour = mix(colour, paving, island * 0.8);
  }
  // Sweepings cluster by the room margins, rather than repeat uniformly over the floor.
  float pile = (1.0 - smoothstep(0.35, 1.0, length((q - vec2(7.0, -6.8)) / vec2(3.4, 2.2)) + (n - 0.4) * 0.55)) * inside;
  vec2 cell = floor(af_p * 3.8);
  vec2 f = fract(af_p * 3.8) - 0.5;
  vec2 axis = normalize(hash2(cell + 17.0) * 2.0 - 1.0 + vec2(0.001));
  float bit = (1.0 - smoothstep(0.025, 0.08, abs(dot(f, vec2(-axis.y, axis.x))))) * (1.0 - smoothstep(0.14, 0.28, abs(dot(f, axis))));
  bit *= step(0.42, hash2(cell + 23.0).x);
  vec3 litter = room.z < 2.5 ? vec3(0.24, 0.27, 0.24) : vec3(0.38, 0.32, 0.23);
  colour = mix(colour, litter, pile * bit * 0.82);
 }
"""
var _copies: Array = []
var _bindings: Array = []

static func dress(raid: Node3D) -> Dictionary:
 if not is_instance_valid(raid) or not ROOMS.has(raid.district): return {"status":"unsupported"}
 var existing := raid.get_node_or_null("ArtisanFloorVariety")
 if existing: return existing.get_meta("report")
 if not raid.nav_ready: return {"status":"nav_not_ready"}
 var landmarks := raid.get_node_or_null("DistrictLandmarkArt")
 if landmarks == null or not landmarks.finished: return {"status":"art_not_ready"}
 # Weavers' stair floor must have completed the existing rock-removal correction first.
 if raid.district == &"weavers_steps":
  var needs_correction: bool = raid.layout.cells.any(func(c: Dictionary) -> bool: return c.template == &"weavers_stairs")
  if needs_correction and not raid.has_meta("floor_correction_report"): return {"status":"art_not_ready"}
 var rooms := PackedVector4Array()
 var names: Array = []
 var expected := {}
 for cell: Dictionary in raid.layout.cells:
  if not ROOMS[raid.district].has(cell.template): continue
  var center: Vector3 = RaidGenerator.cell_center(cell.pos)
  rooms.append(Vector4(center.x,center.z,ROOMS[raid.district][cell.template],0))
  names.append(str(cell.template))
  for row in 8:
   for col in 8:
    var pos := center + Vector3(-10.5 + 3.0*col,0,-10.5 + 3.0*row)
    expected[Vector2i(roundi(pos.x*100),roundi(pos.z*100))] = 0
 if rooms.is_empty(): return {"status":"no_rooms"}
 if rooms.size() > 32: return {"status":"too_many_rooms"}
 var kit := RaidKit.new()
 var vertices: Array = []
 for piece: String in PIECES[raid.district]:
  var parts: Array = kit._parts(piece)
  if parts.size() != 1 or parts[0][0].get_surface_count() != 1: return {"status":"unexpected_kit"}
  vertices.append(parts[0][0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
 var candidates: Array = []
 for batch: MultiMeshInstance3D in raid.find_children("*","MultiMeshInstance3D",true,false):
  if batch.multimesh == null or batch.multimesh.mesh == null: continue
  var mesh: Mesh = batch.multimesh.mesh
  if mesh.get_surface_count() != 1 or not mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] in vertices: continue
  var mat := batch.material_override as ShaderMaterial
  if mat == null or mat.shader == null or not mat.shader.code.contains(MARKER) or not mat.shader.code.contains("varying vec3 world_position;"): return {"status":"unexpected_material"}
  if int(mat.get_shader_parameter("district_wear_kind")) != (6 if raid.district == &"weavers_steps" else 5): return {"status":"art_not_ready"}
  candidates.append(batch)
 if candidates.is_empty(): return {"status":"missing_floor_batches"}
 for batch: MultiMeshInstance3D in candidates:
  for i in batch.multimesh.instance_count:
   var t: Transform3D = raid.global_transform.affine_inverse() * batch.global_transform * batch.multimesh.get_instance_transform(i)
   var key := Vector2i(roundi(t.origin.x*100),roundi(t.origin.z*100))
   if expected.has(key) and absf(t.origin.y) < 0.05: expected[key] += 1
 for key in expected:
  if expected[key] != 1: return {"status":"unexpected_floor_placement", "position":key, "count":expected[key]}
 # Prepare all changes before assigning any material, leaving failures atomic.
 var shaders := {}
 var copies := {}
 var prepared := []
 for batch: MultiMeshInstance3D in candidates:
  var source: ShaderMaterial = batch.material_override
  if not shaders.has(source.shader):
   var shader := Shader.new()
   shader.code = source.shader.code.replace("varying vec3 world_position;",UNIFORMS + "varying vec3 world_position;").replace(MARKER, DETAILS + "\n\t" + MARKER)
   shaders[source.shader] = shader
  if not copies.has(source):
   var copy := ShaderMaterial.new()
   copy.shader = shaders[source.shader]
   for prop: Dictionary in source.get_property_list():
    var name: String = prop.name
    if name.begins_with("shader_parameter/"): copy.set(name,source.get(name))
   copy.set_shader_parameter("artisan_floor_rooms",rooms)
   copy.set_shader_parameter("artisan_floor_count",rooms.size())
   copies[source] = copy
  prepared.append([batch,copies[source]])
 var art: Node = load("res://scripts/fx/artisan_floor_variety.gd").new()
 art.name = "ArtisanFloorVariety"
 for source in copies: art._copies.append([source,copies[source]])
 for entry in prepared:
  art._bindings.append([entry[0],entry[0].material_override,entry[1]])
  entry[0].material_override = entry[1]
 var report := {"status":"applied", "rooms":names, "batches":prepared.size(), "tiles":expected.size()}
 art.set_meta("report",report)
 raid.add_child(art)
 return report
func _process(_delta: float) -> void:
 for pair: Array in _copies: pair[1].set_shader_parameter("rain",pair[0].get_shader_parameter("rain"))


func _exit_tree() -> void:
 # Restore only our own override; leave any later owner's material alone.
 for binding: Array in _bindings:
  if is_instance_valid(binding[0]) and binding[0].material_override == binding[2]:
   binding[0].material_override = binding[1]
