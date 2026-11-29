extends RefCounted
const P := preload("res://scripts/fx/art_parts.gd")
const RUNNER := preload("res://scripts/fx/enemy_warden_tallow_art.gd")
const WARDROBE := preload("res://scripts/fx/character_wardrobe.gd")
static var enabled := true

static func apply(wrapper: Node3D, actor: CharacterBody3D, kind: StringName) -> void:
	if not enabled: return
	if kind not in [&"footman",&"crossbowman",&"gang_tough",&"clerk",&"warden"]: return
	var raid := actor.get_parent()
	while raid and not "district" in raid: raid = raid.get_parent()
	if raid == null or raid.get("district") != &"quays": return
	var instance: Node = wrapper._instance
	if instance.has_node("QuaysUniform"): return
	var rig: Skeleton3D = instance.find_child("Skeleton3D",true,false)
	var root := Node3D.new()
	root.name = "QuaysUniform"
	instance.add_child(root)
	# Reuse the existing palette shader; only cloth cells change, including the hood.
	# Faces retain the same skin/hair uniforms and every mesh retains its rig.
	if kind in [&"footman", &"crossbowman", &"clerk"]:
		var cloth := Color("4f6871") if kind == &"footman" else (Color("3f4f59") if kind == &"crossbowman" else Color("414b47"))
		for mesh: MeshInstance3D in instance.find_children("*","MeshInstance3D",true,false):
			if "Head" in String(mesh.name) and kind != &"crossbowman": continue
			for surface in mesh.mesh.get_surface_count():
				var original := mesh.get_active_material(surface) as ShaderMaterial
				if original == null or original.shader != WARDROBE.SHADER: continue
				var local: ShaderMaterial = original.duplicate()
				local.set_shader_parameter("cloth",cloth)
				local.set_shader_parameter("trim",Color("8c8b70"))
				if kind == &"clerk": local.set_shader_parameter("linen",Color("7f8575"))
				mesh.set_surface_override_material(surface,local)
	var chest := BoneAttachment3D.new()
	chest.name = "QuaysTradeChest"
	rig.add_child(chest)
	chest.bone_name = "chest"
	match kind:
		&"footman":
			var shield: Node3D = instance.find_child("Rectangle_Shield",true,false)
			if shield: shield.scale *= Vector3(1.13,1.20,1.0)
			P.box(chest,Vector3(0.48,0.12,0.05),Vector3(0,-0.04,0.32),Color("55727c"))
		&"crossbowman":
			P.box(chest,Vector3(0.20,0.55,0.18),Vector3(-0.32,-0.14,-0.28),Color("564739"))
			for x in [-0.37,-0.29]: P.cylinder(chest,0.025,0.20,Vector3(x,0.18,-0.27),Color("b7aa87"))
		&"gang_tough":
			var helper := RUNNER.new()
			helper.wrapper = wrapper
			helper._flatcap(helper._anchor(rig,"head","DockerFlatCap"))
			helper.free()
			P.box(chest,Vector3(0.60,0.14,0.10),Vector3(0,0.04,0.27),Color("785b41"))
		&"clerk":
			P.box(chest,Vector3(0.24,0.30,0.07),Vector3(-0.33,-0.24,0.35),Color("8b805e"))
			P.cylinder(chest,0.035,0.14,Vector3(0.20,-0.02,0.36),Color("a99a6e"))
		&"warden":
			P.box(chest,Vector3(0.64,0.12,0.08),Vector3(0,0.05,0.33),Color("677d83"))
