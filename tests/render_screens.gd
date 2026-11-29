extends SceneTree
## Renders each story and menu screen to PNGs, to compare with docs/mockups after UI work.
## Opens a window (rendering needs one). Uses its own save file, then deletes it.
## Run: godot --path . --resolution 1600x900 -s res://tests/render_screens.gd -- --out=DIR
## Add --only=story for just the pens, the keep stair and Nell (shots 26 on), --only=crew for
## Nell in the crew (cycle 4 frames 1-3: the briefing's crew choice, her dossier, her HUD),
## --only=slots for the title's save slots (cycle 4 frame 9), or --only=factions for
## reprisals and the envoys (shots 40 on).

var out := "user://screens"
var only := ""
var campaign: Node
var story: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	campaign = root.get_node("Campaign")
	story = root.get_node("Story")
	campaign.save_path = "user://render_save.json"
	# The title reads the slots and moves an old save.json into one: keep it to the render's files.
	campaign.saves_dir = "user://render_slots"
	campaign.legacy_save_path = "user://render_legacy.json"
	campaign.new_campaign()
	if only == "slots":
		await _slot_shots()
		_finish()
		return
	if only == "story":
		await _story_shots()
		_finish()
		return
	if only == "crew":
		await _crew_shots()
	if only == "factions":
		await _faction_shots()
		_finish()
		return

	# Title.
	await _go("res://scenes/title.tscn")
	await _seconds(0.8)
	await _shot("01_title")

	# Opening cards: the fall, then Brenner in the cell.
	await _go("res://scenes/intro.tscn")
	await _seconds(1.6)
	await _shot("02_intro_fall")
	for i in 3:
		current_scene._next()
		await _seconds(1.6)
	await _shot("03_intro_cell")

	# The breakout's first room, mid-conversation with the guard.
	campaign.new_campaign()
	await _go("res://scenes/prologue/prologue.tscn")
	var window := await _dialogue(current_scene)
	window.advance()
	await _seconds(0.5)
	await _shot("04_prologue_guard")
	while is_instance_valid(window) and not window.is_queued_for_deletion():
		window.advance()
		await _seconds(0.1)
	await _seconds(1.0)
	await _shot("05_prologue_cell_tip")

	# The Old Baths on arrival: Pell's welcome with its choices.
	campaign.new_campaign()
	story.start_after_prologue()
	await _go("res://scenes/old_baths.tscn")
	window = await _dialogue(current_scene)
	for i in 3:
		window.advance()
		await _seconds(0.3)
	await _shot("06_dialogue_choices")
	while is_instance_valid(window) and not window.is_queued_for_deletion():
		window.advance(2)
		await _seconds(0.1)
	await _seconds(1.2)
	await _shot("07_hub_markers")

	# The journal's four pages, with a little history behind them.
	story.begin_raid_tracking(&"quays")
	story.store_fired()
	story.raid_finished(&"quays", true)
	var hub: Node3D = current_scene
	for tab in ["Quests", "Case board", "People", "City"]:
		var journal: CanvasLayer = load("res://scripts/ui/journal.gd").new()
		hub.add_child(journal)
		journal.open(tab)
		await _seconds(0.5)
		await _shot("08_journal_" + tab.to_lower().replace(" ", "_"))
		journal.close()
		await _seconds(0.2)

	# The briefing, the dossier and the smith.
	var briefing: CanvasLayer = hub.open_briefing(&"saltmarket")
	await _seconds(0.5)
	await _shot("09_briefing")
	briefing.close()
	await _seconds(0.2)
	var dossier: CanvasLayer = load("res://scripts/ui/crew_dossier.gd").new()
	hub.add_child(dossier)
	dossier.open("brenner")
	await _seconds(0.5)
	await _shot("10_dossier")
	dossier.close()
	await _seconds(0.2)

	# A raid's report and the week's Gazette.
	var raid_state: Node = root.get_node("Raid")
	var items: Node = root.get_node("Items")
	raid_state.begin(&"quays", "brenner", 4242)
	raid_state.coin_boxes = 25
	raid_state.coin_bodies = 12
	var bracer := ItemData.gear(&"ferrens_bracer")
	bracer.from = "Dropped by Sergeant-Major Ulla Ferren, week 1"
	items.pick_up(bracer)
	items.pick_up(&"varn_silver")
	items.pick_up(&"commission_seal")
	items.pick_up(&"commission_seal")
	var report: Dictionary = campaign.finish_raid(true, 37, 1, false)
	hub.show_report(report)
	await _seconds(0.6)
	await _shot("11_report")
	for child in hub.get_children():
		if child is UiScreen:
			child.close()
	await _seconds(0.2)
	var gazette: CanvasLayer = load("res://scripts/ui/gazette.gd").new()
	hub.add_child(gazette)
	gazette.open(report.gazette)
	await _seconds(0.6)
	await _shot("12_gazette")
	gazette.close()
	await _seconds(0.2)

	# The stores, a keepsake close-up, selling, the skill tree and the briefing's kit (cycle 3).
	campaign.crew.brenner.level = 4
	campaign.crew.brenner.flashbacks = 1
	campaign.crew.brenner.skills = [&"braced", &"deep_lungs"]
	items.wearing("brenner").weapon = ItemData.gear(&"sword", 2)
	items.wearing("brenner").armour = ItemData.gear(&"jack", 1)
	items.wearing("brenner").trinket = ItemData.gear(&"strands_tally")
	var master := ItemData.gear(&"sword", 3)
	master.from = "Dropped by Sergeant-Major Ulla Ferren, week 8"
	items.spare.push_front(master)
	items.spare.append(ItemData.gear(&"sword", 0))
	items.valuables[&"salt_permit"] = 1
	items.kit = {&"fire_pot": 3, &"flask": 1}
	for id in [&"duty_roster", &"varn_steel", &"pens_key"]:
		items.take_keepsake(id)
	await _seconds(0.3)
	var stores: CanvasLayer = hub.open_stores()
	await _seconds(1.0)
	await _shot("17_stores")
	stores.close()
	await _seconds(0.2)
	var inspect: CanvasLayer = load("res://scripts/ui/inspect_view.gd").new()
	hub.add_child(inspect)
	inspect.open(&"duty_roster", 6)
	await _seconds(1.0)
	await _shot("18_inspect")
	inspect.close()
	await _seconds(0.2)
	var pells_man: CanvasLayer = load("res://scripts/ui/sell_screen.gd").new()
	hub.add_child(pells_man)
	pells_man.open(false)
	await _seconds(1.0)
	await _shot("19_sell_pells_man")
	pells_man.close()
	await _seconds(0.2)
	campaign.services.append(&"fence")
	var fence: CanvasLayer = load("res://scripts/ui/sell_screen.gd").new()
	hub.add_child(fence)
	fence.open(true)
	await _seconds(1.0)
	await _shot("20_sell_fence")
	fence.close()
	await _seconds(0.2)
	var skills: CanvasLayer = load("res://scripts/ui/crew_dossier.gd").new()
	hub.add_child(skills)
	skills.open("brenner")
	await _seconds(0.8)
	await _shot("21_dossier_skills")
	# Cycle 9: two moves learned, Shield bash's card open, and the Moves line.
	var kept_skills: Array = campaign.crew.brenner.skills.duplicate()
	campaign.crew.brenner.skills = [&"braced", &"quick_hands", &"shield_bash", &"deep_lungs", &"roll_cut"]
	skills._selected = &"shield_bash"
	skills._rebuild()
	await _seconds(0.5)
	await _shot("21b_dossier_moves")
	campaign.crew.brenner.skills = kept_skills
	skills.close()
	await _seconds(0.2)
	var kit_briefing: CanvasLayer = hub.open_briefing(&"saltmarket")
	await _seconds(1.0)
	await _shot("22_briefing_kit")
	kit_briefing.close()
	await _seconds(0.2)

	# Pause with settings open.
	var pause: CanvasLayer = load("res://scripts/ui/pause_screen.gd").new()
	hub.add_child(pause)
	pause.open()
	pause._settings.visible = true
	await _seconds(0.5)
	await _shot("13_pause_settings")
	pause.close()
	await _seconds(0.2)

	# A Saltmarket raid: the district card, then the HUD with the tracker and a tip, then the map.
	raid_state.begin(&"saltmarket", "brenner", 4242)
	items.fill_belt([&"fire_pot", &"fire_pot", &"flask"])
	await _go("res://scenes/raid/raid.tscn")
	await _seconds(0.5)
	await _shot("14_district_card")
	while paused:
		await process_frame
	await _seconds(1.0)
	story.tips_seen.erase(&"telegraph")
	story.show_tip(&"telegraph")
	await _seconds(1.0)
	await _shot("15_raid_hud")
	var raid: Node3D = current_scene
	raid.player.global_position = raid.sections[1].global_position + Vector3(0, 0.1, 6)
	await _seconds(1.0)
	for child in raid.get_children():
		if child.get_script() == load("res://scripts/ui/raid_map.gd"):
			child._root.visible = true
			child._view.queue_redraw()
	await _seconds(0.5)
	await _shot("16_raid_map")
	for child in raid.get_children():
		if child.get_script() == load("res://scripts/ui/raid_map.gd"):
			child._root.visible = false
	raid.toasts.show_coin(23, "from the strongbox")
	items.pick_up(&"varn_silver")
	items.pick_up(&"commission_seal")
	await _seconds(1.0)
	await _shot("23_raid_belt_toasts")

	# The title's difficulty choice and the credits.
	await _go("res://scenes/title.tscn")
	current_scene._new_menu()
	await _seconds(1.0)
	await _shot("24_title_difficulty")
	current_scene._credits()
	await _seconds(2.0)
	await _shot("25_credits")

	await _story_shots()
	await _faction_shots()
	_finish()


