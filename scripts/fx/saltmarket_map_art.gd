extends RefCounted
## Visual-only dressing for Saltmarket's authored cells. Call once after _build_cell:
## SALTMARKET_ART.cell(cell, template, section)
## `section` is positioned at the cell centre; rows use RaidGenerator's 3 m tiles.
## The id list is deliberately explicit: unrelated districts and procedural rooms stay untouched.
## Details use authored fixture positions and pan edges; no collision or nav sources.
const P := preload("res://scripts/fx/art_parts.gd")
const PLACES := {
 &"saltmarket_carters_lane": "carters", &"saltmarket_permit_market_w": "market",
 &"saltmarket_permit_market_e": "market", &"saltmarket_ferrens_yard": "ferren",
 &"saltmarket_brine_channels": "channels", &"saltmarket_gallows_square": "gallows",
 &"saltmarket_weighing_house": "weigh", &"saltmarket_weighing_house_burned": "burned",
 &"saltmarket_salt_gate": "gate", &"saltmarket_salt_pans_n": "pans",
 &"saltmarket_salt_pans_s": "pans", &"saltmarket_salt_sheds": "shed",
 &"saltmarket_tally_yard": "tally", &"saltmarket_coopers_lane": "coopers",
 &"saltmarket_salt_quay_w": "quay", &"saltmarket_salt_quay_e": "quay",
 &"saltmarket_sluice": "sluice",
}
const WOOD := Color("594735")
const DARK := Color("302d28")
const IRON := Color("777367")
const BRASS := Color("a18b5f")
const PAPER := Color("c6b994")
const SALT := Color("c4c0ad")
const SACK := Color("998b6d")

static func cell(cell_data: Dictionary, template: Dictionary, section: Node3D) -> void:
 var id := StringName(cell_data.get("template", &""))
 if not PLACES.has(id) or not template.get("map", false): return
 var rows: Array = template.get("rows", [])
 if rows.size() != 8 or rows.any(func(line): return line.length() != 8): return
 if section.has_node("SaltmarketMapArt"): return
 var raid := section.get_parent()
 var landmarks := raid.get_node_or_null("DistrictLandmarkArt") if raid != null else null
 # The replacement pass can remove fixture supports. Fail closed until it has finished.
 if landmarks != null and not landmarks.finished: return
 var replaced := {}
 if landmarks != null:
  for placement: Dictionary in landmarks.placements:
   replaced[placement.at] = true
 var neighbours := _neighbours(cell_data, raid)
 var art := Node3D.new()
 art.name = "SaltmarketMapArt"
 section.add_child(art)
 var place: String = PLACES[id]
 var dust_added := false
 for row in 8:
  for col in 8:
   var mark: String = rows[row][col]
   var at := Vector3(-10.5 + 3.0 * col, 0, -10.5 + 3.0 * row)
   var fixture_replaced := replaced.has(section.position + at)
   if mark in ["m", "g"] and place == "market" and not fixture_replaced:
    _market(art, at)
   elif mark == "T" and place == "weigh" and not fixture_replaced:
    _scale(art, at, false)
   elif mark == "t" and place in ["tally", "ferren"] and not fixture_replaced:
    _scale(art, at, true)
    if place == "tally": _ledger(art, at + Vector3(0, 0, 0.82))
   elif mark in ["C", "X"] and place in ["market", "ferren", "weigh", "shed", "pans", "tally"]:
    _spill(art, at)
    if not dust_added and place in ["pans", "shed", "weigh", "tally"]:
     _dust(art, at + Vector3(0.9, 0.30, 0.8))
     dust_added = true
   elif mark == "c" and place in ["carters", "tally", "quay", "pans"]:
    _spill(art, at)
   elif mark == "U" and place in ["quay", "sluice"] and not fixture_replaced:
    _bollard(art, at)
   elif mark == "n" and place == "coopers" and not fixture_replaced:
    _cooper(art, at)
   elif mark in ["b", "k"] and place in ["coopers", "channels", "sluice", "quay", "carters"] and not fixture_replaced:
    _barrel_mark(art, at, mark)
   elif mark == "e" and place == "gallows" and not fixture_replaced:
    _bench_notice(art, at)
   elif mark == "h" and place == "gate" and not fixture_replaced:
    _gate_stripe(art, at)
   if mark == "#" and place == "burned" and row == 0 and rows[1][col] != "#":
    _burned_wall(art, at)
   if mark == "P" and place == "shed" and cell_data.get("kind", "street") != "street":
    _cage_mark(art, at)
   if mark in ["~", "V"] and place in ["pans", "channels", "quay", "sluice"]:
    # V is water too: bank only its dry neighbours, never its inlet-facing edges.
    _bank(art, at, rows, row, col, neighbours)
    if mark == "~" and place in ["pans", "channels"]: _pan_edge(art, at, rows, row, col)

