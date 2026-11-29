extends SceneTree
## Stills of the briefing's route map (cycle 12): windowed, saves to the folder in the first argument.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var campaign := root.get_node("Campaign")
	campaign.save_path = "user://render_route_map.json"
	campaign.new_campaign()
	root.size = Vector2i(1600, 900)
	for view: Array in [[&"quays", 3], [&"saltmarket", 2], [&"tanners_row", 1], [&"tanners_row", 2], [&"shambles", 1]]:
		campaign.hold[view[0]] = 4 - view[1]
		var briefing: CanvasLayer = load("res://scripts/ui/raid_briefing.gd").new()
		root.add_child(briefing)
		briefing.open(view[0])
		for i in 8:
			await process_frame
		root.get_texture().get_image().save_png("%s/briefing_%s_%d.png" % [out, view[0], view[1]])
		briefing.close()
		for i in 3:
			await process_frame
	quit(0)