func _finish() -> void:
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
	print("RENDERED to ", ProjectSettings.globalize_path(out))
	quit()


## Cycle 3's story: the pens job (frames 6-7), Strand's roster on the board, the keep stair
## memory and its card (frame 10), and the Old Baths with Nell (plus her portrait).
func _story_shots() -> void:
	var items: Node = root.get_node("Items")
	var raid_state: Node = root.get_node("Raid")
	campaign.new_campaign()
	story.start_after_prologue()
	story.talked_to("pell")
	story.add_evidence("brenner_account")
	items.take_keepsake(&"duty_roster")
	campaign.crew.brenner.level = 4
	campaign.hold[&"quays"] = 0
	campaign.services.append(&"smith")
	items.kit = {&"fire_pot": 3, &"flask": 1}
	story.start_quest(&"pens")
	story.track(&"pens")
	story.tips_seen.append_array([&"journal", &"pens", &"memory", &"telegraph", &"interact"] as Array[StringName])
	await _go("res://scenes/old_baths.tscn")
	await _seconds(1.0)
	var hub: Node3D = current_scene
	var briefing: CanvasLayer = hub.open_briefing(&"saltmarket")
	await _seconds(1.0)
	await _shot("26_briefing_pens")
	briefing.close()
	await _seconds(0.2)
	var journal: CanvasLayer = load("res://scripts/ui/journal.gd").new()
	hub.add_child(journal)
	journal.open("Case board")
	await _seconds(0.6)
	await _shot("27_case_board_roster")
	journal.close()
	await _seconds(0.2)

	# The pens: one lock broken, then the hold.
	raid_state.begin(&"saltmarket", "brenner", 4242)
	items.fill_belt([&"fire_pot", &"fire_pot", &"flask"])
	await _go("res://scenes/raid/raid.tscn")
	while paused:
		await process_frame
	var raid: Node3D = current_scene
	var job: Node = raid.pens_job
	var shed: Node3D = job.section
	raid.player.damage_taken_mult = 0.0
	raid.player.global_position = shed.global_position + Vector3(-4.0, 0.1, -6.8)
	raid.player.reset_physics_interpolation()
	await _seconds(1.5)
	for enemy: Node3D in shed.enemies.duplicate():
		enemy.take_damage(99999.0, enemy.global_position + Vector3.FORWARD)
	await _seconds(1.5)
	job.pens[2]._lock.interact(raid.player)
	await _seconds(2.0)
	await _shot("28_pens_locks")
	job.pens[1]._lock.interact(raid.player)
	job.pens[0]._lock.interact(raid.player)
	await _seconds(7.0)
	await _shot("29_pens_hold")
	story.raid_finished(&"saltmarket", false)
	raid_state.end()

	# The keep stair as Brenner tells it, mid-narration in the first wave; then its card.
	await _go("res://scenes/flashback/keep_stair.tscn")
	var memory: Node3D = current_scene
	memory.player.damage_taken_mult = 0.0
	while memory._alive <= 0:
		await process_frame
	await _seconds(1.6)
	await _shot("30_memory")
	Engine.time_scale = 6.0
	while not memory.ending:
		for enemy in memory.get_node("Enemies").get_children():
			if enemy.has_method("is_alive") and enemy.is_alive():
				enemy.take_damage(99999.0, enemy.global_position + Vector3.FORWARD)
		await _seconds(0.5)
	var card: Node = null
	while card == null:
		await process_frame
		for child in memory.get_children():
			if child is UiScreen and child.has_method("leave"):
				card = child
	Engine.time_scale = 1.0
	await _seconds(4.5)
	await _shot("31_memory_card")
	card.leave()

	# Back at the Old Baths with Nell freed: her marker and the fire, then her portrait.
	story.set_flag("pens_freed")
	await _go("res://scenes/old_baths.tscn")
	await _seconds(1.2)
	hub = current_scene
	hub.player.global_position = Vector3(1.0, 0.1, -3.0)
	await _seconds(0.8)
	await _shot("32_hub_nell")
	# Her first talk, then her account on the case board and her page under People.
	hub.talk(&"nell")
	var window: UiScreen = await _dialogue(hub)
	while is_instance_valid(window) and not window.is_queued_for_deletion():
		window.advance(1)
		await _seconds(0.1)
	await _seconds(0.5)
	for page in ["Case board", "People"]:
		var pages: CanvasLayer = load("res://scripts/ui/journal.gd").new()
		hub.add_child(pages)
		pages.open(page)
		if page == "People":
			pages._select("People", &"nell")
		await _seconds(0.6)
		await _shot("33_journal_" + page.to_lower().replace(" ", "_") + "_nell")
		pages.close()
		await _seconds(0.2)
	for layer in hub.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	hub.player.global_position = Vector3(-2.0, 0.1, 6.0)
	var nell_at: Vector3 = hub.stations[&"nell"].global_position
	var camera := Camera3D.new()
	camera.fov = 20.0
	hub.add_child(camera)
	camera.global_position = nell_at + Vector3(-3.3, 1.75, 1.3)
	camera.look_at(nell_at + Vector3(0, 1.22, 0))
	camera.current = true
	var key := OmniLight3D.new()
	key.light_color = Color(1, 0.8, 0.6)
	key.light_energy = 2.2
	key.omni_range = 5.0
	hub.add_child(key)
	key.global_position = nell_at + Vector3(-1.4, 2.0, 1.0)
	await _seconds(0.8)
	await _shot("portrait_nell")
	await _crew_shots()


