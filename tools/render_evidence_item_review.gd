extends SceneTree
## Actual inspect widget and its icon-sized ItemView stage; inject standalone art for review only.
const IDS := [&"poppy_ledger", &"treasury_statement", &"postern_orders"]
const OUT := "res://docs/art-reviews/evidence-items"
const DEST := "res://assets/items/evidence"
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 if DisplayServer.get_name() == "headless":
  printerr("The real ItemView needs a graphical renderer.")
  quit(1)
  return
 assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) == OK)
 var campaign: Node = root.get_node("Campaign")
 var old_save: String = campaign.save_path
 campaign.save_path = "user://evidence_item_review_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 var originals := {}
 var back := ColorRect.new()
 back.color = Color("202622")
 back.size = Vector2(1600,900)
 root.add_child(back)
 for id in IDS:
  var entry: Dictionary = ItemData.get_item(id)
  originals[id] = entry.duplicate(true)
  assert(entry.model == "res://assets/items/scroll.fbx")
  assert(ItemData.model_rotation(id) == Vector3.ZERO)
  var scene: PackedScene = load(DEST.path_join(str(id)+".scn"))
  assert(scene != null)
  var raw := scene.instantiate()
  assert(raw.find_children("*", "MeshInstance3D", true, false).size() >= 5)
  assert(raw.find_children("*", "CollisionObject3D", true, false).is_empty())
  assert(raw.find_children("*", "Light3D", true, false).is_empty())
  raw.free()
  var inspect: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
  root.add_child(inspect)
  inspect.open(id)
  var view: ItemView = inspect.find_children("*", "SubViewportContainer", true, false)[0]
  view.spin = false
  view._yaw = 0.6
  view._pitch = -0.35
  view._apply()
  for after in [false,true]:
   if after: _inject(view,scene,id)
   var suffix := "after" if after else "before"
   await _settle()
   _check_image(view._viewport.get_texture().get_image(), str(id)+" "+suffix+" full")
   _save(OUT.path_join("%s-%s-full.png" % [id,suffix]))
   for pixels in [64,128]:
    var image: Image
    if not after:
     var texture := ItemView.icon(id,pixels)
     await _settle()
     image = texture.get_image()
    else:
     # The same ItemView stage, orientation and distance as ItemView._bake.
     var icon_view := ItemView.new(null,Vector2i(pixels,pixels))
     icon_view.size = Vector2(pixels,pixels)
     icon_view.spin = false
     icon_view._distance = 2.0
     root.add_child(icon_view)
     _inject(icon_view,scene,id)
     icon_view._apply()
     await _settle()
     image = icon_view._viewport.get_texture().get_image()
     icon_view.queue_free()
    _check_image(image, "%s %s %d" % [id,suffix,pixels])
    assert(image.save_png(OUT.path_join("%s-%s-%d.png" % [id,suffix,pixels])) == OK)
   if after:
    view._yaw += PI
    view._apply()
    await _settle()
    _check_image(view._viewport.get_texture().get_image(), str(id)+" reverse")
    _save(OUT.path_join("%s-after-reverse.png" % id))
  assert(ItemData.get_item(id) == originals[id], "item metadata changed")
  inspect.close()
  await process_frame
 for id in IDS: assert(ItemData.get_item(id) == originals[id])
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 campaign.save_path = old_save
 for failure in failures: printerr("FAIL: "+failure)
 if failures.is_empty(): print("EVIDENCE ITEMS REVIEW PASSED: three unchanged IDs/metadata, full/reverse and 64/128 px ItemView renders")
 quit(0 if failures.is_empty() else 1)
func _inject(view: ItemView, scene: PackedScene, id: StringName) -> void:
 for child in view._pivot.get_children(): child.queue_free()
 var fitted := Node3D.new()
 fitted.name = "Item_" + str(id)
 var model: Node3D = scene.instantiate()
 model.rotation = ItemData.model_rotation(id)
 fitted.add_child(model)
 ItemModel._fit(fitted,model)
 view._pivot.add_child(fitted)
 view._apply()
func _settle() -> void:
 while ItemView._baking or not ItemView._queue.is_empty(): await process_frame
 for frame in 8: await process_frame
 await RenderingServer.frame_post_draw
func _save(path: String) -> void:
 assert(root.get_texture().get_image().save_png(path) == OK)
func _check_image(image: Image, label: String) -> void:
 var visible := 0
 var clipped := false
 for y in image.get_height():
  for x in image.get_width():
   if image.get_pixel(x,y).a > 0.1:
    visible += 1
    if x == 0 or y == 0 or x == image.get_width()-1 or y == image.get_height()-1: clipped = true
 if visible < image.get_width(): failures.append(label + " is blank or too small")
 if clipped: failures.append(label + " touches an edge")
