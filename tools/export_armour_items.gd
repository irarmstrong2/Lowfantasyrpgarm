extends SceneTree
## Garment-only item assets from the approved worn outfits. No redesign or live rig is exported.
const DEST := "res://assets/items/crew_armour"
var out := "C:/Users/irarm/Documents/Corvasse-review/armour-items-2026-11-10"
var render_only := false
var early_jacks_only := false
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg == "--render-only": render_only = true
		if arg == "--early-jacks-only": early_jacks_only = true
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
			if early_jacks_only and (line != &"jack" or tier > 1): continue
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
				if line == &"jack" and tier < 2 and source.name == "Knight_Body":
					baked.mesh = _early_jack_cloth(baked.mesh)
				baked.transform = model.global_transform.affine_inverse()*source.global_transform
				baked.material_override = source.material_override
				for surface in baked.mesh.get_surface_count():
					baked.set_surface_override_material(surface,source.get_active_material(surface))
				garment.add_child(baked)
				baked.owner = garment
			if line == &"jack" and tier < 2: _rope_belt(garment,tier)
			assert(garment.get_child_count() > 0)
			var packed := PackedScene.new()
			assert(packed.pack(garment) == OK)
			assert(ResourceSaver.save(packed,DEST.path_join("%s_%d.scn" % [line,tier]),ResourceSaver.FLAG_COMPRESS) == OK)
			print("ARMOUR EXPORTED ",line," tier=",tier," static pieces=",garment.get_child_count())
			garment.free()
	player.queue_free()
	await process_frame


func _early_jack_cloth(source: ArrayMesh) -> ArrayMesh:
	# Preview-only copy. The worn Knight, its cached cast-off mesh and materials
	# are never modified. Keep the structural waist surface, dyed as cloth.
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface).duplicate(true)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var original_uv := uv.duplicate()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		var cloth_points := {}
		var medal_points := {}
		for offset in range(0,indices.size(),3):
			var cell := Vector2i(floori(original_uv[indices[offset]].x*8),floori(original_uv[indices[offset]].y*4))
			for corner in 3:
				var index: int = indices[offset+corner]
				var point := vertices[index].snapped(Vector3.ONE*0.00001)
				if cell == Vector2i(3,0): cloth_points[point] = index
				if cell == Vector2i(0,1): medal_points[point] = true
				if cell == Vector2i(6,0): uv[index].x = (3.0+fposmod(original_uv[index].x*8,1.0))/8.0
			if cell in [Vector2i(0,1),Vector2i(1,1),Vector2i(2,1)]: continue
			for corner in 3: kept.append(indices[offset+corner])
		# Four existing cloth corners bound the small opening beneath the medal.
		# Reuse their exact positions, UVs and normals to close it flush with the chest.
		var rim: Array[int] = []
		var centre := Vector3.ZERO
		for point in medal_points:
			if cloth_points.has(point):
				rim.append(cloth_points[point])
				centre += vertices[cloth_points[point]]
		assert(rim.size()==4,"The stock medal must meet the expected four cloth corners")
		centre /= 4.0
		rim.sort_custom(func(a: int,b: int) -> bool: return atan2(vertices[a].y-centre.y,vertices[a].x-centre.x)<atan2(vertices[b].y-centre.y,vertices[b].x-centre.x))
		kept.append_array(PackedInt32Array([rim[0],rim[2],rim[1],rim[0],rim[3],rim[2]]))
		arrays[Mesh.ARRAY_INDEX] = kept
		arrays[Mesh.ARRAY_TEX_UV] = uv
		result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
		result.surface_set_material(surface,source.surface_get_material(surface))
	return result


func _rope_belt(garment: Node3D,tier: int) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("695b46") if tier==0 else Color("7c6c50")
	material.roughness = 1.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two coarse strands follow the existing waist, rather than widening the torso.
	for strand in 2:
		for segment in 64:
			for facet in 5:
				var points: Array[Vector3] = []
				for corner in [[0,0],[1,0],[1,1],[0,1]]:
					var angle: float = TAU*(segment+corner[0])/64.0
					var twist: float = angle*12.0+strand*PI
					var around: float = TAU*(facet+corner[1])/5.0
					var radial := Vector3(cos(angle),0,sin(angle))
					var middle := Vector3(0.382*cos(angle),0.563,-0.004+0.334*sin(angle))
					middle += 0.011*(radial*cos(twist)+Vector3.UP*sin(twist))
					points.append(middle+0.012*(radial*cos(around)+Vector3.UP*sin(around)))
				for index in [0,1,2,0,2,3]: tool.add_vertex(points[index])
	tool.generate_normals()
	var belt := MeshInstance3D.new()
	belt.name = "PreviewRopeBelt"
	belt.mesh = tool.commit()
	belt.material_override = material
	garment.add_child(belt)
	belt.owner = garment
	var knot := MeshInstance3D.new()
	knot.name = "PreviewRopeKnot"
	var loop := TorusMesh.new()
	loop.inner_radius = 0.018
	loop.outer_radius = 0.044
	loop.rings = 12
	loop.ring_segments = 5
	knot.mesh = loop
	knot.position = Vector3(0.09,0.558,0.338)
	knot.rotation.x = PI*0.5
	knot.scale.x = 0.8
	knot.material_override = material
	garment.add_child(knot)
	knot.owner = garment
	for index in 2:
		var tail := MeshInstance3D.new()
		tail.name = "PreviewRopeEnd%d" % index
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.012
		cylinder.bottom_radius = 0.010
		cylinder.height = 0.105 if index==0 else 0.08
		cylinder.radial_segments = 6
		tail.mesh = cylinder
		tail.position = Vector3(0.068+0.04*index,0.49+0.012*index,0.34)
		tail.rotation.z = -0.17 if index==0 else 0.14
		tail.material_override = material
		garment.add_child(tail)
		tail.owner = garment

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
		if early_jacks_only and line != &"jack": continue
		var page := Control.new()
		screen.add_child(page)
		_label(page,"Heavy armour · approved worn shapes in ItemView" if line == &"jack" else "Outlaw's leathers · approved worn shapes in ItemView",Vector2(24,14),27)
		var views: Array[ItemView] = []
		# Retain the original before images after metadata is wired; never relabel new art as old.
		var is_stock := not ItemData.model_path(ItemData.gear(line,0)).begins_with(DEST)
		for row in 2:
			_label(page,"Before · stock item models" if row == 0 and is_stock else ("After · approved garment assets" if row == 1 else "Current integrated item models"),Vector2(24,52+row*410),20)
			for tier in (2 if early_jacks_only else 4):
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
		for tier in (2 if early_jacks_only else 4):
			views[tier+(2 if early_jacks_only else 4)]._viewport.get_texture().get_image().save_png(out.path_join("%s_%d-inspect.png" % [line,tier]))
		page.queue_free()
		await process_frame
		for tier in (2 if early_jacks_only else 4):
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
