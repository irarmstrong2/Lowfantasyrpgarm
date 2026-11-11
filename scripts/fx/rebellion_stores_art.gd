extends Node3D
## Approved sacks on the existing stores. The job alone owns opening, rewards and waves.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const GOODS := preload("res://scripts/fx/objective_supply_parts.gd")
const WOOD := Color("514332")
const CORD := Color("554b38")
const FLOUR := Color("b7ae91")
var job: Node
var store: Node3D
var district: StringName
var floor_y := 0.0
var top_art: Node3D
var opened_art: Node3D
var flour: MeshInstance3D
var original_spill: MeshInstance3D

static func dress(for_job: Node, floor_height: Callable) -> Array[Node3D]:
	var result: Array[Node3D]=[]
	if not is_instance_valid(for_job) or for_job.get_script().resource_path!="res://scripts/raid/bread_job.gd": return result
	for original: Node3D in for_job.stores:
		if original.has_node("RebellionStoresArt"):
			result.append(original.get_node("RebellionStoresArt"))
			continue
		var art:=new()
		art.name="RebellionStoresArt"
		art.job=for_job
		art.store=original
		art.district=for_job.raid.district
		art.floor_y=float(floor_height.call(original))
		original.add_child(art)
		art._build()
		# The original synchronous callback was connected when the job built the store.
		original.used.connect(art._on_used)
		art.sync()
		result.append(art)
	return result

func _build() -> void:
	for child in store.get_children():
		if child is MeshInstance3D: child.visible=false
	var top: Node3D=store.get_node("Top")
	for child in top.get_children():
		if child is MeshInstance3D: child.visible=false
	top_art=Node3D.new()
	top_art.name="SealedSacks"
	top.add_child(top_art)
	opened_art=Node3D.new()
	opened_art.name="OpenedContents"
	add_child(opened_art)
	# Same 1.7 x 1.5 m pallet and .14 m top as the original, with visible board joints.
	for x in [-0.68,0.68]:
		P.box(self,Vector3(0.15,0.08,1.48),Vector3(x,0.08,0),WOOD.darkened(0.15))
	for z in [-0.60,-0.30,0.0,0.30,0.60]:
		P.box(self,Vector3(1.70,0.035,0.284),Vector3(0,0.1225,z),WOOD.lightened(0.025 if z>0 else 0))
	var cloth:=Color("82755c")
	var binding:=Color("4a5144")
	if district==&"shambles":
		cloth=Color("706955")
		binding=Color("694a3e")
	elif district==&"lindenhall":
		cloth=Color("91846b")
		binding=Color("435148")
	for x in [-0.4,0.4]:
		for z in [-0.35,0.35]:
			# This front bag opens in place; only its closed version follows Top.
			var parent:Node3D=top_art if x>0 and z>0 else self
			if district==&"lindenhall" and x<0 and z<0:
				_bottle_crate(Vector3(x,0.14,z))
			else:
				var parcel:=GOODS._parcel(parent,Vector3(x,0.35,z),Vector3(0.70,0.42,0.62),cloth.darkened(0.06))
				_bundle_tie(parcel,binding)
	for x in [-0.36,0.36]:
		var sack:=Node3D.new()
		sack.position=Vector3(x,0.48,0)
		sack.scale=Vector3(0.98,0.60,0.98)
		top_art.add_child(sack)
		GOODS._sack(sack,Vector3.ZERO,cloth)
		# A tied paper seal lies against the shoulder, anchored at the neck cord.
		A.bar(top_art,Vector3(x,1.037,0.095),Vector3(x,0.84,0.307),0.012,CORD)
		var tag:=P.box(top_art,Vector3(0.20,0.15,0.024),Vector3(x,0.82,0.322),binding)
		tag.rotation.x=-0.12
		for mark in 2:
			var stroke:=P.box(tag,Vector3(0.019,0.082,0.006),Vector3(-0.036+mark*0.072,0,0.015),cloth.darkened(0.19))
			stroke.rotation.z=0.22
	_open_sack(cloth)
	if district!=&"shambles":
		var size:=Vector2(1.80,1.55) if district!=&"lindenhall" else Vector2(1.10,1.15)
		flour=A.residue(opened_art,Vector3(0.28,floor_y,0.98),size,Color(FLOUR,0.95))
		flour.name="FlourResidue"
		# A shallow dust heap and short slope connect the open mouth to the floor.
		GOODS._lump(opened_art,Vector3(0.40,floor_y+0.026,0.91),Vector3(0.56,0.052,0.46),FLOUR)
		P.panel(opened_art,PackedVector3Array([Vector3(0.22,0.18,0.66),Vector3(0.58,0.18,0.66),Vector3(0.61,floor_y+0.028,0.91),Vector3(0.19,floor_y+0.028,0.91)]),FLOUR)
	else:
		# The Shambles' ration is wrapped salt meat, not flour; reuse the approved parcel.
		GOODS._parcel(opened_art,Vector3(0.40,0.245,0.41),Vector3(0.38,0.12,0.34),Color("735c4b"))
		P.box(opened_art,Vector3(0.045,0.014,0.34),Vector3(0.40,0.312,0.41),CORD)