## Cycle 4 frames 1-3: Nell in the crew. The briefing with her picked (and with Brenner wounded),
## her dossier page with two skills learned and the second Knives node picked, and her HUD in a
## Saltmarket fight: hurt, one roll spent and coming back, a man with his back to her.
func _crew_shots() -> void:
	var items: Node = root.get_node("Items")
	var raid_state: Node = root.get_node("Raid")
	campaign.new_campaign()
	story.start_after_prologue()
	story.talked_to("pell")
	story.add_evidence("nell_account")
	campaign.crew.brenner.level = 4
	items.wearing("brenner").weapon = ItemData.gear(&"sword", 2)
	items.wearing("brenner").armour = ItemData.gear(&"jack", 1)
	campaign.add_crew("nell")
	campaign.crew.nell.xp = 40
	campaign.hold[&"tanners_row"] = 2
	items.kit = {&"fire_pot": 4, &"flask": 2}
	story.tips_seen.append_array([&"journal", &"telegraph", &"interact", &"stores", &"move", &"attack", &"lock_on"] as Array[StringName])
	await _go("res://scenes/old_baths.tscn")
	await _seconds(1.0)
	var hub: Node3D = current_scene
	var briefing: CanvasLayer = hub.open_briefing(&"tanners_row")
	await _seconds(0.5)
	briefing._pick("nell")
	await _seconds(0.6)
	await _shot("34_briefing_crew")
	briefing.close()
	await _seconds(0.2)
	campaign.crew.brenner.wounded = 1
	briefing = hub.open_briefing(&"tanners_row")
	await _seconds(0.8)
	await _shot("34b_briefing_crew_wounded")
	briefing.close()
	campaign.crew.brenner.wounded = 0
	await _seconds(0.2)

	campaign.crew.nell.skills = [&"nell_thrown_knife", &"nell_soft_feet"]
	var dossier: CanvasLayer = load("res://scripts/ui/crew_dossier.gd").new()
	hub.add_child(dossier)
	dossier.open("nell")
	dossier._selected = &"nell_kick_in"
	dossier._rebuild()
	await _seconds(0.8)
	await _shot("35_dossier_nell")
	dossier.close()
	await _seconds(0.2)
	campaign.crew.nell.skills = []

	raid_state.begin(&"saltmarket", "nell", 4242)
	items.fill_belt([&"fire_pot", &"fire_pot", &"flask"])
	await _go("res://scenes/raid/raid.tscn")
	while paused:
		await process_frame
	await _seconds(1.0)
	var raid: Node3D = current_scene
	var player: CharacterBody3D = raid.player
	player.damage_taken_mult = 0.0
	# A footman standing still, three paces up the screen, his back to her.
	var ahead := Vector3(0, 0, -1).rotated(Vector3.UP, player.ISO_YAW)
	var foe: CharacterBody3D = load("res://scenes/enemies/footman.tscn").instantiate()
	raid.get_node("Enemies").add_child(foe)
	foe.bt_player.active = false
	foe.global_position = player.global_position + ahead * 3.2 + ahead.cross(Vector3.UP) * 0.8
	foe.body.rotation.y = atan2(-ahead.x, -ahead.z)
	player.body.rotation.y = atan2(-ahead.x, -ahead.z)
	player.health = roundf(player.max_health * 0.69)
	player.health_changed.emit(player.health, player.max_health)
	# Past the hurt flash and the raid's opening line.
	await _seconds(2.0)
	raid.hud.message.visible = false
	player.stamina = player.max_stamina * 0.58
	player.stamina_changed.emit(player.stamina, player.max_stamina)
	player._regen_wait = 10.0
	player._dodges_left = player.dodge_charges - 1
	player._dodge_refill_left = player.dodge_refill * 0.6
	await _shot("36_raid_hud_nell")
	raid_state.end()


