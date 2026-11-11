extends Node3D
## Static rack dressing. Original Arms and Bar parents own the opening visibility.
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const BILL := preload("res://assets/items/crew_weapons/polearm_0.scn")
const WOOD := Color("584633")
const HAFT := Color("726048")
const IRON := Color("454a46")
const STEEL := Color("818277")
var job: Node
var rack: Node3D
var district: StringName
var frame: Node3D
var arms_art: Node3D
var bar_art: Node3D
var weapons: Array[Node3D]=[]

static func dress(for_job: Node) -> Array[Node3D]:
	var result: Array[Node3D]=[]
	if not is_instance_valid(for_job) or for_job.get_script().resource_path!="res://scripts/raid/armoury_job.gd": return result
	for original: Node3D in for_job.racks:
		if original.has_node("RebellionRacksArt"):
			result.append(original.get_node("RebellionRacksArt"))
			continue
		var art:=new()
		art.name="RebellionRacksArt"
		art.job=for_job
		art.rack=original
		art.district=for_job.raid.district
		original.add_child(art)
		art._build()
		result.append(art)
	return result

func _build() -> void:
	for original in rack.get_children():
		if original is MeshInstance3D: original.visible=false
	var arms:Node3D=rack.get_node("Arms")
	var bar:Node3D=rack.get_node("Bar")
	for parent in [arms,bar]:
		for original in parent.get_children():
			if original is MeshInstance3D: original.visible=false
	frame=Node3D.new()
	frame.name="RackFrame"
	add_child(frame)
	arms_art=Node3D.new()
	arms_art.name="RackWeapons"
	arms.add_child(arms_art)
	bar_art=Node3D.new()
	bar_art.name="RackChain"
	bar.add_child(bar_art)
	# Retain the original post and crossbar silhouette inside the same collision footprint.
	for x in [-0.95,0.95]:
		P.box(frame,Vector3(0.12,1.8,0.12),Vector3(x,0.9,0),WOOD.darkened(0.10))
		for y in [0.30,1.62]:
			P.box(frame,Vector3(0.145,0.13,0.15),Vector3(x,y,0),IRON)
			var peg:=P.cylinder(frame,0.023,0.018,Vector3(x,y,0.082),IRON.lightened(0.12))
			peg.rotation.x=PI/2
	for y in [0.30,1.62]:
		# Slightly behind the front hafts, so they rest against rather than pass through the rail.
		P.box(frame,Vector3(2.0,0.10,0.08),Vector3(0,y,-0.02),WOOD)
		for x in [-0.72,0.52]:
			P.box(frame,Vector3(0.21,0.012,0.006),Vector3(x,y-0.025,0.023),WOOD.darkened(0.32))
	if district==&"outer_ward":
		for i in 5:
			if i%2==0: _bill((i-2)*0.315,0.14 if i==2 else -0.14)
			else: _pike((i-2)*0.315,0.05)
	else:
		for i in 5: _pike(-0.70+i*0.35,0.05)
	_chain()
	_lock()

func _pike(x: float,z: float) -> void:
	var weapon:=Node3D.new()
	weapon.name="Pike%d"%weapons.size()
	weapon.set_meta(&"kind",&"pike")
	weapon.position=Vector3(x,0,z)
	arms_art.add_child(weapon)
	weapons.append(weapon)
	A.bar(weapon,Vector3(0,0.06,0),Vector3(0,1.81,0),0.024,HAFT)
	P.cylinder(weapon,0.031,0.12,Vector3(0,0.12,0),IRON)
	P.cylinder(weapon,0.036,0.11,Vector3(0,1.765,0),IRON)
	var point:=CylinderMesh.new()
	point.top_radius=0
	point.bottom_radius=0.085
	point.height=0.28
	point.radial_segments=4
	var blade:=P.mesh(weapon,point,Vector3(0,1.90,0),STEEL)
	blade.rotation.y=PI/4

func _bill(x: float,z: float) -> void:
	var weapon:Node3D=BILL.instantiate()
	weapon.name="Bill%d"%weapons.size()
	weapon.set_meta(&"kind",&"bill")
	# Existing approved bill: local y [-1,1.35], x [-.5,.431012], z [-.085,.085].
	# Uniform fitting retains every mesh/material and puts the butt at .08, tip at 2.04.
	var fitted_scale:=1.96/2.35
	weapon.scale=Vector3.ONE*fitted_scale
	weapon.position=Vector3(x,0.08+fitted_scale,z)
	arms_art.add_child(weapon)
	weapons.append(weapon)

func _chain() -> void:
	# Alternating linked planes read as chain instead of the original solid locking bar.
	for i in 25:
		var t:float=i/24.0
		var link:=P.ring(bar_art,0.044,Vector3(lerpf(-0.94,0.94,t),1.0-sin(t*PI)*0.055,0.18),IRON.lightened(0.10))
		link.scale=Vector3(1.20,0.80,0.76)
		link.rotation.x=PI/2 if i%2==0 else 0.0

func _lock() -> void:
	var lock:=Node3D.new()
	lock.name="Padlock"
	lock.position=Vector3(0.3,0.82,0.18)
	bar_art.add_child(lock)
	P.box(lock,Vector3(0.18,0.20,0.10),Vector3.ZERO,IRON.lightened(0.12))
	var shackle:=P.ring(lock,0.067,Vector3(0,0.12,0),IRON.lightened(0.18))
	shackle.rotation.x=PI/2
	shackle.scale=Vector3(0.8,1.0,1.15)
	var keyhole:=P.cylinder(lock,0.016,0.004,Vector3(0,0.015,0.052),Color("252824"))
	keyhole.rotation.x=PI/2
	P.box(lock,Vector3(0.014,0.035,0.004),Vector3(0,-0.005,0.052),Color("252824"))
