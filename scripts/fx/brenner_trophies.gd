extends RefCounted
## Brenner's trophies: something taken off every Varn officer he's killed, worn where it shows.
## The campaign knows who fell (Campaign.trophies()); this hangs each one's prop on his model, at
## the node named in "on" (a rig bone such as "chest" or "spine", or a gear mesh such as
## "Round_Shield"). Props are Codex's: res://assets/costumes/brenner/trophies/<district>.tscn.
## A trophy whose prop isn't made yet is skipped. Never in a memory: that's before any of it.

const PROPS := "res://assets/costumes/brenner/trophies/%s.tscn"
const TROPHIES := {
	&"quays": {"name": "Strand's whistle", "on": "chest", "look": "A brass bosun's whistle on a cord at his throat."},
	&"saltmarket": {"name": "Ferren's salt-tags", "on": "spine", "look": "Stamped lead tags from the salt sheds, rattling on his belt."},
	&"tanners_row": {"name": "Varga's knot", "on": "Round_Shield", "look": "A lieutenant's braided shoulder-knot nailed to the shield."},
	&"shambles": {"name": "Sorn's meat hook", "on": "spine", "look": "A butcher's hook hanging from his belt."},
	&"weavers_steps": {"name": "Vane's red cord", "on": "upperarm_r", "look": "A Varn officer's red cord tied round his sword arm."},
	&"candle_lane": {"name": "Dask's seal", "on": "Round_Shield", "look": "A wax-and-ribbon Commission seal pressed onto the shield."},
	&"goldsmiths_walk": {"name": "Halm's ring", "on": "chest", "look": "A heavy commissary's signet on the cord with the whistle."},
	&"bourse": {"name": "Corbel's pay chits", "on": "spine", "look": "A bundle of Varn pay chits stuffed through his belt."},
	&"lindenhall": {"name": "Aster's plume", "on": "Round_Shield", "look": "A colonel's black plume, snapped, tied to the shield's rim."},
	&"outer_ward": {"name": "Kask's gorget", "on": "chest", "look": "A dented Varn gorget worn over his own collar."},
	&"treasury": {"name": "Vant's keys", "on": "spine", "look": "The warden's iron keyring at his hip."},
	&"keep": {"name": "Haldt's broken pommel", "on": "Round_Shield", "look": "The marshal's black sword pommel, broken and nailed to the shield."},
}


## Hangs `districts`' trophies on `model` (a CharacterModel or any node holding the rig). Takes
## off any it hung before. `scenes` overrides the prop for a district (for tests).
static func dress(model: Node, districts: Array, scenes := {}) -> int:
	for old in model.find_children("Trophy_*", "", true, false):
		old.get_parent().remove_child(old) # Keep the same names available for replacements.
		old.queue_free()
	var hung := 0
	for id: StringName in districts:
		if not TROPHIES.has(id):
			continue
		var scene: PackedScene = scenes.get(id, null)
		if scene == null and ResourceLoader.exists(PROPS % id):
			scene = load(PROPS % id)
		var at := model.find_child(TROPHIES[id].on, true, false)
		# Brenner changes to the badge-shaped shield at higher armor stages.
		if TROPHIES[id].on == "Round_Shield":
			var badge := model.find_child("Badge_Shield", true, false) as MeshInstance3D
			if badge and badge.visible:
				at = badge
		if scene == null or at == null:
			continue
		var prop := scene.instantiate()
		prop.name = "Trophy_%s" % id
		at.add_child(prop)
		if TROPHIES[id].on == "Round_Shield" and prop is Node3D:
			_mount_on_plank(prop, at)
		# The two chest pendants sit on top of the fitted plate, not inside it.
		if id in [&"quays", &"goldsmiths_walk"] and model.find_child("BrennerFittedArmor", true, false):
			prop.position.z += 0.20
		hung += 1
	return hung


static func _mount_on_plank(prop: Node3D, shield: Node) -> void:
	# Only the board replacement hides the kit's round geometry. Read the real
	# surface instead of requiring CharacterModel state on every trophy holder.
	if not shield is MeshInstance3D or shield.name != "Round_Shield" or shield.layers != 0:
		return
	var detail := shield.get_node_or_null("BrennerShieldDetail")
	if detail == null:
		return
	var bounds := AABB()
	for mesh: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh:
			var part := _bounds_at(mesh, shield)
			bounds = part if bounds.size == Vector3.ZERO else bounds.merge(part)
	if bounds.size == Vector3.ZERO:
		return
	var front := -INF
	for mesh: MeshInstance3D in detail.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh:
			var part := _bounds_at(mesh, shield)
			if bounds.position.x <= part.end.x and bounds.end.x >= part.position.x and bounds.position.y <= part.end.y and bounds.end.y >= part.position.y:
				front = maxf(front, part.end.z)
	if is_finite(front):
		# Varga's knot meets the strap; Dask's seal meets the lower board. Their
		# original x/y layout is retained, with no gap larger than the surface needs.
		prop.position.z += maxf(0.0, front + 0.002 - bounds.position.z)


static func _bounds_at(mesh: MeshInstance3D, ancestor: Node) -> AABB:
	var relative := mesh.transform
	var parent := mesh.get_parent()
	while parent != ancestor:
		if parent is Node3D:
			relative = parent.transform * relative
		parent = parent.get_parent()
	return relative * mesh.mesh.get_aabb()
