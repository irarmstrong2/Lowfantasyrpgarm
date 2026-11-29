extends RefCounted
## Cosmetic attachment only. Pass the existing projectile and its placeholder mesh after _ready.
const P := preload("res://scripts/fx/art_parts.gd")
const ROOT_NAME := "ThrownKnifeArt"

static func apply(projectile: Area3D, placeholder: MeshInstance3D) -> Node3D:
 if not is_instance_valid(projectile) or not is_instance_valid(placeholder): return null
 if placeholder.get_parent() != projectile: return null
 var prior := projectile.get_node_or_null(ROOT_NAME) as Node3D
 if prior: return prior
 var root := Node3D.new()
 root.name = ROOT_NAME
 projectile.add_child(root)
 # Projectile faces local -Z. The point leads; both faces remain visible from above or below.
 var steel := Color("a7a9a1")
 var edge := Color("ded6bb")
 var blade := P.panel(root,PackedVector3Array([
  Vector3(0,0,-0.30), Vector3(-0.052,0,-0.14), Vector3(-0.052,0,0.025),
  Vector3(0.052,0,0.025), Vector3(0.052,0,-0.14)]),steel)
 blade.name = "PointedBlade"
 var ridge := P.box(root,Vector3(.012,.013,.25),Vector3(0,.008,-.12),edge)
 ridge.name = "BladeRidge"
 var guard := P.box(root,Vector3(.15,.035,.035),Vector3(0,0,.045),Color("6b6b60"))
 guard.name = "Guard"
 var grip := P.box(root,Vector3(.048,.047,.155),Vector3(0,0,.14),Color("49382e"))
 grip.name = "Grip"
 P.box(root,Vector3(.06,.052,.035),Vector3(0,0,.23),Color("77756a"))
 root.set_meta("placeholder",placeholder.get_path())
 root.set_meta("prior_visible",placeholder.visible)
 placeholder.visible = false
 return root

static func remove(projectile: Area3D) -> void:
 if not is_instance_valid(projectile): return
 var root := projectile.get_node_or_null(ROOT_NAME)
 if not root: return
 var placeholder := projectile.get_node_or_null(root.get_meta("placeholder")) as MeshInstance3D
 if is_instance_valid(placeholder): placeholder.visible = root.get_meta("prior_visible",true)
 projectile.remove_child(root)
 root.queue_free()
