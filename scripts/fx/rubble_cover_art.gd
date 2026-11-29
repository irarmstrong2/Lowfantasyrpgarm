extends RefCounted
## Visual-only replacement for the raid's 2.4 x 1.2 x 2.4 rubble cover.
## Every box is expressed in metres around the unchanged tile centre; no collision or RNG.
static var _meshes: Array = []

static func parts() -> Array:
 if _meshes.is_empty():
  for colour in [Color(0.22, 0.16, 0.12), Color(0.34, 0.27, 0.20), Color(0.39, 0.37, 0.32)]:
   var mesh := BoxMesh.new()
   var material := StandardMaterial3D.new()
   material.albedo_color = colour
   material.roughness = 1.0
   mesh.material = material
   _meshes.append(mesh)
 # Crossed beams sit over fallen courses, so the footprint and height read as solid cover.
 var blocks := [
  [2, Vector3(2.28, 0.32, 0.68), Vector3(0, 0.16, -0.78), 0.0],
  [2, Vector3(2.28, 0.32, 0.68), Vector3(0, 0.16, 0.78), 0.0],
  [2, Vector3(2.28, 0.36, 0.88), Vector3(0, 0.18, 0), 0.0],
  [2, Vector3(1.10, 0.40, 1.10), Vector3(-0.59, 0.52, -0.59), 0.0],
  [2, Vector3(1.10, 0.40, 1.10), Vector3(0.59, 0.52, 0.59), 0.0],
  [1, Vector3(0.53, 0.40, 2.28), Vector3(-0.855, 0.52, 0), 0.0],
  [0, Vector3(0.53, 0.40, 2.28), Vector3(0.855, 0.52, 0), 0.0],
  [0, Vector3(2.28, 0.44, 0.52), Vector3(0, 0.96, -0.85), 0.0],
  [1, Vector3(2.28, 0.44, 0.52), Vector3(0, 0.96, -0.28), 0.0],
  [0, Vector3(2.28, 0.44, 0.52), Vector3(0, 0.96, 0.28), 0.0],
  [1, Vector3(2.28, 0.44, 0.52), Vector3(0, 0.96, 0.85), 0.0],
 ]
 var result := []
 for block in blocks:
  result.append([_meshes[block[0]], Transform3D(Basis(Vector3.UP, block[3]).scaled(block[1]), block[2])])
 return result
