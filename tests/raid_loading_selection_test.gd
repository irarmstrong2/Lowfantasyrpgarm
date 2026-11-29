extends SceneTree
## Exact inventory mapping and real campaign selection; uses an isolated save path.
const STAGES := {
	&"quays": [
		["quays_01_warehouse.png", "1 / 3 · Empty the larders", &"depot"],
		["quays_02_dispatch.png", "2 / 3 · Take his measure", &"dispatches"],
		["quays_03_checkpoint.png", "3 / 3 · Break the count", &"checkpoint"],
	],
	&"saltmarket": [
		["saltmarket_01_weighing_house.png", "1 / 3 · Spoil the salt", &"depot"],
		["saltmarket_02_salt_debt.png", "2 / 3 · The salt debt", &"gallows"],
		["saltmarket_03_salt_gate.png", "3 / 3 · Ferren's yard", &"checkpoint"],
	],
	&"tanners_row": [
		["tanners_row_01_levy_rolls.png", "1 / 3 · The levy rolls", &"dispatches"],
		["tanners_row_02_pike_racks.png", "2 / 3 · The levy's pikes", &"armoury"],
		["tanners_row_03_mauer.png", "3 / 3 · Varga's sergeant", &"target"],
	],
	&"shambles": [
		["shambles_01_meat_ration.png", "1 / 3 · The meat ration", &"bread"],
		["shambles_02_slaughter_gate.png", "2 / 3 · The slaughter gate", &"checkpoint"],
		["shambles_03_knacker.png", "3 / 3 · The knacker", &"target"],
	],
	&"weavers_steps": [
		["weavers_steps_01_gallows.png", "1 / 3 · Short by one loom", &"gallows"],
		["weavers_steps_02_tallies.png", "2 / 3 · Vane's tallies", &"dispatches"],
		["weavers_steps_03_landing.png", "3 / 3 · The landing", &"checkpoint"],
	],
	&"candle_lane": [
		["candle_lane_01_bollen.png", "1 / 3 · Dask's corporal", &"target"],
		["candle_lane_02_tarrant.png", "2 / 3 · The chandler's tongue", &"collaborator"],
		["candle_lane_03_chapel_barricade.png", "3 / 3 · The chapel barricade", &"checkpoint"],
	],
	&"goldsmiths_walk": [
		["goldsmiths_walk_01_fitch.png", "1 / 3 · The goldsmith's tongue", &"collaborator"],
		["goldsmiths_walk_02_ledger.png", "2 / 3 · Halm's ledger", &"dispatches"],
		["goldsmiths_walk_03_melting_house.png", "3 / 3 · The melting house", &"depot"],
	],
	&"bourse": [
		["bourse_01_scrip.png", "1 / 3 · Paper money", &"depot"],
		["bourse_02_grain.png", "2 / 3 · The Council's grain", &"bread"],
		["bourse_03_paybooks.png", "3 / 3 · Corbel's paybooks", &"dispatches"],
	],
	&"lindenhall": [
		["lindenhall_01_dallow.png", "1 / 3 · The adjutant", &"target"],
		["lindenhall_02_larder.png", "2 / 3 · The officers' larder", &"bread"],
		["lindenhall_03_garden_gate.png", "3 / 3 · The garden gate", &"checkpoint"],
	],
	&"outer_ward": [
		["outer_ward_01_wall_stair.png", "1 / 3 · The wall-stair", &"checkpoint"],
		["outer_ward_02_armoury.png", "2 / 3 · Arm the Ward", &"armoury"],
		["outer_ward_03_wendel.png", "3 / 3 · The wall-sergeant", &"target"],
	],
	&"treasury": [
		["treasury_01_key_register.png", "1 / 3 · The key register", &"dispatches"],
		["treasury_02_turnkey.png", "2 / 3 · The turnkey", &"collaborator"],
		["treasury_03_counting_room.png", "3 / 3 · The counting room", &"depot"],
	],
	&"keep": [
		["keep_01_household.png", "1 / 3 · The duke's household", &"gallows"],
		["keep_02_oake.png", "2 / 3 · The knight-captain", &"target"],
		["keep_03_gate.png", "3 / 3 · The keep gate", &"checkpoint"],
	],
}
const JOBS := [
 [&"pens", 0, &"saltmarket", "saltmarket_quest_pens.png", &"pens"],
 [&"lad_on_stair", 1, &"shambles", "shambles_quest_cold_cellar.png", &"cold_cellar"],
 [&"conscripts", 0, &"tanners_row", "tanners_row_quest_conscripts.png", &"conscripts"],
]
var failures: Array[String] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 var story: Node = root.get_node("Story")
 campaign.save_path = "user://raid_loading_selection_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 story.quests.clear()
 # All 36 stage overrides, including the previously wired cards.
 for district: StringName in STAGES:
  campaign.freed_week.erase(district)
  for index in 3:
   var expected: Array = STAGES[district][index]
   var path: String = "res://assets/ui/districts/" + expected[0]
   var stage: Dictionary = DistrictData.DISTRICTS[district].operation[index]
   _expect(stage.get("title", "") == expected[1] and StringName(stage.get("objective", "")) == expected[2], "%s stage %d inventory mismatch" % [district,index+1])
   _expect(stage.get("card", "") == path, "%s stage %d wrong data card" % [district,index+1])
   campaign.hold[district] = 3-index
   _expect(campaign.raid_data(district).get("card", "") == path, "%s stage %d selects wrong card" % [district,index+1])
   _expect(ResourceLoader.exists(path) and ResourceLoader.load(path) is Texture2D, "%s not imported or loadable" % path)
 # All three quest cards override each operation stage and the held raid.
 for entry: Array in JOBS:
  var quest: StringName = entry[0]
  var step: int = entry[1]
  var district: StringName = entry[2]
  var path: String = "res://assets/ui/districts/" + entry[3]
  var job: Dictionary = StoryData.QUESTS[quest].steps[step].job
  _expect(StringName(job.objective) == entry[4] and StringName(job.district) == district and job.get("card", "") == path, "%s incorrect job data" % quest)
  _expect(ResourceLoader.exists(path) and ResourceLoader.load(path) is Texture2D, "%s not imported or loadable" % path)
  story.quests.clear()
  story.quests[quest] = {"state":"active", "step":step, "count":0}
  campaign.freed_week.erase(district)
  for hold in [3,2,1]:
   campaign.hold[district] = hold
   _expect(campaign.raid_data(district).get("card", "") == path, "%s job does not override stage at hold %d" % [quest,hold])
  campaign.freed_week[district] = 1
  _expect(campaign.raid_data(district).get("card", "") == path, "%s job does not override held raid" % quest)
  campaign.freed_week.erase(district)
 # Held raids use the existing district-card fallback; no held data or fallback code changes.
 story.quests.clear()
 for district: StringName in STAGES:
  campaign.freed_week[district] = 1
  var held: Dictionary = campaign.operation(district)
  var fallback: String = DistrictData.DISTRICTS[district].card
  _expect(not held.has("card") and StringName(held.objective) == &"checkpoint", "%s held fallback unexpectedly changed" % district)
  _expect(campaign.raid_data(district).get("card", "") == fallback, "%s does not select district card for held raid" % district)
  _expect(ResourceLoader.exists(fallback), "%s held district fallback missing" % district)
  campaign.freed_week.erase(district)
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for failure in failures: printerr("FAIL: ",failure)
 if failures.is_empty(): print("RAID LOADING SELECTION TEST PASSED: 36 stage cards, 3 jobs, quest precedence, 12 held fallbacks")
 quit(0 if failures.is_empty() else 1)
func _expect(ok: bool, message: String) -> void:
 if not ok: failures.append(message)
