extends RefCounted
## Opening-specific props; the shared scene_props.gd remains available to other scenes.
const ART := preload("res://scripts/fx/opening_art.gd")
static func make(kind: String) -> Node3D:
 if kind == "brazier":
  return load("res://scenes/brazier.tscn").instantiate()
 if kind not in ["ship", "postern", "gate_leaf"]: return null
 var root := Node3D.new()
 root.set_meta("opening_prop_finished", true)
 var art := ART.new()
 match kind:
  "ship": art._ship(root)
  "postern": art._door(root, false)
  "gate_leaf": art._door(root, true)
 art.free()
 return root
