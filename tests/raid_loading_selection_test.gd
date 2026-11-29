extends SceneTree
## Checks the real campaign selection of stage and quest loading art without touching saves.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var campaign := root.get_node("Campaign")
	var story := root.get_node("Story")
	campaign.save_path = "user://raid-loading-selection-test.json"
	story.quests.clear()
	var expected := ["quays_01_warehouse.png", "quays_02_dispatch.png", "quays_03_checkpoint.png"]
	for i in 3:
		campaign.hold[&"quays"] = 3 - i
		var card: String = campaign.raid_data(&"quays").card
		assert(card.ends_with(expected[i]) and ResourceLoader.exists(card), "Wrong Quays stage card: " + card)
	for entry in [[&"pens", 0, &"saltmarket", "saltmarket_quest_pens.png"], [&"lad_on_stair", 1, &"shambles", "shambles_quest_cold_cellar.png"]]:
		story.quests.clear()
		story.quests[entry[0]] = {"state": "active", "step": entry[1], "count": 0}
		var card: String = campaign.raid_data(entry[2]).card
		assert(card.ends_with(entry[3]) and ResourceLoader.exists(card), "Wrong quest card: " + card)
	story.quests.clear()
	campaign.hold[&"saltmarket"] = 3
	assert(campaign.raid_data(&"saltmarket").card.ends_with("saltmarket_01_weighing_house.png"))
	print("RAID LOADING SELECTION TEST PASSED")
	quit()
