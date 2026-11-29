extends SceneTree
## Complete the Keep raid and exercise the earned props through equipment refresh and reload.
const T = preload("res://scripts/fx/brenner_trophies.gd")
var failures: Array[String] = []
func _initialize(): _run.call_deferred()
func _run():
 var camp = root.get_node("Campaign")
 var raid = root.get_node("Raid")
 var items = root.get_node("Items")
 camp.save_path = "user://keep_trophy_%d.json" % Time.get_ticks_usec()
 camp.legacy_save_path = "user://keep_trophy_legacy_%d.json" % Time.get_ticks_usec()
 camp.new_campaign(); camp.morale = 10
 for id in T.TROPHIES:
  if id != &"keep": camp.freed_week[id] = 1
 camp.hold[&"keep"] = 1
 var stage = Node3D.new(); root.add_child(stage); current_scene = stage
 raid.begin(&"keep", "brenner", 4242)
 var before = load("res://scenes/player.tscn").instantiate()
 stage.add_child(before); before.set_physics_process(false); before.set_crew("brenner")
 for i in 4: await process_frame
 _expect(camp.trophies().size() == 11 and &"keep" not in camp.trophies(), "Keep is not earned during the final raid")
 _expect(before.model.find_child("Trophy_keep", true, false) == null, "No Haldt prop before raid completion")
 var result = camp.finish_raid(true, 0, 0, false)
 _expect(result.hold_after == 0 and camp.is_free(&"keep"), "Finishing the final raid frees the Keep")
 _expect(camp.trophies().size() == 12 and &"keep" in camp.trophies(), "Twelve earned trophies include the Keep")
 before.queue_free(); await process_frame
 # A deferred default-Brenner build must not add trophies to a newly selected crew member.
 var other_crew = load("res://scenes/player.tscn").instantiate()
 stage.add_child(other_crew); other_crew.set_physics_process(false); other_crew.set_crew("nell")
 for i in 4: await process_frame
 _expect(other_crew.model.find_children("Trophy_*","",true,false).is_empty(), "Switching to Nell does not inherit Brenner's trophies")
 other_crew.queue_free(); await process_frame
 var player = load("res://scenes/player.tscn").instantiate()
 stage.add_child(player); player.set_physics_process(false); player.set_crew("brenner")
 for i in 4: await process_frame
 for armor in [&"jack", &"leathers"]:
  for tier in 4:
   items.wearing("brenner").armour = ItemData.gear(armor,tier); items.changed.emit()
   for i in 4: await process_frame
   var trophy = player.model.find_child("Trophy_keep",true,false)
   var badge = player.model.find_child("Badge_Shield",true,false)
   var shield = badge if badge.visible else player.model.find_child("Round_Shield",true,false)
   _expect(trophy != null and trophy.get_parent() == shield and trophy.is_visible_in_tree(), "Haldt is mounted on the active shield: %s %d" % [armor,tier])
   _expect(player.model.find_children("Trophy_*","",true,false).size() == 12, "All twelve trophies survive refresh: %s %d" % [armor,tier])
   if trophy:
    _expect(trophy.find_children("*","MeshInstance3D",true,false).size() == 3, "Pommel, break and nail exist")
    var other = shield.get_node_or_null("Trophy_candle_lane")
    if other:
     var a: AABB = T._bounds_at(trophy.get_child(0), shield)
     var b: AABB = T._bounds_at(other.get_child(0), shield)
     _expect(not a.intersects(b), "Pommel does not overlap Dask's seal")
 var memory = load("res://scenes/flashback/keep_stair.tscn").instantiate()
 root.add_child(memory)
 for i in 4: await process_frame
 _expect(memory.player.model.find_children("Trophy_*","",true,false).is_empty(), "The keep-stair memory has no future trophies")
 memory.queue_free(); await process_frame
 camp.save_game()
 camp.freed_week.erase(&"keep")
 _expect(camp.load_game() and &"keep" in camp.trophies(), "Saved Keep completion restores the trophy")
 # The real transition reaches the hub, where the report precedes the trial.
 change_scene_to_packed(load("res://scenes/old_baths.tscn"))
 for i in 12: await process_frame
 var hub = current_scene
 _expect(hub.player.model.find_child("Trophy_keep",true,false) != null, "Haldt's trophy appears in the post-Keep hub")
 _expect(hub.player.model.find_children("Trophy_*","",true,false).size() == 12, "All earned trophies appear in the hub")
 hub.queue_free(); await process_frame
 for path in [camp.save_path,camp.legacy_save_path]:
  if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 for f in failures: printerr("FAIL: ",f)
 if failures.is_empty(): print("KEEP TROPHY TEST PASSED")
 quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String):
 if not ok and message not in failures: failures.append(message)
