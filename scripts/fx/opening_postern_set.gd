extends RefCounted
## A cinematic-only postern set, well away from the playable Quays and its navigation.
const P := preload("res://scripts/fx/art_parts.gd")
const STONE := Color("465159")
const DARK_STONE := Color("303b43")
const SEA := Color("142b37")
const ORIGIN := Vector3(200,0,200)
static func build(stage: Node3D) -> Node3D:
 var root := Node3D.new()
 root.name = "OpeningPosternSet"
 root.position = ORIGIN
 stage.add_child(root)
 # The courtyard is on the camera side of a thick wall; the sea lies behind it.
 var kit := RaidKit.new()
 var floor := Node3D.new()
 floor.name = "PosternPaving"
 root.add_child(floor)
 for x in [1.5,4.5,7.5,10.5]:
  for z in [-7.5,-4.5,-1.5,1.5,4.5,7.5]:
   kit.add("town/road", Transform3D(Basis.IDENTITY,Vector3(x,0,z)))
 kit.finish(floor)
 var sea := P.box(root, Vector3(400,0.08,400), Vector3(-200,-0.16,0), SEA)
 var sea_mat := P.material(SEA).duplicate() as StandardMaterial3D
 sea_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 sea.material_override = sea_mat
 # Continuous backing prevents sky showing through the mortar joints.
 P.box(root,Vector3(0.40,3.72,4.85),Vector3(-0.18,1.86,-2.72),DARK_STONE.darkened(0.15))
 P.box(root,Vector3(0.40,3.72,4.85),Vector3(-0.18,1.86,3.84),DARK_STONE.darkened(0.15))
 # Break the masonry into varied courses around a clear 1.5 m doorway.
 for row in 7:
  var y := 0.27 + row * 0.53
  for side in [-1,1]:
   for col in 4:
    var z := (-0.91 - col * 1.20) if side < 0 else (2.09 + col * 1.20)
    var shade: Color = STONE.lightened(0.03 * ((row+col)%3)) if (row+col)%4 != 0 else DARK_STONE
    P.box(root, Vector3(0.60,0.49,1.16), Vector3(0,y,z),shade)
 P.box(root, Vector3(0.82,0.46,1.8), Vector3(0,2.53,0.6),STONE.lightened(0.08))
 for z in [-0.22,1.42]:
  P.box(root, Vector3(0.82,2.45,0.25), Vector3(0,1.225,z),STONE.lightened(0.05))
 # Light from the water separates the hooded figure without revealing a face.
 var moon := OmniLight3D.new()
 moon.name = "PosternMoon"
 moon.position = Vector3(-1.8,3.0,0.5)
 moon.light_color = Color("91b2c1")
 moon.light_energy = 0.5
 moon.light_specular = 0.1
 moon.omni_range = 9.0
 root.add_child(moon)
 return root
