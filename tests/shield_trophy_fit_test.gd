extends SceneTree
## Existing earned trophies contact the plank, while other shields retain their saved fit.
const TROPHIES := preload("res://scripts/fx/brenner_trophies.gd")
const SHIELD_IDS := [&"tanners_row",&"candle_lane",&"lindenhall"]
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://shield_trophy_fit_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	for id in TROPHIES.TROPHIES: campaign.freed_week[id] = 1
	var earned: Array = campaign.trophies()
	_expect(earned.size()==12,"All twelve actual officer trophies are earned for this check")
	var items: Node = root.get_node("Items")
	items.reset()
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	stage.add_child(player)
	player.set_physics_process(false)
	player.set_crew("brenner")
	await process_frame
	await process_frame
	var stock: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var head_mesh: Mesh = stock.find_child("Knight_Head",true,false).mesh
	var round_mesh: Mesh = stock.find_child("Round_Shield",true,false).mesh
	var collision: Shape3D = player.get_node("Collision").shape
	for armor: StringName in [&"jack",&"leathers",&"jack"]:
		for tier in 4:
			var instance: Node = player.model._instance
			items.wearing("brenner").armour = ItemData.gear(armor,tier)
			items.changed.emit()
			await process_frame
			await process_frame
			_expect(player.model._instance==instance,"Armour changes preserve the current rig")
			var automatic: Node3D = player.model.find_child("Trophy_tanners_row",true,false)
			_expect(automatic!=null,"Equipment refresh automatically restores earned trophies")
			if automatic:
				_expect(automatic.position.z>0.15 if armor==&"jack" and tier==0 else is_zero_approx(automatic.position.z),"Automatic refresh restores the appropriate shield depth")
			for arming in ["chain","sword","armed"]:
				player.arm(arming)
				await process_frame
				var model: Node3D = player.model
				var round: MeshInstance3D = model.find_child("Round_Shield",true,false)
				var badge: MeshInstance3D = model.find_child("Badge_Shield",true,false)
				var at: Node3D = badge if badge.visible else round
				var plank: bool = armor==&"jack" and tier==0
				var first_offsets := {}
				for repeat in 2:
					_expect(TROPHIES.dress(model,earned)==12,"All earned props still attach")
					await process_frame
					await process_frame
					_expect(model.find_children("Trophy_*","",true,false).size()==12,"Redressing keeps one of each earned trophy")
					for id in SHIELD_IDS:
						var trophy: Node3D = at.get_node_or_null("Trophy_"+String(id))
						_expect(trophy!=null,"Stable trophy names survive repeat dressing")
						if trophy==null: continue
						_expect(trophy.get_parent()==at and trophy.is_visible_in_tree()==(arming=="armed"),"Trophies remain children of the selected animated shield")
						_expect(trophy.position.x==0 and trophy.position.y==0,"Original x/y layout is retained")
						if plank:
							var part := trophy.get_child(0) as MeshInstance3D
							var bounds: AABB = trophy.transform*part.transform*part.mesh.get_aabb()
							var surface: float = 0.26 if id==&"candle_lane" else 0.315
							_expect(absf(bounds.position.z-surface-0.002)<0.0001,"Trophy back contacts the actual board or strap without floating: "+String(id))
						else: _expect(trophy.position==Vector3.ZERO,"Higher heavy stages and every leather stage retain original prop positions")
						if repeat==0: first_offsets[id]=trophy.position.z
						else: _expect(is_equal_approx(first_offsets[id],trophy.position.z),"Redressing never compounds the mount correction")
					for id in earned:
						if id in SHIELD_IDS or id==&"keep": continue
						var other: Node3D = model.find_child("Trophy_"+String(id),true,false)
						var expected_z := 0.2 if armor==&"jack" and tier>=2 and id in [&"quays",&"goldsmiths_walk"] else 0.0
						_expect(other.position.is_equal_approx(Vector3(0,0,expected_z)),"Non-shield trophy mounting is unchanged")
				_expect(round.mesh==round_mesh and model.find_child("Knight_Head",true,false).mesh==head_mesh,"Stock shield anchor mesh and head remain unchanged")
				_expect(player.get_node("Collision").shape==collision,"Art does not change collision")
				_expect(player.has_shield==(arming=="armed"),"Arming still controls shield gameplay")
	# A simple holder used by content tests needs no CharacterModel properties.
	var holder := Node3D.new()
	var plain := Node3D.new()
	plain.name = "Round_Shield"
	holder.add_child(plain)
	stage.add_child(holder)
	_expect(TROPHIES.dress(holder,SHIELD_IDS)==3,"Plain node holders remain supported")
	for trophy: Node3D in plain.get_children(): _expect(trophy.position==Vector3.ZERO,"Plain holders receive no plank correction")
	stock.free()
	stage.queue_free()
	await process_frame
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: printerr("FAIL: "+failure)
	if failures.is_empty(): print("SHIELD TROPHY FIT TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
