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
}


## Hangs `districts`' trophies on `model` (a CharacterModel or any node holding the rig). Takes
## off any it hung before. `scenes` overrides the prop for a district (for tests).
static func dress(model: Node, districts: Array, scenes := {}) -> int:
	for old in model.find_children("Trophy_*", "", true, false):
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
		# The two chest pendants sit on top of the fitted plate, not inside it.
		if id in [&"quays", &"goldsmiths_walk"] and model.find_child("BrennerFittedArmor", true, false):
			prop.position.z += 0.20
		hung += 1
	return hung
