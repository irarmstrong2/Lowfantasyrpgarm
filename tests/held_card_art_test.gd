extends SceneTree

const ART := preload("res://scripts/ui/held_card_art.gd")
var failures := 0

class AuthoredCampaign extends Node:
	var freed_week := {&"quays": 0}
	var flags := {}
	func operation(_district: StringName) -> Dictionary:
		return {"card": "res://example-authored-held.png"}


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)


func _initialize() -> void:
	call_deferred("run")


func check_card(district: StringName, expected: String, context: String) -> void:
	var card = load("res://scripts/ui/district_card.gd").new()
	root.add_child(card)
	card.open(null, district, 4242)
	var texture: Texture2D = card.get_child(0).get_child(1).texture
	check(texture != null and texture.resource_path == expected, context)
	paused = false
	card.free()


func run() -> void:
	var campaign := root.get_node("Campaign")
	var story := root.get_node("Story")
	story.quests.clear()
	campaign.freed_week.clear()
	campaign.flags.clear()
	var count := 0
	for district: StringName in DistrictData.DISTRICTS:
		count += 1
		for hold in [3, 2, 1, 0]:
			campaign.hold[district] = hold
			var fallback: String = campaign.raid_data(district).card
			check(ART.image_path(district, fallback, campaign, story) == fallback, "%s stage hold %d" % [district, hold])
			if hold == 3:
				check_card(district, fallback, "%s displayed stage image" % district)
			# A contested district may have any hold while freed_week remains set.
			campaign.freed_week[district] = 0
			var expected := "res://assets/ui/districts/%s_held_checkpoint.png" % String(district)
			check(ResourceLoader.exists(expected, "Texture2D"), "%s image imported" % district)
			check(ART.image_path(district, fallback, campaign, story) == expected, "%s freed/contested hold %d" % [district, hold])
			if hold == 1:
				check_card(district, expected, "%s displayed held image" % district)
			campaign.freed_week.erase(district)
	check(count == 12, "all twelve districts")

	campaign.flags["strand_defeated"] = true
	var quays_fallback: String = campaign.raid_data(&"quays").card
	check(ART.image_path(&"quays", quays_fallback, campaign, story).ends_with("quays_held_checkpoint.png"), "Quays Strand flag")
	campaign.flags.clear()

	for example in [[&"pens", 0, &"saltmarket"], [&"lad_on_stair", 1, &"shambles"], [&"conscripts", 0, &"tanners_row"]]:
		story.quests.clear()
		story.quests[example[0]] = {"state": "active", "step": example[1], "count": 0, "week": 1}
		var district: StringName = example[2]
		campaign.freed_week[district] = 0
		check(not story.job_in(district).is_empty(), "%s quest active" % district)
		var fallback: String = campaign.raid_data(district).card
		check(ART.image_path(district, fallback, campaign, story) == fallback, "%s quest overrides held" % district)
		check_card(district, fallback, "%s displayed quest image" % district)
		campaign.freed_week.erase(district)
	story.quests.clear()

	# An explicitly authored held card must remain authoritative.
	var authored := AuthoredCampaign.new()
	var authored_path := "res://example-authored-held.png"
	check(ART.image_path(&"quays", authored_path, authored, story) == authored_path, "authored held override")
	authored.free()
	print("Held card selection: ", count, " districts; failures=", failures)
	quit(1 if failures else 0)

