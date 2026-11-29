extends Node3D
## Visible doors observe arrivals without changing the reinforcement or collision code.
const P := preload("res://scripts/fx/art_parts.gd")
static var enabled := true
var doors: Array[Dictionary] = []
var raid: Node3D

static func dress(owner_raid: Node3D) -> Node3D:
	if not enabled: return null
	if owner_raid.district != &"quays": return null
	if owner_raid.has_node("QuaysDoorsArt"): return owner_raid.get_node("QuaysDoorsArt")
	var art := new()
	art.name = "QuaysDoorsArt"
	art.raid = owner_raid
	owner_raid.add_child(art)
	art._build()
	return art

func _build() -> void:
	for cell: Dictionary in raid.layout.cells:
		var template: Dictionary = SectionTemplates.TEMPLATES[cell.template]
		var rows: Array = template.rows
		for row in 8:
			for col in 8:
				if rows[row][col] != "d": continue
				var nearest := Vector2i(-1, -1)
				var distance := INF
				for y in 8:
					for x in 8:
						if rows[y][x] not in "#H": continue
						var gap := Vector2(col-x, row-y).length()
						if gap < distance:
							distance = gap
							nearest = Vector2i(x,y)
				if nearest.x < 0: continue
				var normal := Vector3(col-nearest.x, 0, row-nearest.y).normalized()
				if absf(normal.x) > absf(normal.z): normal = Vector3(signf(normal.x),0,0)
				else: normal = Vector3(0,0,signf(normal.z))
				var wall := RaidGenerator.cell_center(cell.pos) + Vector3(-10.5+nearest.x*3,0,-10.5+nearest.y*3)
				var mount := Node3D.new()
				add_child(mount)
				mount.position = wall + normal * 1.54
				mount.rotation.y = atan2(normal.x,normal.z)
				# The visible figure is smaller than the tile kit. Camera-side wall blocks
				# are half-height, so their doors must fit the same cutaway silhouette.
				var cutaway := RaidGenerator._street_beyond(template, nearest.y, nearest.x)
				var size := 0.56 if cutaway else 0.72
				mount.scale = Vector3(size, size, 1.0)
				P.box(mount,Vector3(1.60,2.35,0.07),Vector3(0,1.17,0),Color("292c29"))
				for x in [-0.82,0.82]: P.box(mount,Vector3(0.12,2.4,0.13),Vector3(x,1.2,0.03),Color("817561"))
				P.box(mount,Vector3(1.78,0.12,0.15),Vector3(0,2.4,0.03),Color("817561"))
				var hinge := Node3D.new()
				mount.add_child(hinge)
				hinge.position.x = -0.75
				for i in 5: P.box(hinge,Vector3(0.29,2.24,0.07),Vector3(0.15+i*0.3,1.14,0.08),Color("5c4936"))
				for y in [0.45,1.85]: P.box(hinge,Vector3(1.48,0.11,0.07),Vector3(0.75,y,0.14),Color("424945"))
				P.ring(hinge,0.07,Vector3(1.27,1.13,0.18),Color("909181")).rotation.x=PI/2
				doors.append({"hinge":hinge,"entry":RaidGenerator.cell_center(cell.pos)+Vector3(-10.5+col*3,0,-10.5+row*3),"angle":0.0})

func _process(delta: float) -> void:
	for door: Dictionary in doors:
		var near := false
		for actor in raid.get_node("Enemies").get_children():
			if actor.global_position.distance_squared_to(door.entry) < 6.25:
				near = true
				break
		door.angle = move_toward(door.angle, -1.25 if near else 0.0,delta*2.8)
		door.hinge.rotation.y = door.angle
