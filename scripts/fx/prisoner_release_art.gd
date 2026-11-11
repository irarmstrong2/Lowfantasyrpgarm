extends Node3D
## A rescued figure walks a short, checked route. It is still only a visual, never an actor.
const TEMPLATES := preload("res://scripts/raid/section_templates.gd")
const SPEED := 1.5
const INTERIOR := 10.5
const EXITS := [Vector3(0,0,1.2),Vector3(1,0,1),Vector3(-1,0,1),Vector3(1.25,0,0.35),Vector3(-1.25,0,0.35)]
static var enabled := true
var model: Node3D
var route := PackedVector3Array()
var walking := false
var travelled := 0.0
var _raid: Node3D
var _post: Node3D
var _section: Node3D
var _floor_y := 0.0
var _next := 0
var _pending := true
var _nav_wait := 0
var _offscreen := 0.0

static func release(raid: Node3D, puppet: Node3D, post: Node3D, art_parent: Node3D) -> Node3D:
	if not enabled or not is_instance_valid(puppet) or not is_instance_valid(post) or not post.spent: return null
	if puppet.has_meta("prisoner_release"):
		return puppet.get_meta("prisoner_release") as Node3D
	if not is_instance_valid(raid) or not is_instance_valid(art_parent): return null
	var controller := new()
	controller.name = "PrisonerReleaseArt"
	controller.model = puppet
	controller._raid = raid
	controller._post = post
	controller._section = post.get_parent() as Node3D
	controller._floor_y = puppet.global_position.y
	art_parent.add_child(controller)
	# The gameplay callback has queued Man, but has not deleted its children yet.
	# This must happen synchronously in used, before any deferred work or await.
	puppet.reparent(controller,true)
	puppet.set_meta("prisoner_release",controller)
	for cuff in puppet.find_children("PrisonerCuff_*","BoneAttachment3D",true,false): cuff.free()
	puppet.rotation.x = 0.0
	puppet.rotation.z = 0.0
	controller._play("Idle")
	return controller

func _physics_process(delta: float) -> void:
	if not is_instance_valid(model) or not is_instance_valid(_raid):
		queue_free()
		return
	if _pending:
		var region := _raid.get("region") as NavigationRegion3D
		if region and NavigationServer3D.map_get_iteration_id(region.get_navigation_map()) > 0 and NavigationServer3D.map_get_closest_point_owner(region.get_navigation_map(),_post.global_position) == region.get_rid():
			_pending = false
			_plan(region)
		else:
			_nav_wait += 1
			if _nav_wait >= 120: _pending = false
	if walking:
		var remaining := SPEED*delta
		while remaining > 0.0 and _next < route.size():
			var from := model.global_position
			var distance := from.distance_to(route[_next])
			var step := minf(remaining,distance)
			var to := from.move_toward(route[_next],step)
			if not _clear(from,to,_next==0):
				_stop()
				break
			var direction := to-from
			if direction.length_squared() > 0.000001:
				model.rotation.y = atan2(direction.x,direction.z)
			model.global_position = to
			travelled += step
			remaining -= step
			if distance <= step+0.0001: _next += 1
			else: break
		if _next >= route.size(): _stop()
	_retire_when_unseen(delta)

