extends SceneTree
## Capture the actual title screen without reading or changing the player's saves.
func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var campaign := root.get_node("Campaign")
	campaign.saves_dir = "user://title-art-review-isolated"
	campaign.legacy_save_path = "user://title-art-review-isolated/legacy.json"
	var title: Control = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("C:/Users/irarm/Documents/Corvasse-review/title-screen-built.png")
	quit()
