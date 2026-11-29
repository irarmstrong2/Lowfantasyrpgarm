extends SceneTree
## GPU review through the real stores, inspect screen, and shared toast/report icon baker.
const IDS := [&"strands_tally", &"dressing", &"commission_seal", &"sorns_apron", &"vanes_thimble"]
var out := "C:/Users/irarm/Documents/Corvasse-review/trade-items"
var failures: Array[String] = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("This review needs a GPU renderer for real item pixels.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.get_node("Campaign").save_path = "user://test_trade_item_ui.json"
	root.get_node("Campaign").new_campaign()
	var items: Node = root.get_node("Items")
	items.spare.clear()
	for id: StringName in IDS:
		if ItemData.is_gear(id): items.spare.append(ItemData.gear(id))
	items.valuables = {&"commission_seal": 2}
	var backdrop := ColorRect.new()
	backdrop.color = Color("202622")
	backdrop.size = Vector2(1600, 900)
	root.add_child(backdrop)
	var stores: UiScreen = load("res://scripts/ui/stores_screen.gd").new()
	root.add_child(stores)
	stores.open(false)
	await _settle()
	await _capture("ui-stores-all-five")
	for i in items.spare.size():
		stores._select(i)
		await _settle()
		await _capture("ui-stores-" + String(items.spare[i].id))
	stores.close()
	await process_frame
	for id: StringName in IDS:
		var inspect: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
		root.add_child(inspect)
		inspect.open(id)
		var view: ItemView = inspect.find_children("*", "SubViewportContainer", true, false)[0]
		view.spin = false
		await _settle()
		_check_icon(view._viewport.get_texture().get_image(), String(id) + " inspect front")
		await _capture("ui-inspect-" + String(id))
		# Turn the same interactive widget halfway; verify the reverse too.
		view._yaw += PI
		view._apply()
		await _settle()
		_check_icon(view._viewport.get_texture().get_image(), String(id) + " inspect reverse")
		await _capture("ui-inspect-" + String(id) + "-reverse")
		inspect.close()
		await process_frame
	var sheet := Control.new()
	sheet.theme = UiTheme.make()
	root.add_child(sheet)
	_label(sheet, "Trade items - actual ItemView and cached 128 / 64 px icons", Vector2(25, 20), Vector2(1550, 40))
	for i in IDS.size():
		var id: StringName = IDS[i]
		var x := i * 320.0
		_label(sheet, ItemData.display_name(id), Vector2(x + 5, 90), Vector2(310, 45))
		var view := ItemView.new(id, Vector2i(300, 300))
		view.spin = false
		view.position = Vector2(x + 10, 240)
		view.size = Vector2(300, 300)
		sheet.add_child(view)
		for pixels in [128, 64]:
			var icon := TextureRect.new()
			icon.texture = ItemView.icon(id, pixels)
			icon.position = Vector2(x + (320 - pixels) / 2.0, 660 if pixels == 128 else 810)
			icon.size = Vector2(pixels, pixels)
			sheet.add_child(icon)
	await _settle()
	for id: StringName in IDS:
		for pixels in [128, 64]:
			var texture := ItemView.icon(id, pixels)
			_check_icon(texture.get_image(), "%s-%d" % [id, pixels])
			texture.get_image().save_png(out.path_join("icon-%s-%d.png" % [id, pixels]))
	await _capture("ui-item-widgets-and-icons")
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("TRADE ITEM UI REVIEW PASSED: stores, five inspect fronts/reverses and ten nonblank unclipped icons; " + out)
	quit(0 if failures.is_empty() else 1)

func _settle() -> void:
	while ItemView._baking or not ItemView._queue.is_empty(): await process_frame
	for frame in 8: await process_frame
	await RenderingServer.frame_post_draw

func _capture(name: String) -> void:
	var error := root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	if error != OK: failures.append("Could not save " + name)

func _check_icon(image: Image, name: String) -> void:
	var visible := 0
	var touches_edge := false
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.1:
				visible += 1
				if x == 0 or y == 0 or x == image.get_width() - 1 or y == image.get_height() - 1: touches_edge = true
	if visible < image.get_width(): failures.append(name + " icon is blank or unreadably small")
	if touches_edge: failures.append(name + " icon is clipped at the viewport edge")

func _label(parent: Node, words: String, at: Vector2, dimensions: Vector2) -> void:
	var label := Label.new()
	label.text = words
	label.position = at
	label.size = dimensions
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", UiTheme.PARCHMENT)
	parent.add_child(label)
