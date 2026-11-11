extends SceneTree
## Garment-only item assets from the approved worn outfits. No redesign or live rig is exported.
const DEST := "res://assets/items/crew_armour"
var out := "C:/Users/irarm/Documents/Corvasse-review/armour-items-2026-11-10"
var render_only := false
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg == "--render-only": render_only = true
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Armour pose baking and ItemView evidence require the real renderer; run without --headless.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var camp: Node = root.get_node("Campaign")
	camp.save_path = "user://armour_items_review_%d.json" % Time.get_ticks_usec()
	camp.new_campaign()
	if not render_only:
		DirAccess.make_dir_recursive_absolute(DEST)
		await _export()
	await _review()
	if FileAccess.file_exists(camp.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(camp.save_path))
	print("ARMOUR ITEM PREVIEWS COMPLETE ",out)
	quit()

func _export() -> void:
	var items: Node = root.get_node("Items")
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	for line in [&"jack",&"leathers"]:
		for tier in 4:
			items.wearing("brenner").armour = ItemData.gear(line,tier)
			items.changed.emit()
			await process_frame
			await process_frame
			var model: Node3D = player.model
			model._tree.active = false
			model._player.play("Idle")
			model._player.seek(0.0,true)
			model._player.pause()
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var garment := Node3D.new()
			garment.name = String(line).capitalize()+"Tier"+str(tier)
			var selected: Array[MeshInstance3D] = []
			var instance: Node = model._instance
			selected.append(instance.find_child("Knight_Body",true,false))
			if line == &"jack":
				var cape := instance.find_child("Knight_Cape",true,false) as MeshInstance3D
				if cape.is_visible_in_tree(): selected.append(cape)
				_select_meshes(instance.find_child("BrennerEquipment",true,false),selected)
				for shoulder in instance.find_children("BrennerShoulder","Node3D",true,false): _select_meshes(shoulder,selected)
			else:
				# Inventory busts omit the head-height hood; retain the worn collar/cowl and torso layers.
				_select_meshes(instance.find_child("BrennerLeatherLayers",true,false),selected)
			for source: MeshInstance3D in selected:
				if source == null or not source.is_visible_in_tree(): continue
				var baked := MeshInstance3D.new()
				baked.name = "Garment_"+String(source.name).validate_node_name()
				# Bake deformation only; preserve each part's local shader coordinates and fitted placement.
				baked.mesh = source.bake_mesh_from_current_skeleton_pose() if source.skin != null else source.mesh
				assert(baked.mesh != null,"The approved source garment must bake successfully")
				baked.transform = model.global_transform.affine_inverse()*source.global_transform
				baked.material_override = source.material_override
				for surface in baked.mesh.get_surface_count():
					baked.set_surface_override_material(surface,source.get_active_material(surface))
				garment.add_child(baked)
				baked.owner = garment
			assert(garment.get_child_count() > 0)
			var packed := PackedScene.new()
			assert(packed.pack(garment) == OK)
			assert(ResourceSaver.save(packed,DEST.path_join("%s_%d.scn" % [line,tier]),ResourceSaver.FLAG_COMPRESS) == OK)
			print("ARMOUR EXPORTED ",line," tier=",tier," static pieces=",garment.get_child_count())
			garment.free()
	player.queue_free()
	await process_frame

func _select_meshes(node: Node,selection: Array[MeshInstance3D]) -> void:
	if node == null: return
	if node is MeshInstance3D: selection.append(node)
	for mesh: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		if mesh not in selection: selection.append(mesh)

func _review() -> void:
	var screen := Control.new()
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("252b28")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(background)
	for line in [&"jack",&"leathers"]:
		var page := Control.new()
		screen.add_child(page)
		_label(page,"Heavy armour · approved worn shapes in ItemView" if line == &"jack" else "Outlaw's leathers · approved worn shapes in ItemView",Vector2(24,14),27)
		var views: Array[ItemView] = []
		# Retain the original before images after metadata is wired; never relabel new art as old.
		var is_stock := not ItemData.model_path(ItemData.gear(line,0)).begins_with(DEST)
		for row in 2:
			_label(page,"Before · stock item models" if row == 0 and is_stock else ("After · approved garment assets" if row == 1 else "Current integrated item models"),Vector2(24,52+row*410),20)
			for tier in 4:
				var view := ItemView.new(ItemData.gear(line,tier) if row == 0 else null,Vector2i(340,340))
				view.spin = false
				view.interactive = false
				view.position = Vector2(35+tier*390,78+row*410)
				view.size = Vector2(340,340)
				page.add_child(view)
				if row == 1: _show_asset(view,line,tier)
				_label(page,ItemData.display_name(ItemData.gear(line,tier)),Vector2(35+tier*390,421+row*410),18)
				views.append(view)
		for frame in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(String(line)+("-comparison.png" if is_stock else "-integrated.png")))
		for tier in 4:
			views[tier+4]._viewport.get_texture().get_image().save_png(out.path_join("%s_%d-inspect.png" % [line,tier]))
		page.queue_free()
		await process_frame
		for tier in 4:
			var icon := ItemView.new(null,Vector2i(128,128))
			icon.spin = false
			icon.interactive = false
			icon.size = Vector2(128,128)
			icon._distance = 2.0
			screen.add_child(icon)
			_show_asset(icon,line,tier)
			for frame in 4: await process_frame
			await RenderingServer.frame_post_draw
			icon._viewport.get_texture().get_image().save_png(out.path_join("%s_%d-icon.png" % [line,tier]))
			icon.queue_free()
			await process_frame
	screen.queue_free()
	await process_frame

func _show_asset(view: ItemView,line: StringName,tier: int) -> void:
	var asset: Node3D = load(DEST.path_join("%s_%d.scn" % [line,tier])).instantiate()
	var item := Node3D.new()
	item.add_child(asset)
	# Exactly the normal ItemModel fitting and ItemView camera/light, with an explicit asset until wiring.
	ItemModel._fit(item,asset)
	view._pivot.add_child(item)
	view._apply()

func _label(parent: Control,text: String,at: Vector2,size: int) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size",size)
	label.modulate = Color("d5c9ad")
	parent.add_child(label)