func _bundle_tie(parcel: Node3D, colour: Color) -> void:
	# Surface-following strips across the flattened upper facets of the cloth bundle.
	P.panel(parcel,PackedVector3Array([Vector3(-0.025,0.211,-0.14),Vector3(0.025,0.211,-0.14),Vector3(0.025,0.211,0.14),Vector3(-0.025,0.211,0.14)]),colour)
	P.panel(parcel,PackedVector3Array([Vector3(-0.025,0.211,0.14),Vector3(0.025,0.211,0.14),Vector3(0.025,0.128,0.292),Vector3(-0.025,0.128,0.292)]),colour)

func _bottle_crate(at: Vector3) -> void:
	var crate:=Node3D.new()
	crate.position=at
	add_child(crate)
	GOODS._crate(crate,Vector3.ZERO,Vector3(0.61,0.30,0.51))
	for side in [-1.0,1.0]:
		var bottle:=Node3D.new()
		bottle.position=Vector3(side*0.15,0.08,0)
		bottle.scale=Vector3.ONE*1.15
		crate.add_child(bottle)
		A.bottle(bottle,Vector3.ZERO,Color("3f5042"))

func _open_sack(cloth: Color) -> void:
	var bag:=Node3D.new()
	bag.name="TornSack"
	bag.position=Vector3(0.4,0.30,0.35)
	opened_art.add_child(bag)
	var builder:=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(-1)
	var rings:Array[PackedVector3Array]=[]
	for row in 3:
		var ring:=PackedVector3Array()
		for i in 8:
			var angle:=TAU*i/8.0
			var width:float=[0.22,0.35,0.25][row]
			var height:float=[0.12,0.16,0.12][row]
			var centre_y:float=[0.0,0.0,-0.025][row]
			ring.append(Vector3(sin(angle)*width,cos(angle)*height+centre_y,[-0.30,0.0,0.30+(0.016 if i%2 else -0.012)][row]))
		rings.append(ring)
	for row in 2:
		for i in 8:
			var next: int=(i+1)%8
			for vertex in [rings[row][i],rings[row][next],rings[row+1][next],rings[row][i],rings[row+1][next],rings[row+1][i]]:
				builder.add_vertex(vertex)
	# The darker closed back is seen through the torn mouth; there is no front cap.
	for i in 8:
		for vertex in [Vector3(0,0,-0.30),rings[0][(i+1)%8],rings[0][i]]:builder.add_vertex(vertex)
	builder.generate_normals()
	var shell:=P.mesh(bag,builder.commit(),Vector3.ZERO,cloth)
	shell.material_override=P.material(cloth,true)
	for side in [-1.0,1.0]:
		P.panel(bag,PackedVector3Array([Vector3(side*0.20,0.05,0.30),Vector3(side*0.25,-0.025,0.30),Vector3(side*0.30,-0.11,0.35),Vector3(side*0.21,-0.08,0.37)]),cloth.lightened(0.04))
	# The split neck cord remains on the cloth rather than becoming a floor object.
	A.bar(bag,Vector3(-0.19,0.065,0.303),Vector3(-0.30,-0.09,0.36),0.011,CORD)

func _on_used(_original: Node3D) -> void:
	sync()

func sync() -> void:
	opened_art.visible=bool(store.spent)
	if not store.spent: return
	for child in store.get_children():
		if not child is MeshInstance3D or not child.mesh is CylinderMesh: continue
		var disc: CylinderMesh=child.mesh
		if is_equal_approx(disc.top_radius,1.1) and is_equal_approx(disc.bottom_radius,1.1) and is_equal_approx(disc.height,0.01) and child.position.is_equal_approx(Vector3(0.2,0.13,0.9)):
			original_spill=child
			original_spill.visible=false
