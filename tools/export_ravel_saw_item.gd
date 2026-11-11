extends SceneTree
## Reuse the physician's approved in-hand saw as an item asset. No item metadata is changed.
const DEST := "res://assets/items/crew_weapons/saw_0.scn"
var out := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out=arg.trim_prefix("--out=")
	_run.call_deferred()

func _run() -> void:
	var campaign:Node=root.get_node("Campaign")
	campaign.save_path="user://ravel_saw_export_%d.json"%Time.get_ticks_usec()
	var items:Node=root.get_node("Items")
	items.reset()
	items.outfit("ravel")
	var player:Node3D=load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	player.set_crew("ravel")
	var baseline:Array=[]
	var model:=Node3D.new()
	model.name="RavelApprovedBoneSaw"
	for tier in 4:
		items.wearing("ravel").weapon=ItemData.gear(&"sword",tier)
		items.changed.emit()
		await process_frame
		await process_frame
		var held:=player.model._instance.find_child("1H_Wand",true,false) as MeshInstance3D
		assert(held!=null and held.visible,"Ravel's primary bone saw must be visible on the real hand slot")
		var geometry:=_signature(held,true)
		if tier==0:
			baseline=geometry
			var copy:=held.duplicate() as MeshInstance3D
			copy.name="ApprovedSaw"
			copy.transform=Transform3D.IDENTITY
			model.add_child(copy)
			_clean(copy,model)
		else:
			assert(geometry==baseline,"The primary saw already has tier changes; do not silently flatten them")
	assert(model.find_children("*","MeshInstance3D",true,false).size()==7,"Expected original handle, blade and five teeth")
	var packed:=PackedScene.new()
	assert(packed.pack(model)==OK)
	DirAccess.make_dir_recursive_absolute(DEST.get_base_dir())
	assert(ResourceSaver.save(packed,DEST,ResourceSaver.FLAG_COMPRESS)==OK)
	var reloaded:Node3D=load(DEST).instantiate()
	assert(_signature(reloaded.get_child(0),true)==baseline,"Export must preserve every original mesh and material")
	for node in reloaded.find_children("*","Node",true,false):
		assert(node.get_script()==null,"Item scenes contain no controllers")
		if node is MeshInstance3D:assert(node.material_overlay==null,"No character hit-flash overlay in the item")
	reloaded.free()
	model.free()
	player.queue_free()
	await process_frame
	items.reset()
	print("RAVEL SAW EXPORTED: 7 approved meshes, same source geometry/materials at tiers 0-3, no controllers or overlays")
	if not out.is_empty():await _render()
	if FileAccess.file_exists(campaign.save_path):DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	quit()

func _clean(node:Node,owner_root:Node)->void:
	node.owner=owner_root
	node.set_script(null)
	if node is MeshInstance3D:
		assert(node.skin==null,"Held saw should not contain skinned geometry")
		node.material_overlay=null
	for child in node.get_children():_clean(child,owner_root)

func _signature(node:Node,skip_root_transform:=false)->Array:
	var result:Array=[]
	if node is MeshInstance3D:
		var geometry:Array=[]
		var materials:Array=[]
		for surface in node.mesh.get_surface_count():
			geometry.append(node.mesh.surface_get_arrays(surface))
			var material:Material=node.get_active_material(surface)
			assert(material is BaseMaterial3D,"Approved saw uses its original matte materials")
			materials.append([material.albedo_color,material.roughness,material.metallic,material.albedo_texture.resource_path if material.albedo_texture else ""])
		result.append([geometry,materials,Transform3D.IDENTITY if skip_root_transform else node.transform])
	for child in node.get_children():result.append_array(_signature(child))
	return result

func _render()->void:
	DirAccess.make_dir_recursive_absolute(out)
	var canvas:=Control.new()
	root.add_child(canvas)
	current_scene=canvas
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background:=ColorRect.new()
	background.color=Color("20231f")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(background)
	_label(canvas,"MASTER RAVEL — APPROVED BONE SAW",Vector2(65,35),32)
	_label(canvas,"Original equipped geometry in the game's item viewer",Vector2(65,83),22)
	_view(canvas,Vector2(75,150),Vector2i(650,650))
	for tier in 4:
		var at:=Vector2(850+(tier%2)*290,175+(tier/2)*290)
		_view(canvas,at,Vector2i(240,240))
		_label(canvas,["Rusted","Issue","Forged","Masterwork"][tier],at+Vector2(24,243),22)
	_label(canvas,"One approved saw across all four tiers. Shared sword metadata unchanged.",Vector2(65,840),22)
	for frame in 12:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("ravel-saw-item-view.png"))
	print("RAVEL SAW ITEMVIEW RENDERED "+out)
	canvas.queue_free()
	await process_frame

func _view(parent:Control,at:Vector2,pixels:Vector2i)->void:
	# The current viewer has no per-crew model override. Use its real lighting, camera,
	# drag/zoom stage and ItemModel normalization, injecting this isolated review asset.
	var view:=ItemView.new(null,pixels)
	view.spin=false
	view.position=at
	view.size=Vector2(pixels)
	parent.add_child(view)
	var item_root:=Node3D.new()
	var saw:Node3D=load(DEST).instantiate()
	item_root.add_child(saw)
	ItemModel._fit(item_root,saw)
	view._pivot.add_child(item_root)
	view._apply()

func _label(parent:Control,words:String,at:Vector2,point_size:int)->void:
	var label:=Label.new()
	label.text=words
	label.position=at
	label.add_theme_font_size_override("font_size",point_size)
	label.add_theme_color_override("font_color",Color("dfd3b9"))
	parent.add_child(label)
