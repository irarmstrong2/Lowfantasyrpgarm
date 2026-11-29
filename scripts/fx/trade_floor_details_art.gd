extends Node
## Optional post-bake floor detail. No geometry, collision or navigation changes.
const ROOMS := {
 &"shambles": {&"shambles_yard":1, &"slaughter_hall":2, &"shambles_killfloor":2},
 &"tanners_row": {&"tanners_drying":3, &"tannery_yard":4},
 &"keep": {&"keep_hall":5, &"keep_throne":5, &"barracks":6},
}
const PIECES := {
 &"shambles": ["dungeon/floor_dirt_large_rocky", "dungeon/floor_dirt_large", "dungeon/floor_tile_large"],
 &"tanners_row": ["dungeon/floor_dirt_large_rocky", "dungeon/floor_tile_large"],
 &"keep": ["dungeon/floor_tile_large", "dungeon/floor_wood_large"],
}
const MARKER := "// Damp on the floors:"
const UNIFORMS := "uniform vec4 floor_detail_rooms[32];\nuniform int floor_detail_room_count = 0;\n"
const DETAILS := """
 // Localized trade-floor details, restricted to low upward-facing floor fragments.
 float fd_ground = floor_up * (1.0 - smoothstep(0.09, 0.16, world_position.y));
 vec2 fd_world = world_position.xz;
 for (int j = 0; j < floor_detail_room_count; j++) {
  vec4 room = floor_detail_rooms[j];
  vec2 q = fd_world - room.xy;
  float inside = (1.0 - smoothstep(9.5, 11.5, max(abs(q.x), abs(q.y)))) * fd_ground;
  if (inside <= 0.0) { continue; }
  float type = room.z;
  float noise = fbm(vec3(fd_world.x * 0.72, 6.0, fd_world.y * 0.72));
  float narrow = abs(q.x + 0.45 * sin(q.y * 0.35));
  float path = (1.0 - smoothstep(1.1, 3.4, narrow)) * (0.56 + noise * 0.44) * inside;
  // Worn traffic between the room's open ends; mottling keeps the margins irregular.
  colour = mix(colour, colour * vec3(0.73, 0.70, 0.63), path * (type > 4.5 ? 0.38 : 0.48));
  if (type < 1.5 || (type > 2.5 && type < 3.5)) {
   // Ragged islands of old setts emerging through the dirt near work areas.
   vec2 island_q = (q - vec2(-4.2, -2.2)) / vec2(4.4, 4.7);
   float island = (1.0 - smoothstep(0.55, 1.05, length(island_q) + (noise - 0.45) * 0.55)) * inside;
   vec2 stones = setts(fd_world / 0.67);
   float seams = 1.0 - smoothstep(0.025, 0.09, stones.x);
   vec3 paving = vec3(0.31, 0.30, 0.25) * (0.72 + 0.42 * stones.y);
   paving *= 1.0 - seams * 0.48;
   colour = mix(colour, paving, island * 0.73);
  }
  if ((type > 1.5 && type < 2.5) || (type > 3.5 && type < 4.5)) {
   // A shallow, flush drain with broken slats, inset into the existing stone.
   float run = (1.0 - smoothstep(5.2, 6.0, abs(q.y))) * inside;
   float channel = (1.0 - smoothstep(0.18, 0.29, abs(q.x - 2.1))) * run;
   float slat = 1.0 - smoothstep(0.04, 0.08, abs(fract(q.y * 1.7) - 0.5));
   colour = mix(colour, vec3(0.045, 0.038, 0.03) + slat * vec3(0.055, 0.05, 0.045), channel * 0.84);
  }
  // Fine gathered sweepings near the room edge, not uniformly scattered pebbles.
  vec2 pile_q = (q - vec2(6.8, -6.8)) / vec2(3.5, 2.2);
  float pile = (1.0 - smoothstep(0.4, 1.0, length(pile_q) + (noise - 0.4) * 0.6)) * inside;
  vec2 c = floor(fd_world * 4.2);
  vec2 f = fract(fd_world * 4.2) - 0.5;
  vec2 axis = normalize(hash2(c + 9.0) * 2.0 - 1.0 + vec2(0.001));
  float bit = (1.0 - smoothstep(0.03, 0.085, abs(dot(f, vec2(-axis.y, axis.x))))) * (1.0 - smoothstep(0.13, 0.27, abs(dot(f, axis))));
  bit *= step(0.43, hash2(c + 19.0).x);
  vec3 debris = type > 4.5 ? vec3(0.37, 0.29, 0.16) : vec3(0.24, 0.19, 0.13);
  colour = mix(colour, debris, pile * bit * 0.80);
 }
 """