## Cycle 4 frame 9: the title's Load panel (9a), and New campaign asking before it replaces a
## used slot (9b), over two slots saved for the purpose in user://render_slots.
func _slot_shots() -> void:
	campaign.save_path = ""
	campaign.slot = 2
	campaign.new_campaign(&"recruit")
	campaign.week = 2
	campaign.play_seconds = 35 * 60
	campaign.save_game()
	# The latest save is told by the file's time, in whole seconds: slot 1 comes a second later.
	await _seconds(1.1)
	campaign.slot = 1
	campaign.new_campaign(&"sergeant")
	campaign.week = 9
	campaign.coin = 212
	for id: StringName in [&"quays", &"saltmarket", &"tanners_row"]:
		campaign.hold[id] = 0
	campaign.play_seconds = 4 * 3600 + 10 * 60
	campaign.save_game()
	await _go("res://scenes/title.tscn")
	await _seconds(0.8)
	current_scene._open_load()
	await _seconds(0.5)
	await _shot("slots_9a_load")
	current_scene._new_menu()
	current_scene._slot_pressed(2)
	await _seconds(0.5)
	await _shot("slots_9b_replace")
	# Replace it leads on to How hard?, which still says what goes.
	current_scene._replace_confirmed()
	await _seconds(0.5)
	await _shot("slots_9b_how_hard")
	for n in range(1, 4):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.slot_path(n)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.saves_dir))
	campaign.slot = 0
	campaign.save_path = "user://render_save.json"


