extends SceneTree
## Exercise actual ItemModel.build, inspect UI and icon baker with a process-local path takeover.
const IDS := [&"poppy_ledger", &"treasury_statement", &"postern_orders"]
const ORIGINAL := "res://assets/items/scroll.fbx"
const DEST := "res://assets/items/evidence"
const OUT := "res://docs/art-reviews/evidence-items"
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var old: Resource = load(ORIGINAL)
 assert(old is PackedScene)
 var campaign: Node = root.get_node("Campaign")
 var save: String = campaign.save_path
 campaign.save_path = "user://evidence_icon_actual_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 for id in IDS:
  var data := ItemData.get_item(id).duplicate(true)
  var replacement: Resource = load(DEST.path_join(str(id)+".scn"))
  assert(replacement is PackedScene)
  replacement.take_over_path(ORIGINAL)
  assert(load(ORIGINAL) == replacement, "resource takeover failed")
  # The catalogue retains its existing path; the resource override is confined to this process.
  var inspect: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
  root.add_child(inspect)
  inspect.open(id)
  var view: ItemView = inspect.find_children("*", "SubViewportContainer", true, false)[0]
  view.spin = false
  view._yaw = 0.6
  view._pitch = -0.35
  view._apply()
  var model := view._pivot.get_child(0).get_child(0)
  assert(model.name == str(id).to_pascal_case(), "preview loaded fallback")
  await _settle()
  assert(root.get_texture().get_image().save_png(OUT.path_join("%s-after-actual-full.png" % id)) == OK)
  for pixels in [64,128]:
   var key := "%s/%d/%d/%s" % [id,ItemData.tier_of(id),pixels,""]
   ItemView._icons.erase(key)
   var texture := ItemView.icon(id,pixels)
   await _settle()
   var image := texture.get_image()
   _check(image, "%s %d" % [id,pixels])
   var direct := Image.load_from_file(OUT.path_join("%s-after-%d.png" % [id,pixels]))
   if direct == null or direct.get_data() != image.get_data():
    failures.append("%s %d differs from the directly loaded scene" % [id,pixels])
   assert(image.save_png(OUT.path_join("%s-after-actual-%d.png" % [id,pixels])) == OK)
  assert(ItemData.get_item(id) == data)
  inspect.close()
  await process_frame
  old.take_over_path(ORIGINAL)
  assert(load(ORIGINAL) == old)
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = save
 for failure in failures: printerr("FAIL: " + failure)
 if failures.is_empty(): print("ACTUAL INSPECT AND ICON BAKER PASSED: 3 IDs, 64/128 px, no metadata writes")
 quit(0 if failures.is_empty() else 1)
func _settle() -> void:
 while ItemView._baking or not ItemView._queue.is_empty(): await process_frame
 for frame in 8: await process_frame
 await RenderingServer.frame_post_draw
func _check(image: Image, label: String) -> void:
 var visible := 0
 var clipped := false
 for y in image.get_height():
  for x in image.get_width():
   if image.get_pixel(x,y).a > 0.1:
    visible += 1
    if x == 0 or y == 0 or x == image.get_width()-1 or y == image.get_height()-1: clipped = true
 if visible < image.get_width(): failures.append(label + " is blank or too small")
 if clipped: failures.append(label + " touches the icon edge")