## Paperwork and a sealed register on the existing counting table.
static func _ledger(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "SaltLedger"
 n.position = at
 parent.add_child(n)
 P.box(n, Vector3(0.55, 0.035, 0.42), Vector3(-0.22, 0.78, 0), PAPER)
 for i in 4:
  P.box(n, Vector3(0.37, 0.008, 0.012), Vector3(-0.22, 0.802, -0.12 + i * 0.08), DARK)
 P.box(n, Vector3(0.35, 0.09, 0.46), Vector3(0.30, 0.81, 0.22), WOOD)
 P.box(n, Vector3(0.06, 0.012, 0.46), Vector3(0.30, 0.86, 0.22), BRASS)

## A hanging balance and weights fit within the existing table's footprint.
static func _scale(parent: Node3D, at: Vector3, long_table: bool) -> void:
 var n := Node3D.new()
 n.name = "SaltBalance"
 n.position = at
 parent.add_child(n)
 var z := -0.35 if long_table else 0.0
 P.box(n, Vector3(0.38, 0.07, 0.32), Vector3(0, 0.84, z), WOOD)
 P.cylinder(n, 0.035, 0.62, Vector3(0, 1.16, z), IRON)
 P.box(n, Vector3(1.03, 0.045, 0.045), Vector3(0, 1.46, z), IRON)
 for x in [-0.43, 0.43]:
  P.cylinder(n, 0.012, 0.29, Vector3(x, 1.30, z), IRON)
  P.cylinder(n, 0.18, 0.035, Vector3(x, 1.15, z), BRASS)
 P.cylinder(n, 0.095, 0.11, Vector3(0.35, 0.94, z + 0.39), DARK)
 P.cylinder(n, 0.06, 0.08, Vector3(0.53, 0.92, z + 0.39), DARK)

## Salt sample and a posted price board are fixed to the market stall itself.
static func _market(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "SaltPermitStall"
 n.position = at
 parent.add_child(n)
 P.box(n, Vector3(0.55, 0.38, 0.055), Vector3(0.78, 1.55, 1.04), WOOD)
 P.box(n, Vector3(0.46, 0.29, 0.012), Vector3(0.78, 1.55, 1.075), PAPER)
 for i in 3:
  P.box(n, Vector3(0.30 - i * 0.04, 0.012, 0.008), Vector3(0.76, 1.62 - i * 0.075, 1.085), DARK)
 # Shallow sample bowl, on the stall's counter.
 P.cylinder(n, 0.18, 0.07, Vector3(-0.38, 1.15, 0.15), WOOD)
 P.cylinder(n, 0.145, 0.025, Vector3(-0.38, 1.195, 0.15), SALT)

## Salt collecting against the foot of an existing cargo stack.
static func _spill(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "SaltSpill"
 n.position = at
 parent.add_child(n)
 for i in 5:
  P.box(n, Vector3(0.16 + (i % 2) * 0.09, 0.012, 0.08), Vector3(0.75 + (i % 2) * 0.16, 0.025, -0.38 + i * 0.16), SALT)

## Eight soft, slowly drifting motes per occupied work cell. CPU simulation at 12 Hz;
## no light, shadows, collision, floor decal or change to the raid's random stream.
static func _dust(parent: Node3D, at: Vector3) -> void:
 var dust := CPUParticles3D.new()
 dust.name = "SaltDust"
 dust.position = at
 dust.amount = 8
 dust.lifetime = 3.0
 dust.fixed_fps = 12
 dust.explosiveness = 0.0
 dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
 dust.emission_box_extents = Vector3(0.34, 0.08, 0.24)
 dust.direction = Vector3(0.2, 1.0, 0.08)
 dust.spread = 22.0
 dust.initial_velocity_min = 0.08
 dust.initial_velocity_max = 0.22
 dust.gravity = Vector3(0, 0.015, 0)
 dust.scale_amount_min = 0.12
 dust.scale_amount_max = 0.20
 var gradient := Gradient.new()
 gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
 gradient.colors = PackedColorArray([Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
 var texture := GradientTexture2D.new()
 texture.fill = GradientTexture2D.FILL_RADIAL
 texture.fill_from = Vector2(0.5, 0.5)
 texture.fill_to = Vector2(1, 0.5)
 texture.gradient = gradient
 texture.width = 32
 texture.height = 32
 var material := StandardMaterial3D.new()
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
 material.albedo_color = Color(0.78, 0.77, 0.68, 0.12)
 material.albedo_texture = texture
 var mote := QuadMesh.new()
 mote.material = material
 dust.mesh = mote
 dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(dust)


# Casks stay where the authored cover sits; the hoops sit on their top surface.
static func _cooper(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "CoopersHoops"
 n.position = at
 parent.add_child(n)
 for x in [-0.35, 0.35]:
  P.ring(n, 0.26, Vector3(x, 1.31, 0), IRON.lightened(0.20))
 # Pale staves lie across the stack; no loose object extends into the lane.
 for z in [-0.20, 0.0, 0.20]:
  P.box(n, Vector3(1.16, 0.055, 0.09), Vector3(0, 1.37, z), WOOD.lightened(0.24))

static func _barrel_mark(parent: Node3D, at: Vector3, mark: String) -> void:
 var n := Node3D.new()
 n.name = "SaltCaskMark"
 n.position = at
 parent.add_child(n)
 var height := 1.51 if mark == "b" else 1.51
 P.box(n, Vector3(0.42, 0.018, 0.08), Vector3(0, height, 0), SALT)
 P.box(n, Vector3(0.42, 0.019, 0.08), Vector3(0, height, 0.16), SALT)

# Soot stains on the fixed north wall, independent of rubble replacements.
static func _burned_wall(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "BurnedWallStain"
 n.position = at
 parent.add_child(n)
 for i in 4:
  var stain := P.box(n, Vector3(0.16 + 0.04 * (i % 2), 0.55 + 0.18 * (i % 3), 0.025), Vector3(-0.9 + i * 0.55, 0.68 + 0.10 * (i % 2), 1.51), DARK)
  stain.rotation.z = 0.10 * ((i % 3) - 1)

static func _bench_notice(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "GallowsNotice"
 n.position = at
 parent.add_child(n)
 P.box(n, Vector3(0.4, 0.012, 0.3), Vector3(0, 0.72, 0), PAPER)
 # A pinned tariff record at the end of the existing bench.
 P.box(n, Vector3(0.48, 0.34, 0.04), Vector3(0, 0.91, -0.95), WOOD)
 P.box(n, Vector3(0.38, 0.24, 0.012), Vector3(0, 0.91, -0.975), PAPER)

static func _gate_stripe(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "SaltGateCrust"
 n.position = at
 parent.add_child(n)
 P.box(n, Vector3(2.1, 0.025, 0.15), Vector3(0, 1.52, 0), SALT)
 # Two gate tally boards rest on the wall, inside its existing footprint.
 P.box(n, Vector3(0.68, 0.44, 0.09), Vector3(0, 1.76, 0), WOOD)
 for i in 3: P.box(n, Vector3(0.38 - 0.06 * i, 0.025, 0.012), Vector3(0, 1.85 - 0.09 * i, 0.051), PAPER)

# Fill the exposed vertical gap between the road surface and lowered water with dark earth.
# This covers the sky-coloured void, without covering the water or adding collision.
# Discover neighbouring templates and whether the generator made water beyond the map.
# With no map context, omit outer-edge faces rather than guessing across an inlet.
static func _neighbours(cell_data: Dictionary, raid: Node) -> Dictionary:
 var result := {}
 if raid == null or not cell_data.has("pos") or not "layout" in raid: return result
 var layout: Dictionary = raid.layout
 if not layout.has("cells"): return result
 var built := {}
 for item: Dictionary in layout.cells:
  built[item.pos] = SectionTemplates.TEMPLATES.get(item.template, {})
 var origin: Vector2i = cell_data.pos
 for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
  var next := origin + direction
  if built.has(next): result[direction] = built[next].get("rows", [])
  else: result[direction] = "water" if RaidGenerator._shore(built, next) != Vector2i.ZERO else "land"
 return result

static func _bank(parent: Node3D, at: Vector3, rows: Array, row: int, col: int, neighbours: Dictionary) -> void:
 for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
  var x := col + d.x
  var y := row + d.y
  var other := ""
  if x >= 0 and x < 8 and y >= 0 and y < 8:
   other = rows[y][x]
  else:
   var adjacent: Variant = neighbours.get(d, "water")
   if adjacent is Array and adjacent.size() == 8:
    var line: String = adjacent[posmod(y, 8)]
    if line.length() == 8: other = line[posmod(x, 8)]
   elif adjacent == "land": other = "#"
  if other == "" or other in ["~", "V"]: continue
  var n := Node3D.new()
  n.name = "BrineBank"
  n.position = at + Vector3(d.x * 1.49, -0.175, d.y * 1.49)
  parent.add_child(n)
  P.box(n, Vector3(0.08 if d.x else 3.02, 0.36, 3.02 if d.x else 0.08), Vector3.ZERO, Color("514e40"))

# Only edges bordering dry ground: the existing brine water remains visible and unobstructed.
static func _pan_edge(parent: Node3D, at: Vector3, rows: Array, row: int, col: int) -> void:
 for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
  var x := col + d.x
  var y := row + d.y
  if x < 0 or x >= 8 or y < 0 or y >= 8 or rows[y][x] in ["~", "V", "="]: continue
  # The salt workers leave broken deposits, not a continuous white outline.
  if posmod(row * 13 + col * 7 + d.x * 3 + d.y * 5, 3) == 0: continue
  var n := Node3D.new()
  n.name = "PanSaltCrust"
  n.position = at + Vector3(d.x * 1.40, 0.025, d.y * 1.40)
  parent.add_child(n)
  var tangent := Vector3(-d.y, 0, d.x)
  var inward := Vector3(-d.x, 0, -d.y)
  for i in 3:
   var offset := -0.90 + i * 0.77 + 0.08 * posmod(row * 3 + col + i, 3)
   var width := 0.17 + 0.035 * posmod(row + col * 2 + i, 3)
   var length := 0.36 + 0.09 * posmod(row * 2 + col + i, 3)
   var patch := Node3D.new()
   patch.position = tangent * offset + inward * (0.03 + 0.06 * (i % 2))
   patch.rotation.y = 0.0 if d.y != 0 else PI * 0.5
   n.add_child(patch)
   P.panel(patch, PackedVector3Array([
    Vector3(-length * 0.50, 0, -width * 0.15), Vector3(-length * 0.22, 0, -width * 0.55),
    Vector3(length * 0.35, 0, -width * 0.38), Vector3(length * 0.50, 0, width * 0.18),
    Vector3(length * 0.05, 0, width * 0.50), Vector3(-length * 0.40, 0, width * 0.35)]), Color("a4a493"))

static func _bollard(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "QuayBollardCap"
 n.position = at
 parent.add_child(n)
 P.cylinder(n, 0.26, 0.08, Vector3(0, 0.82, 0), IRON)
 P.ring(n, 0.38, Vector3(0, 0.87, 0), Color("827254"))
 # Short stacked turns hug the bollard; no rope crosses a walking lane or water.
 for y in [0.91, 0.96, 1.01]:
  var coil := P.ring(n, 0.27, Vector3(0, y, 0), Color("a18a64"))
  coil.name = "MooringRope"

## Call after the generator has built the ring. Water meshes have flat bounds and are skipped.
static func backdrop(raid: Node3D) -> void:
 if raid.get("district") != &"saltmarket": return
 var ring := raid.get_node_or_null("Backdrop") as Node3D
 if ring == null or ring.has_node("SaltmarketRoofs"): return
 var tops: Array[Vector3] = []
 for block: MultiMeshInstance3D in ring.find_children("*", "MultiMeshInstance3D", true, false):
  if block.multimesh == null or block.multimesh.mesh == null: continue
  var bounds := block.multimesh.mesh.get_aabb()
  if not bounds.size.is_equal_approx(Vector3.ONE): continue
  for index in block.multimesh.instance_count:
   var box: AABB = (ring.global_transform.affine_inverse() * block.global_transform * block.multimesh.get_instance_transform(index)) * bounds
   if is_equal_approx(box.size.x, 6.0) and is_equal_approx(box.size.z, 6.0):
    tops.append(Vector3(box.get_center().x, box.end.y, box.get_center().z))
 if tops.is_empty(): return
 var roof := BoxMesh.new()
 roof.size = Vector3(6.12, 0.12, 3.24)
 roof.material = P.material(Color("494640"))
 var instances := MultiMesh.new()
 instances.transform_format = MultiMesh.TRANSFORM_3D
 instances.mesh = roof
 instances.instance_count = tops.size() * 2
 for i in tops.size():
  for side in 2:
   var sign_value := -1.0 if side == 0 else 1.0
   var basis := Basis(Vector3.RIGHT, sign_value * 0.25)
   instances.set_instance_transform(i * 2 + side, Transform3D(basis, tops[i] + Vector3(0, 0.39, sign_value * 1.53)))
 var batch := MultiMeshInstance3D.new()
 batch.name = "SaltmarketRoofs"
 batch.multimesh = instances
 ring.add_child(batch)

# Fixed to the already-built cage back; never touches its gate, lock or prisoner.
static func _cage_mark(parent: Node3D, at: Vector3) -> void:
 var n := Node3D.new()
 n.name = "ShedCageTally"
 n.position = at
 parent.add_child(n)
 P.box(n, Vector3(0.68, 0.45, 0.055), Vector3(0, 2.50, -0.41), WOOD)
 for i in 3:
  P.box(n, Vector3(0.025, 0.22, 0.015), Vector3(-0.15 + i * 0.15, 2.50, -0.375), PAPER)
