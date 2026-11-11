extends SceneTree
## Replacements stay on existing animated grips, preserve stock anatomy and gameplay profiles.
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var art: Script = load("res://scripts/fx/enemy_duellist_pavisier_art.gd")
	var stock: Node = load("res://assets/characters/Knight.glb").instantiate()
	var stock_head := stock.find_child("Knight_Head",true,false) as MeshInstance3D
	var stock_skeleton := stock.find_child("Skeleton3D",true,false) as Skeleton3D
	for kind in [&"duellist",&"pavisier"]:
		var actor: Node3D = load("res://scenes/enemies/%s.tscn" % kind).instantiate()
		var actions: Dictionary = actor.melee_actions.duplicate(true)
		var collisions := actor.find_children("*","CollisionShape3D",true,false).size()
		root.add_child(actor)
		actor.set_physics_process(false)
		actor.bt_player.active = false
		art.apply(actor.model,kind)
		await process_frame
		var model: Node3D = actor.model
		var instance: Node = model._instance
		var skeleton := instance.find_child("Skeleton3D",true,false) as Skeleton3D
		var head := instance.find_child("Knight_Head",true,false) as MeshInstance3D
		_expect(head.mesh == stock_head.mesh and head.skin == stock_head.skin,"The stock Knight head and weights stay intact: "+String(kind))
		_expect(skeleton.get_bone_count() == stock_skeleton.get_bone_count(),"Original skeleton retained")
		for bone in skeleton.get_bone_count():
			_expect(skeleton.get_bone_rest(bone) == stock_skeleton.get_bone_rest(bone),"Original rest proportions retained")
		var sword := instance.find_child("1H_Sword",true,false) as MeshInstance3D
		var shield := instance.find_child("Rectangle_Shield",true,false) as MeshInstance3D
		var replacement: Node3D
		if kind == &"duellist":
			replacement = instance.find_child("DuellistFencingBlade",true,false)
			_expect(replacement.get_parent() == sword.get_parent() and replacement.transform == sword.transform,"Fencer blade uses the original sword grip")
			_expect(not sword.visible and not shield.visible,"Duellist has only the thin held blade")
			_expect(instance.find_child("DuellistLongCoat",true,false) != null,"Duellist wears his split long coat")
			_expect(not instance.find_child("Knight_Helmet",true,false).visible,"Duellist stays bare headed")
			var material := head.material_override as ShaderMaterial
			_expect(material != null and material.get_shader_parameter("skin") == Color("b49b86"),"Dark faction tint no longer blackens exposed face")
		else:
			replacement = instance.find_child("VarnPavise",true,false)
			_expect(replacement.get_parent() == shield.get_parent(),"Pavise uses original animated shield hand")
			_expect(not shield.visible and sword.visible,"Only pavise replaces shield; stock sword retained")
			_expect(instance.find_child("Knight_Helmet",true,false).visible,"Varn helmet remains unchanged")
			var bounds := AABB()
			for mesh: MeshInstance3D in replacement.find_children("*","MeshInstance3D",true,false):
				var local_bounds: AABB = replacement.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
				bounds = bounds.merge(local_bounds)
			_expect(bounds.size.y > 2.0 and bounds.size.y < 2.3,"Pavise is nearly the Knight's height")
			var guard := instance.find_child("PavisierGuardArt",true,false)
			_expect(guard != null,"Pavisier's existing front block receives a visible guard pose")
			for state in [actor.State.ACTIVE,actor.State.ACTION,actor.State.STAGGER,actor.State.DEAD]:
				actor.state = state
				await process_frame
				_expect(model._guard_target == (1.0 if state == actor.State.ACTIVE else 0.0),"Pavise guard follows gameplay state without changing it")
				_expect(actor.state == state,"Art observer leaves combat state unchanged")
			actor.state = actor.State.ACTIVE
		var child_count := instance.find_children("*","Node3D",true,false).size()
		art.apply(model,kind)
		_expect(instance.find_children("*","Node3D",true,false).size() == child_count,"Repeated dressing never duplicates parts")
		model._tree.active = false
		var initial: Transform3D = replacement.global_transform
		model._player.play("1H_Melee_Attack_Stab")
		model._player.seek(0.30,true)
		model._player.pause()
		await process_frame
		await process_frame
		_expect(not replacement.global_transform.is_equal_approx(initial),"Equipment follows the existing attack pose: "+String(kind))
		_expect(actor.melee_actions == actions,"Attack reach, timing and damage unchanged")
		_expect(actor.find_children("*","CollisionShape3D",true,false).size() == collisions,"Art adds no collision")
		actor.queue_free()
		await process_frame
	stock.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("DUELLIST PAVISIER ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