## Cycle 4's reprisals and factions (frames 4-6 of docs/mockups/cycle4.html): a week's end that
## takes back the Quays (its news, the Gazette's box, the City page), Coss and Wick at the Old
## Baths, Coss's choices with their effect lines, the standing bars, the contested briefing, the
## report that drives the Varn out, and Wick's barrow.
func _faction_shots() -> void:
	var items: Node = root.get_node("Items")
	var raid_state: Node = root.get_node("Raid")
	campaign.new_campaign()
	story.start_after_prologue()
	story.talked_to("pell")
	story.tips_seen.append_array([&"journal", &"telegraph", &"interact"] as Array[StringName])
	for id: StringName in [&"quays", &"saltmarket", &"tanners_row"]:
		campaign.hold[id] = 0
	campaign.services.append_array([&"smith", &"fence", &"apothecary"] as Array[StringName])
	for id: StringName in [&"duty_roster", &"treasury_statement"]:
		items.take_keepsake(id)
	# Week 8 into week 9 takes back the Quays, and only the Quays.
	campaign.week = 8
	campaign.morale = 4
	campaign.coin = 140
	campaign.rng_seed = _seed_for([&"quays"], 9, 6)
	campaign.notice = 7
	var report: Dictionary = campaign.lie_low()
	await _go("res://scenes/old_baths.tscn")
	await _seconds(1.2)
	var hub: Node3D = current_scene
	await _shot("41_report_reprisal")
	for child in hub.get_children():
		if child is UiScreen:
			child.close()
	await _seconds(0.4)
	var gazette: CanvasLayer = load("res://scripts/ui/gazette.gd").new()
	hub.add_child(gazette)
	gazette.open(report.gazette)
	await _seconds(0.6)
	await _shot("42_gazette_reprisal")
	gazette.close()
	await _seconds(0.2)
	var map: CanvasLayer = hub.open_map()
	await _seconds(0.6)
	await _shot("40_city_contested")
	map.close()
	await _seconds(0.2)

	# A quiet week later, the Council's man has come too.
	campaign.notice = 1
	campaign.lie_low()
	await _go("res://scenes/old_baths.tscn")
	await _seconds(1.0)
	hub = current_scene
	for child in hub.get_children():
		if child is UiScreen:
			child.close()
	hub.player.global_position = Vector3(3.0, 0.1, 1.6)
	hub.player.reset_physics_interpolation()
	await _seconds(1.2)
	await _shot("43_hub_envoys")
	hub.player.global_position = Vector3(-0.6, 0.1, 5.9)
	hub.player.reset_physics_interpolation()
	await _seconds(0.8)
	hub.talk(&"coss")
	var window: UiScreen = await _dialogue(hub)
	for i in 30:
		if not window._choices.is_empty():
			break
		window.advance()
		await _seconds(0.15)
	await _seconds(0.6)
	await _shot("44_envoy_coss")
	while is_instance_valid(window) and not window.is_queued_for_deletion():
		window.advance(0)
		await _seconds(0.1)
	await _seconds(0.4)
	hub.talk(&"wick")
	window = await _dialogue(hub)
	while is_instance_valid(window) and not window.is_queued_for_deletion():
		window.advance(2)
		await _seconds(0.1)
	await _seconds(0.4)

	# The People page with both factions met (frame 6's inset: the people 4, Notice 6).
	campaign.morale = 4
	campaign.notice = 6
	var pages: CanvasLayer = load("res://scripts/ui/journal.gd").new()
	hub.add_child(pages)
	pages.open("People")
	pages._select("People", &"coss")
	await _seconds(0.6)
	await _shot("45_people_standing")
	pages.close()
	await _seconds(0.2)

	# Drive them out: the briefing, then the report.
	var briefing: CanvasLayer = hub.open_briefing(&"quays")
	await _seconds(0.8)
	await _shot("46_briefing_contested")
	briefing.close()
	await _seconds(0.2)
	raid_state.begin(&"quays", "brenner", 4242)
	raid_state.coin_boxes = 20
	raid_state.coin_bodies = 17
	campaign.notice = 1
	report = campaign.finish_raid(true, 37, 1, false)
	hub.show_report(report)
	await _seconds(0.8)
	await _shot("47_report_driven_out")
	for child in hub.get_children():
		if child is UiScreen:
			child.close()
	await _seconds(0.2)

	# Wick's barrow, had Mother Grist got her deal (and a friend's price).
	campaign.deals[&"tallow"] = campaign.week
	campaign.influence[&"tallow"] = 2
	items.kit = {&"fire_pot": 2, &"flask": 1}
	var barrow: CanvasLayer = hub.open_barrow()
	await _seconds(0.8)
	await _shot("48_wick_barrow")
	barrow.close()
	await _seconds(0.2)


## A reprisal seed whose roll in `week` takes back exactly `hits` at Notice `notice`.
func _seed_for(hits: Array, week: int, notice: int) -> int:
	var week_was: int = campaign.week
	var notice_was: int = campaign.notice
	campaign.week = week
	campaign.notice = notice
	var found := 1
	for candidate in range(1, 5000):
		campaign.rng_seed = candidate
		var rolled: Array[StringName] = campaign.roll_reprisals()
		if rolled == Array(hits, TYPE_STRING_NAME, &"", null):
			found = candidate
			break
	campaign.week = week_was
	campaign.notice = notice_was
	return found


func _go(path: String) -> void:
	var before := current_scene.get_instance_id() if current_scene else 0
	change_scene_to_file(path)
	for i in 600:
		await process_frame
		if current_scene != null and current_scene.get_instance_id() != before and current_scene.is_node_ready():
			return


func _dialogue(scene: Node) -> UiScreen:
	for i in 600:
		await physics_frame
		for child in scene.get_children():
			if child is UiScreen and child.has_method("advance") and not child.is_queued_for_deletion():
				await _seconds(0.3)
				return child
	return null


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))


func _seconds(time: float) -> void:
	await create_timer(time, true).timeout
