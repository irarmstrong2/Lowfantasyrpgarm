extends SceneTree
## Observe automatic installation as it happens; never invoke the art helpers here.
const CASES := {
 &"weavers_steps": ["WeaversTradeArt", ["DyeVat", "ClothWorktable"]],
 &"candle_lane": ["CandleTradeArt", ["WaxVat", "CandleWorktable"]],
}
var failures: Array[String] = []
var before: Array = []
var seen := 0
var active_raid: Node3D
var expected_root := ""

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://lowtown_trade_auto_check_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for district: StringName in CASES:
  for number in [4243,7319]: await _case(district,number)
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for failure in failures: printerr("FAIL: ",failure)
 if failures.is_empty(): print("LOWTOWN AUTO TRADE CHECK PASSED: four raids; automatic roots once, interactions and navigation preserved")
 quit(0 if failures.is_empty() else 1)

func _case(district: StringName, number: int) -> void:
 root.get_node("Raid").end()
 seed(number)
 before = []
 seen = 0
 expected_root = CASES[district][0]
 active_raid = load("res://scenes/raid/raid.tscn").instantiate()
 active_raid.district = district
 active_raid.raid_seed = number
 active_raid.stage = 3
 active_raid.event = ""
 active_raid.show_card = false
 active_raid.child_entered_tree.connect(_on_child)
 root.add_child(active_raid)
 current_scene = active_raid
 for frame in 1200:
  _freeze()
  await process_frame
  var art := active_raid.get_node_or_null(expected_root)
  if art != null and art.get_meta("complete",false) and active_raid.nav_ready and active_raid.get_node("DistrictLandmarkArt").finished: break
 var raid := active_raid
 if active_raid.region.navigation_mesh.get_polygon_count() == 0: failures.append("%s %d has empty navigation mesh" % [district,number])
 if before.is_empty(): failures.append("%s %d helper did not auto-create" % [district,number])
 else:
  for frame in 8:
   _freeze()
   await process_frame
  if seen != 1: failures.append("%s %d helper entered %d times" % [district,number,seen])
  var roots := 0
  for child in raid.get_children():
   if String(child.name).begins_with(expected_root): roots += 1
  if roots != 1: failures.append("%s %d has %d roots" % [district,number,roots])
  var art := raid.get_node(expected_root)
  if not art.get_meta("complete",false): failures.append("%s %d helper unfinished" % [district,number])
  var details: Array[Node] = []
  for child in art.get_children():
   if child.has_meta("footprint"): details.append(child)
  if details.is_empty(): failures.append("%s %d has no replaced fixtures" % [district,number])
  for detail: Node3D in details:
   var size: Vector3 = detail.get_meta("footprint")
   for mesh: MeshInstance3D in detail.find_children("*", "MeshInstance3D", true, false):
    var bounds: AABB = detail.get_parent().global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
    if bounds.position.x < detail.position.x-size.x/2-0.001 or bounds.end.x > detail.position.x+size.x/2+0.001 or bounds.position.z < detail.position.z-size.z/2-0.001 or bounds.end.z > detail.position.z+size.z/2+0.001:
     failures.append("%s %d fixture exceeds cover" % [district,number])
  if number == 4243:
   for label in CASES[district][1]:
    if art.find_children(label, "Node3D", true, false).is_empty(): failures.append("%s %d missing %s" % [district,number,label])
  if not art.find_children("*","CollisionObject3D",true,false).is_empty(): failures.append("%s added collision or area" % district)
  var after := _snapshot(raid)
  if before != after: failures.append("%s %d layout, navigation, collision, or interactables changed during art creation" % [district,number])
  # Exercise one generated one-shot object after comparing state.
  var available: Array[Node] = []
  var interaction_count := 0
  for n in get_nodes_in_group("interactable"):
   if not raid.is_ancestor_of(n): continue
   interaction_count += 1
   if n.has_signal("used") and n.can_interact(): available.append(n)
  if interaction_count == 0: failures.append("%s %d no generated interactables" % [district,number])
  if available.is_empty(): failures.append("%s %d no usable one-shot object" % [district,number])
  else:
   var object: Node = available[0]
   var uses := [0]
   object.used.connect(func(_node: Node3D) -> void: uses[0] += 1)
   object.interact(raid.player)
   if object.can_interact() or not object.spent or uses[0] != 1: failures.append("%s %d one-shot interaction failed" % [district,number])
  print("AUTO CHECK ", district, " seed ", number, " roots=", roots, " details=", details.size(), " interactables=", interaction_count, " one_shot=", available.size(), " nav_polygons=", raid.region.navigation_mesh.get_polygon_count())
 raid.queue_free()
 active_raid = null
 await process_frame
 await process_frame

func _on_child(child: Node) -> void:
 if child.name != expected_root: return
 seen += 1
 before = _snapshot(active_raid)

func _snapshot(raid: Node3D) -> Array:
 var nav: NavigationMesh = raid.region.navigation_mesh
 var data: Array = [raid.layout.duplicate(true),nav,nav.vertices,get_nodes_in_group("nav_source").filter(func(n: Node) -> bool: return raid.is_ancestor_of(n))]
 for i in nav.get_polygon_count(): data.append(nav.get_polygon(i))
 for node: CollisionShape3D in raid.find_children("*","CollisionShape3D",true,false): data.append([node,node.shape,node.global_transform,node.disabled])
 for node: Area3D in raid.find_children("*","Area3D",true,false): data.append([node,node.global_transform,node.monitoring,node.monitorable])
 for node in get_nodes_in_group("interactable"):
  if raid.is_ancestor_of(node): data.append([node,node.global_transform,node.get("prompt"),node.get("spent"),node.can_interact()])
 return data

func _freeze() -> void:
 if not is_instance_valid(active_raid) or active_raid.player == null: return
 active_raid.player.set_physics_process(false)
 for enemy in active_raid.get_node("Enemies").get_children():
  enemy.set_physics_process(false)
  if enemy.get("bt_player") != null: enemy.bt_player.active = false
 for person in get_nodes_in_group("townsfolk"): person.set_process(false)
