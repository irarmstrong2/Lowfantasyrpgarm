extends "res://scripts/one_shot_interactable.gd"
## A strongbox or coffer whose lid swings up on its hinge when it's used, and stays open. What's
## inside is the raid's to pay (raid.gd _on_cache_opened, _on_coffer_opened).

## About 105 degrees back on the hinge (the lid's pivot is its back edge).
const OPEN_ANGLE := -1.83
const OPEN_TIME := 0.4


func interact(player: Node3D) -> void:
	super(player)
	open()


func open() -> void:
	var lid := find_child("chest_lid", true, false) as Node3D
	if lid == null:
		lid = find_child("chest_gold_lid", true, false) as Node3D
	if lid:
		create_tween().tween_property(lid, "rotation:x", OPEN_ANGLE, OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var glint := get_node_or_null("Glint") as OmniLight3D
	if glint:
		create_tween().tween_property(glint, "light_energy", 0.0, 1.2)
	Fx.sparks(global_position + Vector3.UP * 0.8, global_position + Vector3(0, -1.0, 0.4), 10)
