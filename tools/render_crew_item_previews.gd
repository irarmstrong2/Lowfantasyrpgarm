extends SceneTree
## Uses the actual inspect view and asynchronous inventory icon baker for all four tiers.
var out := "user://crew_item_previews"
var prefix := "after"
var only := PackedStringArray()
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--prefix="): prefix = arg.trim_prefix("--prefix=")
		if arg.begins_with("--lines="): only = arg.trim_prefix("--lines=").split(",")
	_run.call_deferred()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var ui := Control.new()
	root.add_child(ui)
	current_scene = ui
	var background := ColorRect.new()
	background.color = Color("202622")
	background.size = Vector2(1600,900)
	ui.add_child(background)
	for line in [&"axe",&"hooks",&"maul",&"cane",&"sword",&"polearm"]:
		if not only.is_empty() and not String(line) in only: continue
		var row := Control.new()
		ui.add_child(row)
		_label(row,"%s · actual inspect view and inventory icons" % String(line).capitalize(),Vector2(28,22),Vector2(1544,45),28)
		for tier in 4:
			var entry := ItemData.gear(line,tier)
			var x := tier*400.0
			_label(row,ItemData.display_name(entry),Vector2(x+10,110),Vector2(380,40),23)
			var view := ItemView.new(entry,Vector2i(380,560))
			view.spin = false
			view.interactive = false
			view.position = Vector2(x+10,170)
			view.size = Vector2(380,560)
			row.add_child(view)
			var icon := TextureRect.new()
			icon.texture = ItemView.icon(entry,96)
			icon.position = Vector2(x+152,750)
			icon.size = Vector2(96,96)
			row.add_child(icon)
		while ItemView._baking or not ItemView._queue.is_empty(): await process_frame
		for frame in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s-%s.png" % [prefix,line]))
		row.queue_free()
		await process_frame
	print("CREW ITEM PREVIEWS RENDERED "+out)
	quit()
func _label(parent: Node,text_value: String,at: Vector2,dimensions: Vector2,points: int) -> void:
	var label := Label.new()
	label.text = text_value
	label.position = at
	label.size = dimensions
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",Color("d6c9ad"))
	parent.add_child(label)
