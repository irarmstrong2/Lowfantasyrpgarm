extends SceneTree
## Renders the stores showing Brenner and then Ravel, for the crew-switching mockup.
## Opens a window (rendering needs one). Uses its own save file.
## Run: godot --path . --resolution 1600x900 -s res://tools/render_stores_crew.gd -- --out=DIR

var out := "user://screens"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	var campaign: Node = root.get_node("Campaign")
	var story: Node = root.get_node("Story")
	var items: Node = root.get_node("Items")
	campaign.save_path = "user://render_stores_save.json"
	campaign.saves_dir = "user://render_slots"
	campaign.legacy_save_path = "user://render_legacy.json"
	campaign.new_campaign()
	story.start_after_prologue()
	story.talked_to("pell")
	for id in ["nell", "oddo", "ravel"]:
		campaign.add_crew(id)
	campaign.crew.brenner.level = 4
	campaign.crew.ravel.level = 2
	items.outfit("ravel")
	items.outfit("nell")
	items.outfit("oddo")
	items.wearing("brenner").weapon = ItemData.gear(&"sword", 2)
	items.wearing("brenner").armour = ItemData.gear(&"jack", 1)
	items.wearing("ravel").weapon = ItemData.gear(&"sword", 1)
	var master := ItemData.gear(&"sword", 3)
	master.from = "Dropped by Sergeant-Major Ulla Ferren, week 8"
	items.spare.push_front(master)
	items.spare.append(ItemData.gear(&"cane", 1))
	items.spare.append(ItemData.gear(&"jack", 2))
	items.spare.append(ItemData.gear(&"axe", 1))
	items.valuables[&"salt_permit"] = 1
	items.kit = {&"fire_pot": 3, &"flask": 1}
	change_scene_to_file("res://scenes/old_baths.tscn")
	await _seconds(1.5)
	var stores: CanvasLayer = current_scene.open_stores()
	await _seconds(1.2)
	await _shot("stores_brenner")
	stores.crew_id = "ravel"
	stores._rebuild()
	await _seconds(1.2)
	await _shot("stores_ravel")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	quit()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _seconds(time: float) -> void:
	await create_timer(time, true).timeout
