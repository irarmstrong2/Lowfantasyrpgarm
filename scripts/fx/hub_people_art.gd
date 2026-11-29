extends Node3D
const P := preload("res://scripts/fx/art_parts.gd")
const A := preload("res://scripts/fx/environment_art_parts.gd")
const RUNNER := preload("res://scripts/fx/enemy_warden_tallow_art.gd")
var dressed := false

func _ready() -> void:
	_build.call_deferred()

func _build() -> void:
	if dressed: return
	var hub := get_parent()
	for id in [&"pell",&"smith",&"sell",&"coss",&"wick"]:
		if not hub.stations.has(id): continue
		var station: Node3D = hub.stations[id]
		var figure: Node3D
		for node in station.get_children():
			if node.get("_instance") != null: figure = node
		if figure == null: continue
		var instance: Node = figure._instance
		var rig: Skeleton3D = instance.find_child("Skeleton3D",true,false)
		var family: String = figure.model.resource_path.get_file().get_basename()
		for part in ["Mage_Hat","Mage_Cape","Barbarian_Hat","Barbarian_Cape"]:
			var hidden: Node3D = instance.find_child(part,true,false)
			if hidden: hidden.visible = false
		if id in [&"pell",&"smith"]:
			var maker: Node3D = load("res://scripts/fx/townsfolk_art.gd").new()
			add_child(maker)
			maker.wrapper = figure
			maker.rig = rig
			var body: MeshInstance3D = instance.find_child(family+"_Body",true,false)
			maker._panel(body,[Vector2(-0.25,1.12),Vector2(0.25,1.12),Vector2(0.31,0.56),Vector2(-0.31,0.56)],Color("b4ab8e") if id==&"pell" else Color("62503c"),"TradeApron")
			maker._panel(body,[Vector2(-0.19,0.90),Vector2(-0.04,0.87),Vector2(-0.06,0.80),Vector2(-0.17,0.81)],Color("d3cbb0") if id==&"pell" else Color("322d27"),"FlourOrScorch")
		elif id == &"coss":
			var chest := BoneAttachment3D.new()
			rig.add_child(chest)
			chest.bone_name = "chest"
			A.book(chest,Vector3(-0.27,-0.26,0.35),Color("3c5147"),0.65)
		elif id == &"wick":
			var helper := RUNNER.new()
			helper.wrapper = figure
			helper._tallow_head(instance,rig)
			helper._flatcap(helper._anchor(rig,"head","WickCap"))
			helper.free()
			var cart: Node3D = A.kit(station,"town/cart.glb",Vector3(1.35,0,0.2),1.0)
			cart.name = "WickTradeCart"
			var bounds := AABB()
			var first := true
			for mesh: MeshInstance3D in cart.find_children("*","MeshInstance3D",true,false):
				var box := (cart.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
				bounds = box if first else bounds.merge(box)
				first = false
			cart.scale = Vector3(1.6,0.8,0.9)/bounds.size
			cart.position = Vector3(0.55,0,-0.25)-bounds.position*cart.scale
			for old in station.get_children():
				if old is Node3D and old.scene_file_path.ends_with("box_small.gltf.glb"): old.visible = false
			for x in [1.05,1.35,1.65]: A.bottle(station,Vector3(x,0.70,0.2),Color("57634c"))
		elif id == &"sell":
			var chest := BoneAttachment3D.new()
			rig.add_child(chest)
			chest.bone_name = "chest"
			P.box(chest,Vector3(0.30,0.27,0.12),Vector3(0.32,-0.32,0.32),Color("564b3b"))
	dressed = true
