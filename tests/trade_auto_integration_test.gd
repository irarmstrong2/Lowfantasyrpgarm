extends SceneTree
## Observe automatic installation as it happens; never invoke the art helpers here.
const CASES := {
 &"goldsmiths_walk": ["GoldsmithsTradeArt", "AssayTools"],
 &"bourse": ["BourseStrongroomArt", "PayRegister"],
 &"treasury": ["TreasuryTradeArt", "VaultRegister"],
}
var failures: Array[String] = []
var before: Array = []
var seen := 0
var active_raid: Node3D
var expected_root := ""

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://trade_auto_check_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for district: StringName in CASES:
  for number in [4243,7319]: await _case(district,number)
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for failure in failures: printerr("FAIL: ",failure)
 if failures.is_empty(): print("AUTO TRADE CHECK PASSED: six raids; auto roots once, supported details, interactions and navigation preserved")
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
   if child.has_meta("support"): details.append(child)
  var expected_details := 0
  for placement: Dictionary in raid.get_node("DistrictLandmarkArt").placements:
   if not placement.main and is_instance_valid(placement.node): expected_details += 1
  if details.size() != expected_details or details.is_empty(): failures.append("%s %d expected %d supported details, got %d" % [district,number,expected_details,details.size()])
  var support_roots := 0
  for candidate in raid.get_children():
   for child in candidate.get_children():
    if child.has_meta("support"):
     support_roots += 1
     break
  if support_roots != 1: failures.append("%s %d found %d trade roots" % [district,number,support_roots])
  for detail: Node3D in details:
   var support := raid.get_node_or_null(detail.get_meta("support")) as Node3D
   if support == null or not support.global_transform.is_equal_approx(detail.global_transform): failures.append("%s %d detail lost support" % [district,number])
  if not art.find_children("*","CollisionObject3D",true,false).is_empty(): failures.append("%s added collision or area" % district)
  var after := _snapshot(raid)
  if before != after: failures.append("%s %d layout, navigation, collision, or interactables changed during art creation" % [district,number])
  # Exercise a real coffer after the before/after comparison, including its one-shot signal.
  var coffers: Array[Node] = []
  for n in get_nodes_in_group("interactable"):
   if raid.is_ancestor_of(n) and n.get("prompt") == "Open the coffer": coffers.append(n)
  if coffers.is_empty(): failures.append("%s %d no generated coffer to exercise" % [district,number])
  else:
   var coffer: Node = coffers[0]
   var uses := [0]
   coffer.used.connect(func(_node: Node3D) -> void: uses[0] += 1)
   if not coffer.can_interact(): failures.append("%s %d coffer not usable" % [district,number])
   coffer.interact(raid.player)
   if coffer.can_interact() or not coffer.spent or uses[0] != 1: failures.append("%s %d coffer interaction failed" % [district,number])
  print("AUTO CHECK ", district, " seed ", number, " roots=", roots, " details=", details.size(), " coffers=", coffers.size(), " nav_polygons=", raid.region.navigation_mesh.get_polygon_count())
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
