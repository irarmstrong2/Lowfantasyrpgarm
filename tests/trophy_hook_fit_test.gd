extends SceneTree
## Sorn's loop and hook remain on the animated belt anchor as equipment changes.
const TROPHIES = preload("res://scripts/fx/brenner_trophies.gd")
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign = root.get_node("Campaign")
 campaign.save_path = "user://hook_fit_%d.json" % Time.get_ticks_usec()
 campaign.legacy_save_path = "user://hook_fit_legacy_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 campaign.freed_week[&"shambles"] = 1
 var stage = Node3D.new()
 root.add_child(stage); current_scene = stage
 var player = load("res://scenes/player.tscn").instantiate()
 stage.add_child(player); player.set_physics_process(false); player.set_crew("brenner")
 var items = root.get_node("Items")
 await process_frame
 for armor in [&"jack", &"leathers"]:
  for tier in 4:
   items.wearing("brenner").armour = ItemData.gear(armor, tier)
   items.changed.emit()
   await process_frame; await process_frame
   for repeat in 2:
    if repeat: TROPHIES.dress(player.model, campaign.trophies())
    await process_frame
    var trophy = player.model.find_child("Trophy_shambles", true, false)
    _expect(trophy != null and trophy.get_parent().name == "spine", "hook stays on animated spine: %s %d" % [armor, tier])
    if not trophy: continue
    var loop = trophy.get_node_or_null("SornBeltLoop")
    _expect(loop != null and loop.is_visible_in_tree(), "visible loop survives equipment change: %s %d" % [armor, tier])
    _expect(trophy.position == Vector3.ZERO and trophy.get_child_count() == 4, "hook and loop retain one mount after redressing")
    if loop:
     var strap_bounds: AABB = loop.transform * loop.mesh.get_aabb()
     var hook: MeshInstance3D = trophy.get_child(1)
     var hook_bounds: AABB = hook.transform * hook.mesh.get_aabb()
     _expect(strap_bounds.intersects(hook_bounds), "loop physically meets hook")
     _expect(strap_bounds.end.x > -0.16, "loop reaches toward the belt")
 stage.queue_free(); await process_frame
 for path in [campaign.save_path, campaign.legacy_save_path]:
  if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 for failure in failures: printerr("FAIL: ", failure)
 if failures.is_empty(): print("TROPHY HOOK FIT TEST PASSED")
 quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
 if not ok and message not in failures: failures.append(message)