func _plan(region: NavigationRegion3D) -> void:
	var index: int = _raid.sections.find(_section)
	if index < 0: return
	var map := region.get_navigation_map()
	var template: Dictionary = TEMPLATES.TEMPLATES[_raid.layout.cells[index].template]
	var best_score := -INF
	# Try a few forward exits around the post's baked footprint. Never cross its wooden back.
	for exit: Vector3 in EXITS:
		var aim := _post.to_global(exit)
		var start := NavigationServer3D.map_get_closest_point(map,aim)
		if Vector2(start.x-aim.x,start.z-aim.z).length()>0.35 or _post.to_local(start).z<0.2: continue
		if NavigationServer3D.map_get_closest_point_owner(map,start)!=region.get_rid(): continue
		start.y = _floor_y
		if not _inside(start) or not _clear(model.global_position,start,true): continue
		for local: Vector3 in _floor_spots(template):
			var wanted := _section.to_global(local)
			if wanted.distance_to(_post.global_position)<2.5: continue
			var goal := NavigationServer3D.map_get_closest_point(map,wanted)
			if Vector2(goal.x-wanted.x,goal.z-wanted.z).length()>0.35: continue
			if NavigationServer3D.map_get_closest_point_owner(map,goal)!=region.get_rid(): continue
			var path := NavigationServer3D.map_get_path(map,start,goal,true,region.navigation_layers)
			if path.size()<2 or path[-1].distance_to(goal)>0.25: continue
			var candidate := PackedVector3Array([start])
			var length := model.global_position.distance_to(start)
			var safe := true
			for point: Vector3 in path:
				point.y = _floor_y
				if not _inside(point) or NavigationServer3D.map_get_closest_point_owner(map,point)!=region.get_rid():
					safe = false
					break
				if candidate[-1].distance_to(point)<0.02: continue
				if not _clear(candidate[-1],point,false):
					safe = false
					break
				length += candidate[-1].distance_to(point)
				candidate.append(point)
			if not safe or length<3.5 or length>10.5: continue
			var distance_from_player := goal.distance_to(_raid.player.global_position)
			var score := -absf(length-7.0)+distance_from_player*0.18
			if length>=6.0 and length<=8.0: score += 100.0
			if score > best_score:
				best_score = score
				route = candidate
	if route.is_empty(): return
	walking = true
	_play("Walking_A")

func _floor_spots(template: Dictionary) -> Array[Vector3]:
	# Object-placement spots require clear neighbouring tiles and omit doorway lanes.
	# A walking figure can use ordinary floor: the navmesh and swept capsule below
	# still check the actual route, including the newer street fixtures.
	var spots: Array[Vector3] = []
	for row in range(1,7):
		for column in range(1,7):
			if template.rows[row][column] in [".","s","r","x","O"]:
				spots.append(Vector3(-12.0+3.0*(column+0.5),0,-12.0+3.0*(row+0.5)))
	return spots

func _inside(at: Vector3) -> bool:
	var local := _section.to_local(at)
	return absf(local.x)<=INTERIOR and absf(local.z)<=INTERIOR

func _clear(from: Vector3,to: Vector3,leaving_post: bool) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.23
	capsule.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1 # Existing static world only; this adds no collision of its own.
	query.transform = Transform3D(Basis.IDENTITY,from+Vector3(0,0.85,0))
	if leaving_post and _post is CollisionObject3D: query.exclude = [(_post as CollisionObject3D).get_rid()]
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(query,1).is_empty(): return false
	query.motion = to-from
	var hit := space.cast_motion(query)
	return hit.size()==2 and hit[0]>=0.9999

func _play(clip: String) -> void:
	model._tree.active = false
	model._player.play(clip)

func _stop() -> void:
	walking = false
	_play("Idle")

func _retire_when_unseen(delta: float) -> void:
	# Headless tests and absent cameras keep the puppet until its owning raid exits.
	if DisplayServer.get_name()=="headless": return
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	var bounds := AABB(model.global_position+Vector3(-0.65,-0.05,-0.65),Vector3(1.3,1.95,1.3))
	var behind := 0
	var projected := Rect2()
	for i in 8:
		var corner := bounds.get_endpoint(i)
		if camera.is_position_behind(corner):
			behind += 1
			continue
		var screen := camera.unproject_position(corner)
		if i==0: projected = Rect2(screen,Vector2.ZERO)
		else: projected = projected.expand(screen)
	var hidden := behind==8 or (behind==0 and not camera.get_viewport().get_visible_rect().grow(32).intersects(projected))
	_offscreen = _offscreen+delta if hidden else 0.0
	if _offscreen >= 0.3: queue_free()
