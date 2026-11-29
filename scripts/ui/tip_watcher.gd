extends Node
## Watches play for the first moment each tip matters: a red telegraph near you, a crossbow's
## aim line, a charge lane, a grenadier winding up a throw, low health with dressings left,
## something to use.

var player: Node3D:
	set(value):
		player = value
		# A move's card the first time it's used in a campaign (StoryData.TIPS "move_<id>").
		if is_instance_valid(player) and player.has_signal("move_used") and not player.is_connected("move_used", _on_move_used):
			player.connect("move_used", _on_move_used)

var _wait := 0.0


func _on_move_used(id: StringName) -> void:
	Story.show_tip(StringName("move_%s" % id))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not is_instance_valid(player) or not player.is_alive():
		return
	_wait = 0.2
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_alive():
			continue
		var distance: float = enemy.global_position.distance_to(player.global_position)
		if enemy.telegraph.visible and distance < 8.0:
			Story.show_tip(&"telegraph")
		var aim = enemy.get("aim_line")
		if aim and aim.visible and distance < 15.0:
			Story.show_tip(&"aim_line")
		var lane = enemy.get("lane")
		if lane and lane.visible and distance < 14.0:
			Story.show_tip(&"charge")
		if enemy.has_method("winding_up") and enemy.winding_up() and distance < 14.0:
			Story.show_tip(&"grenadier")
	if player.health < player.max_health * 0.55 and player.dressings > 0:
		Story.show_tip(&"bind")
	if player.interact_target != null:
		Story.show_tip(&"interact")
