extends Node
## Standalone opening-only dressing. Install after ScenePlayer.play(scene, stage).
## Does not alter shot data, actor roots, camera, timing, collision or gameplay.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const WOOD := Color("302a26")
const EDGE := Color("5a4b3d")
const IRON := Color("353b3d")
const CLOTH := Color("454a50")
const DARK := Color("141a20")
var stage: Node3D
var player: Node
var _made: Array[Node] = []
var _hidden: Array[Dictionary] = []
var _materials: Array[Dictionary] = []
var _local_light: Node3D

static func install(on_stage: Node3D, scene_player: Node) -> Node:
 if not is_instance_valid(on_stage) or not is_instance_valid(scene_player): return null
 var existing := on_stage.get_node_or_null("OpeningArt")
 if existing != null: return existing
 var art: Node = load("res://scripts/fx/opening_art.gd").new()
 art.name = "OpeningArt"
 on_stage.add_child(art)
 art._attach(on_stage, scene_player)
 return art

func _attach(on_stage: Node3D, scene_player: Node) -> void:
 stage = on_stage
 player = scene_player
 stage.child_entered_tree.connect(_entered)
 player.shot_started.connect(_shot)
 _stage_details()
 for child in stage.get_children(): _entered(child)
 _shot(int(player.index))

func _entered(node: Node) -> void:
 if node == self or not node is Node3D: return
 var name := String(node.name)
 if name not in ["Ship1", "Ship2", "Ship3", "Postern", "GateN", "GateS", "Figure", "Varn1", "Varn2", "Varn3", "Varn4", "Varn5", "Varn6", "StairGuard", "Jessen", "RoofFire"]: return
 if node.is_node_ready(): _dress(node)
 else: node.ready.connect(_dress.bind(node), CONNECT_ONE_SHOT)

func _dress(node: Node3D) -> void:
 if not is_instance_valid(node) or node.has_meta("opening_art_done"): return
 node.set_meta("opening_art_done", true)
 var id := String(node.name)
 if node.has_meta("opening_prop_finished"): return
 if id.begins_with("Ship"):
  _hide_original(node)
  var holder := _holder(node, "OpeningShip")
  _ship(holder)
 elif id == "Postern":
  _hide_original(node)
  _door(_holder(node, "OpeningPostern"), false)
 elif id in ["GateN", "GateS"]:
  _hide_original(node)
  _door(_holder(node, "OpeningGateLeaf"), true)
 elif id == "Jessen": _jessen(node)
 elif id == "RoofFire":
  var lamp := OmniLight3D.new()
  lamp.name = "OpeningFireGlow"
  lamp.position = Vector3(0, 1.1, 0)
  lamp.light_color = Color(1.0, 0.42, 0.16)
  lamp.light_energy = 1.2
  lamp.omni_range = 8.0
  node.add_child(lamp)
  _made.append(lamp)
 else: _conceal(node)

func _hide_original(node: Node3D) -> void:
 for child in node.get_children():
  if child is VisualInstance3D:
   _hidden.append({"node":child, "visible":child.visible})
   child.visible = false

func _holder(parent: Node3D, label: String) -> Node3D:
 var holder := Node3D.new()
 holder.name = label
 parent.add_child(holder)
 _made.append(holder)
 return holder

func _ship(root: Node3D) -> void:
 # Low planked hull, tapered bow and stern, deck, gunwale, rig and furled dark sail.
 P.box(root, Vector3(2.25, 0.65, 6.8), Vector3(0, 0.05, 0), WOOD)
 for side in [-1.0, 1.0]:
  P.box(root, Vector3(0.12, 0.64, 7.0), Vector3(side*1.13, 0.42, 0), EDGE)
  for y in [-0.08, 0.16, 0.38]: P.box(root, Vector3(0.04, 0.035, 6.6), Vector3(side*1.2, y, 0), Color("181c1c"))
  P.panel(root, PackedVector3Array([Vector3(side*1.1,0.1,-3.35), Vector3(side*1.1,0.72,-3.35), Vector3(0,0.5,-4.6), Vector3(0,-0.15,-4.4)]), WOOD)
  P.panel(root, PackedVector3Array([Vector3(side*1.1,0.1,3.35), Vector3(0,0.2,4.35), Vector3(0,0.85,4.35), Vector3(side*1.1,0.72,3.35)]), WOOD)
 P.box(root, Vector3(2.05, 0.09, 6.5), Vector3(0, 0.50, 0), EDGE)
 for z in [-2.5,-1.5,-0.5,0.5,1.5,2.5]: P.box(root, Vector3(2.05, 0.025, 0.03), Vector3(0,0.56,z), WOOD)
 P.cylinder(root, 0.12, 6.2, Vector3(0,3.55,0), IRON)
 A.bar(root, Vector3(-2.05,5.4,0), Vector3(2.05,5.4,0), 0.07, WOOD)
 P.box(root, Vector3(3.7,0.32,0.28), Vector3(0,5.17,0), CLOTH)
 for x in [-1.4,-0.7,0.0,0.7,1.4]: P.box(root, Vector3(0.045,0.38,0.31), Vector3(x,5.17,0), WOOD)
 for side in [-1.0, 1.0]:
  for z in [-2.4,-0.8,0.8,2.4]:
   A.bar(root, Vector3(side*1.05,0.38,z), Vector3(side*2.05,0.20,z+0.35), 0.035, EDGE)
  A.bar(root, Vector3(0,5.7,0), Vector3(side*1.04,0.65,-3.1), 0.018, IRON)
  A.bar(root, Vector3(0,5.7,0), Vector3(side*1.04,0.65,3.1), 0.018, IRON)

