extends SceneTree
## The plank replaces only the circular geometry, preserving the original animated slot.
const TROPHIES := preload("res://scripts/fx/brenner_trophies.gd")
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	campaign.save_path = "user://shield_only_art_%d.json" % Time.get_ticks_usec()
	campaign.new_campaign()
	campaign.freed_week = {&"tanners_row":1,&"candle_lane":2,&"lindenhall":3}
	var items: Node = root.get_node("Items")
	items.reset()
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	stage.add_child(player)
	player.set_physics_process(false)
	var collision: Shape3D = player.get_node("Collision").shape
	var stock: Node3D = load("res://assets/characters/Knight.glb").instantiate()
	var stock_round: MeshInstance3D = stock.find_child("Round_Shield",true,false)
	var stock_head: MeshInstance3D = stock.find_child("Knight_Head",true,false)
	for armor: StringName in [&"jack",&"leathers",&"jack"]:
		for tier in 4:
			var previous_shield: MeshInstance3D = player.model._instance.find_child("Round_Shield",true,false)
			items.wearing("brenner").armour = ItemData.gear(armor,tier)
			items.changed.emit()
			await process_frame
			var refreshed: MeshInstance3D = player.model._instance.find_child("Round_Shield",true,false)
			var hidden_circle: bool = armor==&"jack" and tier==0
			_expect(refreshed==previous_shield and refreshed.layers==(0 if hidden_circle else stock_round.layers),"Equipping armour restores circle visibility on the same shield instance")
			_expect(refreshed.cast_shadow==(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if hidden_circle else stock_round.cast_shadow),"Same-instance equipment changes restore shadow state")
			for arming in ["chain","sword","armed"]:
				player.arm(arming)
				await process_frame
				await process_frame
				var instance: Node = player.model._instance
				var shield: MeshInstance3D = instance.find_child("Round_Shield",true,false)
				var badge: MeshInstance3D = instance.find_child("Badge_Shield",true,false)
				var sword: MeshInstance3D = instance.find_child("1H_Sword",true,false)
				var head: MeshInstance3D = instance.find_child("Knight_Head",true,false)
				var plank: bool = armor==&"jack" and tier==0
				var round_selected: bool = arming=="armed" and (armor==&"leathers" or tier<2)
				_expect(shield.mesh==stock_round.mesh and shield.get_parent().name==stock_round.get_parent().name,"Original round mesh and animated hand slot are retained")
				_expect(shield.layers==(0 if plank else stock_round.layers),"Only heavy stage0 removes the circular geometry from camera layers")
				_expect(shield.cast_shadow==(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if plank else stock_round.cast_shadow),"The hidden circle casts no shadow; other stages restore stock shadows")
				_expect(shield.gi_mode==(GeometryInstance3D.GI_MODE_DISABLED if plank else stock_round.gi_mode),"Hidden geometry cannot contribute lighting")
				_expect(shield.visible==round_selected and badge.visible==(arming=="armed" and armor==&"jack" and tier>=2),"Existing shield selection and arming visibility stay intact")
				_expect(sword.visible==(arming!="chain") and player.has_shield==(arming=="armed"),"Chain/sword/armed gameplay selection is unchanged")
				_expect(head.mesh==stock_head.mesh and player.get_node("Collision").shape==collision,"Stock head and player collision are unchanged")
				var boards := shield.get_node("BrennerShieldDetail").find_children("*","MeshInstance3D",true,false)
				if plank:
					_expect(boards.size()==4,"Exactly three existing boards and one strap remain")
					for board: MeshInstance3D in boards:
						_expect(board.layers!=0 and board.is_visible_in_tree()==round_selected,"Hiding the circular geometry does not hide plank children")
						_expect(board.material_overlay==player.model._overlay,"The plank receives the existing hit flash")
					player.model.flash()
					_expect(shield.layers==0 and player.model._overlay.albedo_color.a>0,"Hit flash cannot reveal the circular silhouette")
				if arming=="armed":
					TROPHIES.dress(player.model,campaign.trophies())
					await process_frame
					await process_frame
					var anchor: Node3D = badge if badge.visible else shield
					for id: StringName in campaign.trophies():
						var trophy := anchor.get_node_or_null("Trophy_"+String(id)) as Node3D
						_expect(trophy!=null and trophy.is_visible_in_tree(),"Earned shield trophies keep the selected anchor at every stage")
						if trophy:
							for mesh: MeshInstance3D in trophy.find_children("*","MeshInstance3D",true,false):
								_expect(mesh.layers!=0 and mesh.is_visible_in_tree(),"Trophy child geometry retains its own drawing layers at stage0")
	stock.free()
	stage.queue_free()
	await process_frame
	await process_frame
	if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("SHIELD ONLY ART TEST PASSED")
	quit(0 if failures.is_empty() else 1)
func _expect(ok: bool,message: String) -> void:
	if not ok and message not in failures: failures.append(message)
