extends RefCounted
## Visual-only disguises for existing raid braziers. The fixture, flame, light, sound and
## collider stay where they are; selection uses no random numbers and adds no lights.
const P := preload("res://scripts/fx/art_parts.gd")
const STONE := Color("5a554d")
const IRON := Color("343632")
const SOOT := Color("292824")
static var _meshes := {}
static var enabled := true

static func dress(section: Node3D, district: StringName, cell: Dictionary) -> void:
 if not enabled or district == &"": return
 var ordinal := 0
 var offset := absi(hash([district, cell.template, cell.pos])) % 3
 for fixture in section.get_children():
  if not fixture is StaticBody3D or fixture.get_node_or_null("Bowl") == null or fixture.get_node_or_null("Flames") == null or fixture.get_node_or_null("Fire") == null: continue
  var choice := (offset + ordinal) % 3
  ordinal += 1
  if fixture.has_node("TradeFireArt"): continue
  if choice == 2: continue
  var style := "StoneHearth" if choice == 0 else "IronBasket"
  var visual := Node3D.new()
  visual.name = "TradeFireArt"
  visual.set_meta("style", style)
  fixture.add_child(visual)
  for part in _parts(style):
   var instance := MeshInstance3D.new()
   instance.mesh = part[0]
   instance.material_override = P.material(part[1])
   visual.add_child(instance)
  fixture.get_node("Bowl").visible = false

## Used by review tools to compare the original and dressed fixture in the same raid.
static func show_dressing(section: Node3D, enabled: bool) -> void:
 for fixture in section.get_children():
  var visual := fixture.get_node_or_null("TradeFireArt")
  if visual == null: continue
  visual.visible = enabled
  fixture.get_node("Bowl").visible = not enabled

static func _parts(style: String) -> Array:
 if _meshes.has(style): return _meshes[style]
 var blocks := []
 var metal := []
 if style == "StoneHearth":
  # Brickwork reaches the original flame bed; joints and a projecting rim read as masonry.
  for layer in 3:
   var y := 0.15 + layer * 0.29
   for side in [-1.0, 1.0]:
    blocks.append([Vector3(0.72, 0.26, 0.16), Vector3(0, y, side * 0.31)])
    blocks.append([Vector3(0.16, 0.26, 0.46), Vector3(side * 0.28, y, 0)])
  for side in [-1.0, 1.0]:
   metal.append([Vector3(0.80, 0.07, 0.10), Vector3(0, 0.92, side * 0.35)])
   metal.append([Vector3(0.10, 0.07, 0.62), Vector3(side * 0.35, 0.92, 0)])
 else:
  # Open iron basket, with a low ash pan and tall slats in place of the conical bowl.
  metal.append([Vector3(0.68, 0.13, 0.68), Vector3(0, 0.17, 0)])
  for side in [-1.0, 1.0]:
   for offset in [-0.25, 0.0, 0.25]:
    metal.append([Vector3(0.055, 0.72, 0.055), Vector3(offset, 0.55, side * 0.31)])
    metal.append([Vector3(0.055, 0.72, 0.055), Vector3(side * 0.31, 0.55, offset)])
   metal.append([Vector3(0.72, 0.065, 0.065), Vector3(0, 0.87, side * 0.31)])
   metal.append([Vector3(0.065, 0.065, 0.62), Vector3(side * 0.31, 0.87, 0)])
 var result := []
 if not blocks.is_empty(): result.append([_box_mesh(blocks), STONE])
 result.append([_box_mesh(metal), IRON if style == "IronBasket" else SOOT])
 _meshes[style] = result
 return result

static func _box_mesh(blocks: Array) -> ArrayMesh:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for block in blocks:
  var box := BoxMesh.new()
  box.size = block[0]
  surface.append_from(box, 0, Transform3D(Basis.IDENTITY, block[1]))
 return surface.commit()
