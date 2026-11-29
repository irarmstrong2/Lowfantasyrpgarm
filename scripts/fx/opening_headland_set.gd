extends RefCounted
## Noninteractive scenery for the opening's distant skyline and gate.
const P := preload("res://scripts/fx/art_parts.gd")
const WALL := Color("34454f")
const ROOF := Color("263942")
const LIGHT := Color("ad8b56")
static func build(stage: Node3D) -> void:
 var root := Node3D.new()
 root.name = "OpeningHeadlandAndGate"
 stage.add_child(root)
 var skyline := Node3D.new()
 skyline.name = "Headland"
 skyline.position = Vector3(44,0,-75)
 root.add_child(skyline)
 # Three stepped stone terraces, with individual pitched roofs and a high keep.
 for tier in 3:
  var width := 168.0 - 37.0 * tier
  P.box(skyline,Vector3(width,5.0,8.0),Vector3(0,2.5+tier*5.4,-tier*6.5),WALL.darkened(tier*0.08))
  var count := 14-tier*3
  for i in count:
   var x := (i-(count-1)*0.5)*(width/float(count))
   var h := 4.3 + float((i*5+tier*3)%4)*0.7
   var depth := 4.0
   var y := 5.0+tier*5.4
   var z := -tier*6.5+3.5
   P.box(skyline,Vector3(7.0,h,depth),Vector3(x,y+h/2,z),WALL.lightened(float((i+tier)%3)*0.025))
   var roof_y := y+h
   P.panel(skyline,PackedVector3Array([Vector3(x-3.7,roof_y,z+2.05),Vector3(x+3.7,roof_y,z+2.05),Vector3(x,roof_y+2.0,z+2.05)]),ROOF)
   P.box(skyline,Vector3(0.42,0.65,0.05),Vector3(x-1.4,y+h*0.58,z+2.04),LIGHT.darkened(0.15))
   if (i+tier)%2 == 0: P.box(skyline,Vector3(0.36,0.55,0.05),Vector3(x+1.35,y+h*0.60,z+2.04),LIGHT.darkened(0.25))
 # Fortress on the ridge, clear against the sky.
 P.box(skyline,Vector3(26,9,9),Vector3(0,21,-16),WALL.darkened(0.18))
 for x in [-10.0,10.0]:
  P.box(skyline,Vector3(5.5,15,6.5),Vector3(x,24,-14),WALL.darkened(0.15))
  for z in [-16.0,-12.0]:
   for dx in [-1.8,1.8]: P.box(skyline,Vector3(1.0,1.6,1.0),Vector3(x+dx,32,z),WALL.darkened(0.15))
 P.box(skyline,Vector3(9,14,7),Vector3(0,27,-17),WALL.darkened(0.25))
 for x in [-3.5,0.0,3.5]: P.box(skyline,Vector3(1.2,2.0,1.2),Vector3(x,35,-13.3),WALL.darkened(0.25))
 # Gate piers and lintel frame the existing independently animated leaves.
 var gate := Node3D.new()
 gate.name = "HarbourGatehouse"
 gate.position = Vector3(36,0,65)
 root.add_child(gate)
 for z in [-4.65,4.65]:
  P.box(gate,Vector3(1.4,6.2,1.35),Vector3(0,3.1,z),WALL)
  for y in [1.1,2.2,3.3,4.4,5.5]: P.box(gate,Vector3(1.43,0.05,1.38),Vector3(0,y,z),ROOF)
 P.box(gate,Vector3(1.4,1.0,10.6),Vector3(0,6.3,0),WALL.darkened(0.1))