func _door(root: Node3D, large: bool) -> void:
 var width := 4.0 if large else 1.2
 var height := 5.0 if large else 2.2
 var thick := 0.28 if large else 0.12
 for i in (8 if large else 4):
  var n := 8 if large else 4
  var w := width / n
  P.box(root, Vector3(thick, height, w-0.025), Vector3(0, height/2, (i+0.5)*w), WOOD.lightened((i%3)*0.035))
 for y in ([0.8,2.5,4.2] if large else [0.4,1.8]):
  P.box(root, Vector3(thick+0.08, 0.12 if large else 0.08, width), Vector3(0,y,width/2), IRON)
  for z in [0.25, width-0.25]: P.cylinder(root, 0.055 if large else 0.035, thick+0.1, Vector3(0,y,z), EDGE).rotation.z = PI/2

func _conceal(actor: Node3D) -> void:
 # Private, untextured dark material hides the whole face, preserving its animated silhouette.
 var black := StandardMaterial3D.new()
 black.albedo_color = Color("0d1115")
 black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 black.roughness = 1.0
 for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
  if not "_Head" in String(mesh.name): continue
  _materials.append({"mesh":mesh, "override":mesh.material_override})
  mesh.material_override = black

func _jessen(actor: Node3D) -> void:
 # Use the current animated rig, with Commission-black finish and insignia.
 for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
  if String(mesh.name).ends_with("_Head"): continue
  if String(mesh.get_parent().name).begins_with("handslot"): continue
  for i in mesh.get_surface_override_material_count():
   var source := mesh.get_active_material(i) as BaseMaterial3D
   if source == null: continue
   var copy := source.duplicate() as BaseMaterial3D
   copy.albedo_color = Color(0.15, 0.17, 0.19)
   copy.rim_enabled = false
   _materials.append({"mesh":mesh,"surface":i,"override":mesh.get_surface_override_material(i)})
   mesh.set_surface_override_material(i, copy)
 var skeleton := actor.find_child("Skeleton3D", true, false) as Skeleton3D
 if skeleton and skeleton.find_bone("chest") >= 0:
  var anchor := BoneAttachment3D.new()
  anchor.name = "CommissionInsignia"
  anchor.bone_name = "chest"
  skeleton.add_child(anchor)
  _made.append(anchor)
  P.box(anchor, Vector3(0.16,0.23,0.035), Vector3(0.18,0.15,0.15), Color("9d8f73"))
 if skeleton and skeleton.find_bone("hand.r") >= 0:
  var hand := BoneAttachment3D.new()
  hand.name = "JessenHandkerchief"
  hand.bone_name = "hand.r"
  skeleton.add_child(hand)
  _made.append(hand)
  P.box(hand, Vector3(0.13,0.18,0.025), Vector3(0,-0.09,0), Color("b3aa99"))

func _stage_details() -> void:
 _local_light = _holder(stage, "OpeningNightAccents")
 # A gentle cool reflection at the harbour; warm sconces support the stair scene.
 var moon := OmniLight3D.new()
 moon.name = "MoonOnWater"
 moon.position = Vector3(39,4,112)
 moon.light_color = Color("95b7cf")
 moon.light_energy = 0.28
 moon.light_specular = 0.05
 moon.omni_range = 28.0
 _local_light.add_child(moon)
 var keep := stage.get_node_or_null("KeepAndCell") as Node3D
 if keep:
  var stair := _holder(keep, "OpeningStairDress")
  for x in [-3.6,3.6]:
   P.box(stair,Vector3(0.24,2.7,0.24),Vector3(x,1.35,-8.0),Color("424546"))
   P.box(stair,Vector3(0.45,0.18,0.45),Vector3(x,2.72,-8.0),Color("6b5d4d"))

func _shot(index: int) -> void:
 if is_instance_valid(_local_light): _local_light.visible = index < 7 or index >= 10

func _exit_tree() -> void:
 if is_instance_valid(stage) and stage.child_entered_tree.is_connected(_entered): stage.child_entered_tree.disconnect(_entered)
 if is_instance_valid(player) and player.shot_started.is_connected(_shot): player.shot_started.disconnect(_shot)
 for record in _hidden:
  if is_instance_valid(record.node): record.node.visible = record.visible
 for record in _materials:
  if not is_instance_valid(record.mesh): continue
  if record.has("surface"): record.mesh.set_surface_override_material(record.surface, record.override)
  else: record.mesh.material_override = record.override
 for node in _made:
  if is_instance_valid(node): node.queue_free()
 if is_instance_valid(stage):
  for node in stage.get_children():
   if node.has_meta("opening_art_done"): node.remove_meta("opening_art_done")
