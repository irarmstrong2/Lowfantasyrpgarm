extends NavigationRegion3D
## Bakes the navmesh at startup from every node in the "nav_source" group (floor, pillars, props),
## so level edits never leave a stale navmesh behind.


func _ready() -> void:
	bake_navigation_mesh(false)