var _copies: Array = []

static func dress(raid: Node3D) -> Dictionary:
 if not is_instance_valid(raid) or not ROOMS.has(raid.district): return {"status":"unsupported"}
 if raid.has_node("TradeFloorDetails"): return raid.get_node("TradeFloorDetails").get_meta("report")
 if not raid.nav_ready: return {"status":"nav_not_ready"}
 var landmark := raid.get_node_or_null("DistrictLandmarkArt")
 if landmark == null or not landmark.finished: return {"status":"art_not_ready"}
 if raid.district == &"shambles":
  var trade := raid.get_node_or_null("ShamblesTradeArt")
  if trade == null or not trade.get_meta("complete",false): return {"status":"art_not_ready"}
 var room_data := PackedVector4Array()
 var names := []
 var expected_positions := {}
 for cell: Dictionary in raid.layout.cells:
  if not ROOMS[raid.district].has(cell.template): continue
  var center: Vector3 = RaidGenerator.cell_center(cell.pos)
  room_data.append(Vector4(center.x,center.z,ROOMS[raid.district][cell.template],0))
  names.append(str(cell.template))
  for row in 8:
   for col in 8:
    var pos := center + Vector3(-10.5 + 3.0 * col, 0.0, -10.5 + 3.0 * row)
    expected_positions[Vector2i(roundi(pos.x * 100), roundi(pos.z * 100))] = 0
 if room_data.is_empty(): return {"status":"no_rooms"}
 if room_data.size() > 32: return {"status":"too_many_rooms"}
 var kit := RaidKit.new()
 var source_vertices := []
 for piece: String in PIECES[raid.district]:
  var parts: Array = kit._parts(piece)
  if parts.size() != 1 or parts[0][0].get_surface_count() != 1: return {"status":"unexpected_kit"}
  source_vertices.append(parts[0][0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
 var candidates := []
 for batch: MultiMeshInstance3D in raid.find_children("*","MultiMeshInstance3D",true,false):
  if batch.multimesh == null or batch.multimesh.mesh == null: continue
  var mesh: Mesh = batch.multimesh.mesh
  if mesh.get_surface_count() != 1 or not mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] in source_vertices: continue
  var material := batch.material_override as ShaderMaterial
  if material == null or material.shader == null or not material.shader.code.contains(MARKER): return {"status":"unexpected_material"}
  candidates.append(batch)
 if candidates.is_empty(): return {"status":"missing_floor_batches"}
 for batch: MultiMeshInstance3D in candidates:
  for i in batch.multimesh.instance_count:
   var placement: Transform3D = raid.global_transform.affine_inverse() * batch.global_transform * batch.multimesh.get_instance_transform(i)
   var key := Vector2i(roundi(placement.origin.x * 100),roundi(placement.origin.z * 100))
   if expected_positions.has(key) and absf(placement.origin.y) < 0.05:
    expected_positions[key] += 1
 for key in expected_positions:
  if expected_positions[key] != 1: return {"status":"unexpected_floor_placement", "position":key, "count":expected_positions[key]}
 var shaders := {}
 var copies := {}
 var prepared := []
 for batch: MultiMeshInstance3D in candidates:
  var source: ShaderMaterial = batch.material_override
  if not shaders.has(source.shader):
   var shader := Shader.new()
   shader.code = source.shader.code.replace("varying vec3 world_position;", UNIFORMS + "varying vec3 world_position;").replace(MARKER,DETAILS + "\n\t" + MARKER)
   shaders[source.shader] = shader
  if not copies.has(source):
   var mat := ShaderMaterial.new()
   mat.shader = shaders[source.shader]
   for prop: Dictionary in source.get_property_list():
    var name: String = prop.name
    if name.begins_with("shader_parameter/"): mat.set(name,source.get(name))
   mat.set_shader_parameter("floor_detail_rooms",room_data)
   mat.set_shader_parameter("floor_detail_room_count",room_data.size())
   copies[source] = mat
  prepared.append([batch,copies[source]])
 var art: Node = load("res://scripts/fx/trade_floor_details_art.gd").new()
 art.name = "TradeFloorDetails"
 for source in copies: art._copies.append([source,copies[source]])
 for entry in prepared: entry[0].material_override = entry[1]
 var report := {"status":"applied", "rooms":names, "batches":prepared.size(), "added_draw_batches":0}
 art.set_meta("report",report)
 raid.add_child(art)
 return report

func _process(_delta: float) -> void:
 for pair: Array in _copies:
  pair[1].set_shader_parameter("rain",pair[0].get_shader_parameter("rain"))
