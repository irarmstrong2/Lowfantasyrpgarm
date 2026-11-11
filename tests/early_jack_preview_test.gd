extends SceneTree
## The two private inventory meshes stay closed and fitted; the worn Knight stays original.
var failures: Array[String] = []
var preserve_path := ""
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--preserve="): preserve_path = arg.trim_prefix("--preserve=")
	_run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://early_jack_preview_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	var items: Node = root.get_node("Items")
	items.reset()
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var stock: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var stock_body: MeshInstance3D = stock.find_child("Knight_Body",true,false)
	for tier in 2:
		items.wearing("brenner").armour = ItemData.gear(&"jack",tier)
		items.changed.emit()
		await process_frame
		var worn: MeshInstance3D = player.model.find_child("Knight_Body",true,false)
		_expect(worn.skin==stock_body.skin and worn.get_meta("castoff_original_mesh")==stock_body.mesh,"The worn tunic keeps its original stock mesh and skin reference")
		var worn_cells := _cells(worn.mesh)
		for cell in [Vector2i(0,1),Vector2i(1,1),Vector2i(2,1),Vector2i(6,0)]:
			_expect(worn_cells.has(cell),"Preview correction does not remove or repaint the worn medal, ribbon, buckle or belt")
		var item: Node3D = load("res://assets/items/crew_armour/jack_%d.scn" % tier).instantiate()
		var body: MeshInstance3D = item.get_node("Garment_Knight_Body")
		var preview_cells := _cells(body.mesh)
		for cell in [Vector2i(0,1),Vector2i(1,1),Vector2i(2,1),Vector2i(6,0)]:
			_expect(not preview_cells.has(cell),"Early preview no longer draws the stock medal, ribbon, buckle or leather waist")
		_expect(body.mesh!=worn.mesh and body.skin==null,"The preview is a private static mesh")
		for spot in [Vector2(-0.20,0.98),Vector2(-0.18,0.97),Vector2(-0.18,1.0),Vector2(-0.20,1.0)]:
			var hits := _hits(body.mesh,Vector3(spot.x,spot.y,1),Vector3(spot.x,spot.y,-1))
			var front := -INF
			for hit in hits: front=maxf(front,hit.z)
			_expect(front>0.18 and front<0.26,"Cloth closes the medal opening at the original chest depth, without a floating cover")
		for x in [-0.34,-0.2,0.0,0.2,0.34]:
			var hits := _hits(body.mesh,Vector3(x,0.56,1),Vector3(x,0.56,-1))
			_expect(hits.any(func(hit: Vector3) -> bool: return hit.z>0.1) and hits.any(func(hit: Vector3) -> bool: return hit.z< -0.1),"Structural cloth closes both front and back of the waist")
		var rope: MeshInstance3D = item.get_node("PreviewRopeBelt")
		var torso := body.mesh.get_aabb().grow(0.001)
		for part: MeshInstance3D in item.find_children("PreviewRope*","MeshInstance3D",true,false):
			_expect(torso.encloses(part.transform*part.mesh.get_aabb()),"Rope, knot and ends stay within the original garment bounds")
			_expect(part.owner==item and part.skin==null and part.get_script()==null,"Rope is self-contained item geometry")
		var centre := Vector3(0,0.563,-0.004)
		for angle_index in 8:
			var angle := TAU*angle_index/8.0
			var end := centre+Vector3(cos(angle),0,sin(angle))*0.8
			var cloth_hits := _hits(body.mesh,centre,end)
			var rope_hits := _hits(rope.mesh,centre,end)
			_expect(not cloth_hits.is_empty() and not rope_hits.is_empty(),"Cloth and rope cover every sampled side of the waist")
			if cloth_hits.is_empty() or rope_hits.is_empty(): continue
			var surface := 0.0
			var nearest := INF
			var farthest := 0.0
			for hit in cloth_hits: surface=maxf(surface,hit.distance_to(centre))
			for hit in rope_hits:
				nearest=minf(nearest,hit.distance_to(centre))
				farthest=maxf(farthest,hit.distance_to(centre))
			_expect(nearest<=surface+0.015 and farthest>=surface-0.01,"Rope touches the existing waist rather than floating or disappearing inside it")
		item.free()
	if preserve_path!="":
		var protected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(preserve_path))
		for path: String in protected:
			_expect(FileAccess.get_sha256("res://"+path).to_upper()==str(protected[path]).to_upper(),"Protected asset/source is byte-for-byte unchanged: "+path)
	stock.free()
	player.queue_free()
	await process_frame
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: printerr("FAIL: "+failure)
	if failures.is_empty(): print("EARLY JACK PREVIEW TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _cells(mesh: ArrayMesh) -> Dictionary:
	var cells := {}
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		for index in arrays[Mesh.ARRAY_INDEX]:
			var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][index]
			cells[Vector2i(floori(uv.x*8),floori(uv.y*4))] = true
	return cells
func _hits(mesh: ArrayMesh,from: Vector3,to: Vector3) -> Array[Vector3]:
	var hits: Array[Vector3] = []
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty():
			for index in vertices.size(): indices.append(index)
		for offset in range(0,indices.size(),3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(from,to,vertices[indices[offset]],vertices[indices[offset+1]],vertices[indices[offset+2]])
			if hit!=null: hits.append(hit)
	return hits
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
