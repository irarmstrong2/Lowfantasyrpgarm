extends Node3D
## One raid on a district: generates the map from a seed, drops the player at the start, and
## runs the flow: fight through → fire the stores (objective) → the officer's yard unbars →
## kill the officer → slip away through the cellar hatch. Emits `finished` with the result.
## Campaign raids open behind the district card (scripts/ui/district_card.gd), feed the Story
## (stores fired, kills) and carry the quest tracker, tips and the Tab raid map.

signal finished(won: bool)

const BREATHER_HEAL := 15.0
const CARD := "res://scripts/ui/district_card.gd"
const PENS_JOB := "res://scripts/raid/pens_job.gd"
const DISTRICT_SKY := preload("res://scripts/raid/district_sky.gd")
## A strongbox's coin by city tier (Waterside, Low Town, Terraces, Citadel).
const STRONGBOX_COIN: Array[Vector2i] = [Vector2i(15, 35), Vector2i(25, 45), Vector2i(35, 60), Vector2i(45, 75)]
## The rebellion's jobs, by objective (scripts/raid/rebel_job.gd).
const REBEL_JOBS := {&"gallows": "res://scripts/raid/gallows_job.gd", &"collaborator": "res://scripts/raid/collaborator_job.gd",
	&"bread": "res://scripts/raid/bread_job.gd", &"armoury": "res://scripts/raid/armoury_job.gd"}
const WorldThings := preload("res://scripts/raid/world_things.gd")
## How often a soldier is an elite (EnemyBase.ELITES), by tier.
const ELITE_CHANCE := {1: 0.05, 2: 0.12, 3: 0.18, 4: 0.22}
## Valuables a strongbox may hold, and how often one does.
const BOX_VALUABLES: Array[StringName] = [&"varn_silver", &"salt_permit", &"silver_chalice", &"paymasters_purse"]
const BOX_VALUABLE_CHANCE := 0.4
## How often a shock trooper drops a piece of gear (Keen eye doubles it).
const TROOPER_DROP := 0.12

@export var district: StringName = &"quays"
## 0 picks a random seed.
@export var raid_seed := 0
## This raid's week condition (Campaign.week_condition), &"" outside the campaign.
var condition := &""
## The district card while the raid loads (campaign raids only).
@export var show_card := true
## The objective section's template ("depot", "pens", "cold_cellar"). Empty: a quest's job here,
## else the stores.
@export var objective: StringName = &""
## An officer's squad fight (RaidGenerator.SQUADS) outside a campaign raid, for the bot.
@export var encounter := ""
## The named enemies' scenes (RaidScenes, cycle 15): always in a campaign raid; the bot and tests
## can ask for them outside one.
@export var story_scenes := false
var scenes: RaidScenes

var layout: Dictionary
var sections: Array = []
var depots: Array = []
## The stores job's fire (warehouse_fire.gd): one stack lit, then get out before it goes up.
var warehouse_fire: Node
## A job that frees prisoners (the pens, the cold cellar) when a quest asks for it here instead
## of the stores.
var pens_job: Node
var operation: Dictionary = {}
## The bot (and tests) can play a stage of a district's operation outside the campaign (1-3).
var stage := 0
## Things in the world (scripts/raid/world_things.gd): the notice board, the courier's satchel,
## the crates. {"board", "satchel", "crates", "notice", "letter"}.
var world := {}
## This raid's event (scripts/raid/raid_events.gd): "?" picks one from the seed, "" none; tests
## and the bot can name one.
var event := "?"
## The side goal (Raid.side): game seconds so far, and the dressings brought in.
var elapsed := 0.0
var _dressings_in := 0
var events: Node
## A target job's lieutenant is down.
var target_down := false
var dispatch_job: Node
## A rebellion job (gallows, collaborator, bread, armoury) in the objective section.
var rebel_job: Node
var checkpoint_cleared := false
## A quest job's raid: the yard holds the cellar rearguard, not the officer.
var quest_rearguard := false
## The tracker's raid line as last set, so it's only rewritten when it changes.
var _raid_line: Array = []
var quiet_corners: Array = []
var caches: Array = []
var exit: Node3D
var nav_ready := false
var outcome := ""
var coins_found := 0
var toasts: CanvasLayer

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	if Raid.active:
		district = Raid.district
		raid_seed = Raid.raid_seed
	if raid_seed == 0:
		raid_seed = randi_range(1, 2_000_000_000)
	story_scenes = story_scenes or Raid.active
	var options := Campaign.raid_options(district)
	options.quiet = Raid.active and Raid.quiet
	# The district's operation (DistrictOperation), unless a quest job takes this raid instead.
	var job_here: Dictionary = Story.job_in(district) if Raid.active else {}
	if objective == &"" and job_here.is_empty() and (Raid.active or stage > 0):
		operation = Campaign.operation(district) if stage <= 0 else DistrictOperation.at_hold(district, 4 - stage)
		if not operation.is_empty():
			options.objective = operation.objective
			# A hand-built district takes this stage's route (DistrictMaps); held ground uses the last.
			options.map_stage = stage if stage > 0 else clampi(4 - int(Campaign.hold.get(district, 3)), 1, 3)
			if operation.get("encounter", "") != "":
				options.encounter = operation.encounter
			for key: String in ["sections", "pool"]:
				if operation.has(key):
					options[key] = operation[key]
			options.extra_per_ambush = int(options.get("extra_per_ambush", 0)) + int(operation.get("extra", 0))
	# A quest job (a prison break, a rebellion job) ends at the cellar rearguard: a district's
	# officer is met only in its operation's third raid.
	if not job_here.is_empty() or load(PENS_JOB).JOBS.has(objective):
		quest_rearguard = true
		options.encounter = "rearguard"
	if encounter != "":
		options.encounter = encounter
	if objective != &"":
		options.objective = objective
	elif Raid.active and operation.is_empty():
		options.objective = job_here.get("objective", "depot")
	layout = RaidGenerator.generate(raid_seed, district, options)
	var built := RaidGenerator.build(layout, self)
	sections = built.sections
	depots = built.depots
	exit = built.exit
	quiet_corners = built.quiet
	caches = built.caches
	world = WorldThings.place(self, layout, sections, SectionTemplates.TEMPLATES, raid_seed)
	# The raid's event first (its rope or prisoner needs a spot), then the city's people and the
	# occupation's marks round everything already standing (scripts/raid/street_life.gd).
	events = load("res://scripts/raid/raid_events.gd").new()
	add_child(events)
	events.setup(self, events.pick(raid_seed) if event == "?" else event)
	world.event_thing = events.thing
	world.street = load("res://scripts/raid/street_life.gd").place(self, layout, sections, SectionTemplates.TEMPLATES, raid_seed, world)
	if StringName(options.get("objective", "")) == &"dispatches":
		var counting_house: Node3D = sections.filter(func(s: Node3D) -> bool: return s.kind == "objective")[0]
		dispatch_job = load("res://scripts/raid/dispatch_job.gd").new()
		add_child(dispatch_job)
		dispatch_job.setup(counting_house, counting_house.special_spot)
		if operation.has("chest"):
			dispatch_job.chest.prompt = "Seize " + String(operation.chest)
		dispatch_job.done.connect(_on_dispatches_secured)
	if REBEL_JOBS.has(StringName(options.get("objective", ""))):
		var job_section: Node3D = sections.filter(func(s: Node3D) -> bool: return s.kind == "objective")[0]
		rebel_job = load(REBEL_JOBS[StringName(options.objective)]).new()
		add_child(rebel_job)
		rebel_job.setup(self, job_section, operation)
		rebel_job.done.connect(_on_rebel_job_done)
	if not depots.is_empty():
		var warehouse: Array = sections.filter(func(s: Node3D) -> bool: return s.kind == "objective")
		if not warehouse.is_empty():
			warehouse_fire = load("res://scripts/raid/warehouse_fire.gd").new()
			warehouse_fire.name = "WarehouseFire"
			add_child(warehouse_fire)
			warehouse_fire.setup(self, warehouse[0], depots)
	if not built.pens.is_empty():
		pens_job = load(PENS_JOB).new()
		add_child(pens_job)
		var pens_section: Node3D = sections.filter(func(section: Node3D) -> bool: return section.kind == "objective")[0]
		pens_job.setup(self, pens_section, built.pens, _prison_job(StringName(options.get("objective", "pens"))))
		pens_job.done.connect(_on_pens_freed)
	if Raid.active:
		# Ravel brews before he goes: his pots and flasks go into the stores for the belt.
		var brews: Dictionary = CrewData.get_crew(Raid.crew_id).get("brews", {})
		for kit: StringName in brews:
			Items.kit[kit] = int(Items.kit.get(kit, 0)) + int(brews[kit])
		player.set_crew(Raid.crew_id)
		var bonus := Campaign.crew_bonus(Raid.crew_id)
		player.apply_loadout(bonus)
		EnemyBase.dread = bonus.get("dread", false)
		_apply_condition()
		player.set_dressings(Campaign.dressings_for_raid(Raid.crew_id))
		_dressings_in = player.dressings
		Raid.side = Campaign.side_goal(district)
		apply_traits(bonus)
		# Somebody at the Old Baths answers once, on C (scripts/raid/crew_call.gd).
		var call: Node = load("res://scripts/raid/crew_call.gd").new()
		call.player = player
		call.helper = call.pick(Raid.crew_id, Campaign.crew)
		call.left = int(bonus.get("call_ins", 1))
		add_child(call)
		if call.helper != "":
			Story.show_tip.call_deferred(&"call_in")  # once the tip card is up (_add_screens)
		Story.begin_raid_tracking(district)

	player.global_position = built.start
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()
	# Regions build in step (project setting navigation/world/region_use_async_iterations=false):
	# Godot 4.7 can drop a bake that lands during a region's first threaded build, leaving the
	# raid with no navmesh at all.
	region.bake_finished.connect(func() -> void: nav_ready = true)
	region.bake_navigation_mesh(true)

	hud.reload_on_death = false
	hud.district = district
	player.died.connect(_on_player_died)
	for depot in depots:
		depot.burned.connect(_on_depot_burned)
	exit.used.connect(_finish.bind(true))
	for corner in quiet_corners:
		corner.used.connect(_on_quiet_corner_used)
	for cache in caches:
		cache.used.connect(_on_cache_opened)
	for coffer: Node3D in built.get("coffers", []):
		coffer.used.connect(_on_coffer_opened)
	if world.get("board"):
		world.board.used.connect(func(_b: Node3D) -> void: hud.show_message(world.notice, 9.0))
	if world.get("satchel"):
		world.satchel.used.connect(_on_satchel_searched)
	for crate: Node3D in world.get("crates", []):
		crate.used.connect(_on_crate_smashed)
	var data := DistrictData.get_district(district)
	scenes = RaidScenes.new()
	scenes.name = "RaidScenes"
	scenes.raid = self
	add_child(scenes)
	for section in sections:
		section.sprung.connect(scenes.on_sprung)
		section.enemy_defeated.connect(_on_enemy_defeated)
		section.entered.connect(_on_section_entered)
		section.cleared.connect(_on_section_cleared)
		section.officer_health = data.get("officer_health", 1.0)
		section.officer_signature = data.get("officer_signature", {}).merged({"district": district})
		section.officer_words = BarkData.officer_line(district, Raid.crew_id if Raid.active else "brenner")
		# His entrance says his yard line instead, and Morrow's warning his first shout.
		if section.kind == "officer" and scenes.entrance_due():
			section.officer_words = ""
		section.hunter_words = not scenes.warning_due()
		section.target_name = operation.get("target", "")
		section.elite_chance = ELITE_CHANCE.get(int(data.get("tier", 1)), 0.0)
		if section.kind == "officer":
			for gate in section.gates:
				gate.hold("barred")
	# A hand-built district's men are at their posts before you get there.
	for section in sections:
		section.post_guards()
	var job: String = pens_job.job.order if pens_job else (rebel_job.order() if rebel_job else "Fire " + DistrictOperation.thing(operation))
	if not operation.is_empty():
		job = operation.order
	# The arrival line in the slim band at the top (cycle 13); the tracker carries the job after.
	hud.show_band.call_deferred("%s · %s" % [data.name, job.trim_suffix(".")])
	_update_raid_line()
	_add_screens()
	_opening_tips()
	_start_sound()
	_arrival_line.call_deferred()
	_side_line.call_deferred()


## The raid's music and weather: wind always, the harbour on the Quays, rain on some seeds.
## The crew member says something about the place, once the opening words have gone.
func _arrival_line() -> void:
	var lines: Array = BarkData.arrival_lines(district, Raid.crew_id if Raid.active else "brenner")
	if lines.is_empty():
		return
	await get_tree().create_timer(6.0, false).timeout
	if is_instance_valid(player) and player.is_alive():
		Fx.bark(player.global_position + Vector3.UP * 2.2, lines.pick_random())


## A letter home on a fallen officer, about half the time (BarkData.LETTERS).
func _officer_letter() -> void:
	if randf() < 0.5:
		var name: String = DistrictData.get_district(district).get("officer", "the officer")
		# After the "get out" message has had its time.
		await get_tree().create_timer(8.5, false).timeout
		if is_inside_tree():
			hud.show_message(BarkData.LETTERS.pick_random() % name, 7.0)


func _start_sound() -> void:
	# The tier's own raid music and the district's own sounds and sky.
	Music.raid_tier = int(DistrictData.get_district(district).get("tier", 0))
	Music.play(&"raid")
	DISTRICT_SKY.apply(get_node_or_null("NightEnvironment"), district)
	var loops: Array = DistrictData.AMBIENCE.get(district, [&"wind"]).duplicate()
	if raining():
		loops.append(&"rain")
	Music.ambience(loops)


## An ambush brings the drums; the officer's yard has its own music.
func _on_section_entered(section: Node3D) -> void:
	if section.enemy_ids.is_empty():
		return
	if section.kind == "officer":
		Music.play(&"officer")
	else:
		Music.combat(true)


func _add_screens() -> void:
	toasts = load("res://scripts/ui/item_toasts.gd").new()
	add_child(toasts)
	# Where to go next: the nearest unfired store, the yard, then the cellar hatch.
	var way_on: CanvasLayer = load("res://scripts/ui/exit_marker.gd").new()
	way_on.goal = current_goal
	add_child(way_on)
	var watcher: Node = load("res://scripts/ui/tip_watcher.gd").new()
	watcher.player = player
	add_child(watcher)
	add_child(load("res://scripts/ui/quest_tracker.gd").new())
	add_child(load("res://scripts/ui/tip_card.gd").new())
	var map: CanvasLayer = load("res://scripts/ui/raid_map.gd").new()
	map.raid = self
	add_child(map)
	if Raid.active and show_card:
		var card: CanvasLayer = load(CARD).new()
		add_child(card)
		card.open(self, district, raid_seed)


## The tracker's raid line: the job until it's done, then the officer (or the Quays
## operation's rearguard or Strand's squad), then the way out. While a prison job is under way
## its quest's own line says what to do instead. Kept up each frame, rewritten when it changes.
func _update_raid_line() -> void:
	var data := DistrictData.get_district(district)
	var title: String = data.name if operation.is_empty() else operation.title
	var text := ""
	var progress := ""
	if exit.active:
		text = "Get out through the cellar hatch"
	elif objective_done():
		match _encounter():
			"strand":
				text = "Defeat Strand and his guards"
			"haldt":
				text = "Defeat Haldt and his guard"
			"rearguard":
				text = "Clear the cellar rearguard"
			_:
				text = "Find %s in the yard" % data.officer
	elif dispatch_job:
		if dispatch_job.taken:
			text = "Hold " + DistrictOperation.thing(operation)
			progress = "%d s, %d left" % [ceili(dispatch_job.remaining), dispatch_job.section.living_count()]
		elif dispatch_job.chest.visible:
			text = "Press %s at %s" % [Settings.key_text("interact"), operation.get("chest", "the dispatch chest")]
		else:
			text = "Clear " + DistrictOperation.place(operation)
	elif rebel_job:
		var said: Array = rebel_job.line()
		text = said[0]
		progress = said[1]
	elif _job_is(&"checkpoint"):
		text = "Break " + DistrictOperation.place(operation)
	elif _job_is(&"target"):
		text = "Kill " + DistrictOperation.thing(operation)
	elif warehouse_fire and warehouse_fire.started and not warehouse_fire.blown:
		text = "Get clear before it goes up"
		progress = "%d s" % ceili(warehouse_fire.remaining())
	elif not pens_job:
		text = "Fire " + DistrictOperation.thing(operation)
		progress = "%d / %d" % [depots.filter(func(depot: Node3D) -> bool: return depot.lit).size(), depots.size()]
	var side := _side_text()
	var line := [title, text, progress, side]
	if line != _raid_line:
		_raid_line = line
		Story.set_raid_line(title, text, progress, side)


## The side goal under the job on the tracker (Raid.side), until it's done; none outside the campaign.
func _side_text() -> String:
	if not Raid.active or Raid.side == &"":
		return ""
	if Raid.side_done:
		return "Side goal done"
	var goal: Dictionary = Campaign.SIDE_GOALS[Raid.side]
	return "Side goal: %s (%s)" % [goal.says, goal.reward]


## Where the marker points now, as [node, words]: the nearest unfired store, the officer's yard
## until you're in it, or the cellar hatch. Empty while the pens' own marks show the way.
func current_goal() -> Array:
	if exit.active:
		return [exit, "Cellar hatch"]
	# The alarm bell ringing: its rope first.
	if events and events.bell_left > 0.0 and is_instance_valid(events.thing):
		return [events.thing, "Bell-rope"]
	if not objective_done():
		if pens_job:
			return []
		if rebel_job:
			return rebel_job.goal()
		var nearest: Node3D = null
		for depot: Node3D in depots:
			if not depot.lit and (nearest == null or player.global_position.distance_to(depot.global_position) < player.global_position.distance_to(nearest.global_position)):
				nearest = depot
		if nearest:
			return [nearest, DistrictOperation.label(DistrictOperation.thing(operation))]
		if dispatch_job and not dispatch_job.taken:
			return [dispatch_job.chest, DistrictOperation.label(operation.get("chest", "the dispatch chest"))] if dispatch_job.chest.visible else [dispatch_job.section, DistrictOperation.label(DistrictOperation.place(operation))]
		# A target job: the lieutenant once he's up, his guard yard before.
		var lieutenant := _lieutenant()
		if lieutenant:
			return [lieutenant, DistrictOperation.thing(operation)]
		for section: Node3D in sections:
			# Not yet sprung (a hand-built room's posted men are there from the start).
			if section.kind == "objective" and section.state == section.State.DORMANT and not dispatch_job:
				return [section, DistrictOperation.label(DistrictOperation.place(operation))]
		return []
	for section: Node3D in sections:
		if section.kind == "officer" and section.state == section.State.DORMANT:
			return [section, "Strand's yard" if _encounter() == "strand" else "The yard"]
	return []


func _exit_tree() -> void:
	Story.set_raid_line("", "")
	# The week's condition stays in the raid: wind-ups back to the difficulty's, no weather.
	EnemyBase.windup_mult = Campaign.DIFFICULTIES[Campaign.difficulty].windup
	EnemyBase.condition = &""


func objective_done() -> bool:
	if rebel_job:
		return rebel_job.complete
	if dispatch_job:
		return dispatch_job.complete
	if _job_is(&"checkpoint"):
		return checkpoint_cleared
	if _job_is(&"target"):
		return target_down
	if pens_job:
		return pens_job.freed
	return depots.all(func(depot: Node3D) -> bool: return depot.lit)


func _process(delta: float) -> void:
	if not scenes or not scenes.playing():
		elapsed += delta
	_update_raid_line()


## The side goal is done (Raid.side_done): Campaign pays it on a won raid.
func _side_done() -> void:
	if not Raid.active or Raid.side_done or Raid.side == &"":
		return
	Raid.side_done = true
	var goal: Dictionary = Campaign.SIDE_GOALS[Raid.side]
	hud.show_message("Side goal done: %s. Get out with it for %s." % [goal.says, goal.reward], 4.0)


## Says the side goal, once the opening words have gone.
func _side_line() -> void:
	if not Raid.active or Raid.side == &"":
		return
	Story.show_tip(&"side_goal")
	await get_tree().create_timer(14.0, false).timeout
	if is_inside_tree() and not Raid.side_done:
		var goal: Dictionary = Campaign.SIDE_GOALS[Raid.side]
		hud.show_message("Side goal: %s, for %s." % [goal.says, goal.reward], 5.0)


## First-time tips for what the raid opens with: a named man to kill, smoke bombs or bitter
## draughts on the belt. After the screens, so the tip card is up to queue them.
func _opening_tips() -> void:
	if _job_is(&"target"):
		Story.show_tip(&"lieutenant")
	if Raid.active and &"smoke_bomb" in Items.belt:
		Story.show_tip(&"smoke")
	if Raid.active and &"draught" in Items.belt:
		Story.show_tip(&"draught")


func _on_depot_burned(_depot: Node3D) -> void:
	var lit := depots.filter(func(depot: Node3D) -> bool: return depot.lit).size()
	if Raid.active:
		Story.store_fired()
	var what := DistrictOperation.label(DistrictOperation.thing(operation))
	if lit < depots.size():
		# The first catch has the fire's own words (warehouse_fire.gd); the rest spread by themselves.
		if lit > 1 or not warehouse_fire:
			hud.show_message("The fire takes the next.  (%d of %d)" % [lit, depots.size()] if warehouse_fire else "%s catch.  (%d of %d)" % [what, lit, depots.size()], 2.5)
		_update_raid_line()
		return
	_open_yard()
	_update_raid_line()
	hud.show_message("%s are burning.  Get clear: the yard gate is open." % what if warehouse_fire and not warehouse_fire.blown else "%s are burning.  The yard gate is open." % what, 4.0)


func _on_pens_freed() -> void:
	_open_yard()
	_update_raid_line()
	hud.show_message("%s  The yard gate is open." % pens_job.job.through, 4.0)


func _on_dispatches_secured() -> void:
	_open_yard()
	hud.show_message("%s are ours. %s." % [DistrictOperation.label(DistrictOperation.thing(operation)), _yard_order()], 5.0)


func _on_rebel_job_done() -> void:
	_open_yard()
	_update_raid_line()
	hud.show_message("%s %s." % [rebel_job.done_line(), _yard_order()], 6.0)


## What waits in the yard, as an order.
func _yard_order() -> String:
	match _encounter():
		"strand":
			return "Strand waits in the customs yard. Shove him when he calls an order"
		"haldt":
			return "Haldt waits in his hall with his guard"
		"rearguard":
			return "Clear the cellar rearguard"
	return "Find %s in the yard" % DistrictData.get_district(district).officer


func objective_label() -> String:
	if rebel_job:
		return DistrictOperation.label(rebel_job.place())
	if dispatch_job:
		return DistrictOperation.label(operation.get("chest", "the dispatch chest"))
	if _job_is(&"checkpoint") or _job_is(&"target"):
		return DistrictOperation.label(DistrictOperation.place(operation))
	return pens_job.job.map if pens_job else "The stores"


## Who holds the yard: "strand"/"haldt" (the officer and his squad), "rearguard" (a stage-1/2
## raid or a quest job's), or "" (the district's officer alone).
func _encounter() -> String:
	return "rearguard" if quest_rearguard else String(operation.get("encounter", ""))


## Whether this raid's operation stage is that kind of job.
func _job_is(kind: StringName) -> bool:
	return not operation.is_empty() and StringName(operation.get("objective", "")) == kind


## A target job's lieutenant, once he's on his feet; null otherwise.
func _lieutenant() -> Node3D:
	for section: Node3D in sections:
		for enemy: Node3D in section.enemies:
			if is_instance_valid(enemy) and enemy.has_meta(&"lieutenant") and enemy.is_alive():
				return enemy
	return null


func _open_yard() -> void:
	for section in sections:
		if section.kind == "officer":
			for gate in section.gates:
				gate.release("barred")
			# On an open map the yard's rearguard may already be down before the job is done:
			# the hatch opens now, or it never would.
			if section.state == section.State.CLEARED and objective_done():
				_open_hatch()


## The yard is clear and the job done: the cellar hatch opens (once), and a rearguard leaves a
## weapon from one of the crew's lines, at an officer's tier.
func _open_hatch() -> void:
	if exit.active:
		return
	exit.active = true
	if _encounter() == "rearguard" and Raid.active:
		var piece := ItemData.gear(Campaign.weapon_drop(), _officer_tier())
		piece.from = "Off the rearguard, week %d" % Campaign.week
		Items.pick_up(piece)
	_end_soon("The yard is clear. You slip out through the cellar.")


## The last objective is done: the raid ends by itself after a short beat (the hatch still takes
## you out at once), rather than leaving you standing in the yard to walk to it.
const END_BEAT := 3.0
func _end_soon(words: String) -> void:
	await scenes.idle()
	hud.show_message(words, END_BEAT)
	await get_tree().create_timer(END_BEAT, false).timeout
	if is_inside_tree() and outcome == "" and player.is_alive():
		_finish(true)


func _on_quiet_corner_used(_corner: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = raid_seed
	var choice: CanvasLayer = load("res://scripts/ui/advantage_choice.gd").new()
	add_child(choice)
	choice.open(Raid.offer(rng), player)


## The dead courier's satchel: his letter, and a few coins.
func _on_satchel_searched(satchel: Node3D) -> void:
	var found := randi_range(WorldThings.SATCHEL_COIN.x, WorldThings.SATCHEL_COIN.y)
	_add_coins(found)
	Sfx.play("coins", satchel.global_position)
	hud.show_message("A letter in the satchel: %s" % world.letter, 9.0)
	if Raid.active:
		toasts.show_coin(found, "from the courier's satchel")


## A smashed crate: a little coin, and nothing left of it to block the way.
func _on_crate_smashed(crate: Node3D) -> void:
	var found := randi_range(WorldThings.CRATE_COIN.x, WorldThings.CRATE_COIN.y)
	_add_coins(found)
	Sfx.play("door", crate.global_position)
	if crate.has_node("Crate"):
		crate.get_node("Crate").queue_free()
	if Raid.side == &"crates" and world.crates.all(func(c: Node3D) -> bool: return c.spent):
		_side_done()
	for shape in crate.find_children("*", "CollisionShape3D", false, false):
		shape.set_deferred("disabled", true)
	if Raid.active:
		toasts.show_coin(found, "from a smashed crate")


## A gold coffer in a rich room: a few coins left in it.
const COFFER_COIN := Vector2i(4, 9)


func _on_coffer_opened(coffer: Node3D) -> void:
	var found := roundi(randi_range(COFFER_COIN.x, COFFER_COIN.y) * (Campaign.QUIET_COIN if Raid.quiet else 1.0))
	_add_coins(found, true)
	Sfx.play("coins", coffer.global_position)
	if Raid.active:
		toasts.show_coin(found, "from a coffer")


func _on_cache_opened(cache: Node3D) -> void:
	var bonus := _crew_bonus()
	# Upper-city boxes pay for upper-city prices (by the district's tier).
	var coin: Vector2i = STRONGBOX_COIN[clampi(int(DistrictData.get_district(district).get("tier", 1)), 1, 4) - 1]
	var found := roundi(randi_range(coin.x, coin.y) * (1.0 + bonus.get("strongbox_coin", 0.0)) * (Campaign.QUIET_COIN if Raid.quiet else 1.0))
	_add_coins(found, true)
	Sfx.play("coins", cache.global_position)
	if Raid.active:
		toasts.show_coin(found, "from the strongbox")
		# Ravel's file: a Low Town strongbox, once his quest is under way.
		if Story.is_step(&"physician", 0) and DistrictData.get_district(district).get("tier", 1) == 2:
			Story.set_flag("ravel_file")
			hud.show_message("A Commission file in the strongbox: Master Ravel, physician. Alive, with an address.", 5.0)
		# With Ravel in the crew, a Terraces strongbox has the infirmary's poppy ledger.
		if Campaign.crew.has("ravel") and DistrictData.get_district(district).get("tier", 1) == 3 and &"poppy_ledger" not in Items.keepsakes:
			Items.take_keepsake(&"poppy_ledger")
			var ledger: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
			add_child(ledger)
			ledger.open(&"poppy_ledger", Campaign.week)
		# Once Nell has said where she wasn't, a harbour strongbox has the watch's log.
		if Story.has_evidence(&"nell_account") and not Story.has_evidence(&"postern") and DistrictData.get_district(district).get("tier", 1) == 1:
			Story.add_evidence("postern")
			hud.show_message("A harbour watch log in the strongbox. Pinned to the case board.", 4.0)
		# Master key (Nell): never an empty box.
		if bonus.get("master_key", false) or randf() < BOX_VALUABLE_CHANCE:
			Items.pick_up(BOX_VALUABLES.pick_random())
	else:
		hud.show_message("%d coin in the strongbox." % found, 2.5)


## The crew member's raid stats (gear, skills), or nothing outside a campaign raid.
func _crew_bonus() -> Dictionary:
	return Campaign.crew_bonus(Raid.crew_id) if Raid.active else {}


## Named traits the player script doesn't read itself (Campaign.crew_bonus): Dask's tallow stub
## makes each field dressing heal more; Sorn's apron halves burning ground (grenade.gd reads
## the "burn_taken" meta).
func apply_traits(bonus: Dictionary) -> void:
	var base: float = player.get_meta(&"base_bind_heal", player.bind_heal)
	player.set_meta(&"base_bind_heal", base)
	player.bind_heal = base + float(bonus.get("dressing_heal", 0.0))
	player.set_meta(&"burn_taken", float(bonus.get("burn_taken_mult", 1.0)))


## The prison job for this raid's objective (pens_job.gd JOBS), with the quest that asked for it
## here, the prisoners it names and the flag its step waits on.
func _prison_job(objective_id: StringName) -> Dictionary:
	var jobs: Dictionary = load(PENS_JOB).JOBS
	var job: Dictionary = jobs.get(objective_id, jobs.pens).duplicate()
	var asked := Story.job_in(district) if Raid.active else {}
	if StringName(asked.get("objective", "")) == objective_id:
		job.quest = asked.quest
		job.prisoners = asked.get("prisoners", job.prisoners)
		job.flag = Story.current_step(asked.quest).get("when", {}).get("flag", job.flag)
	return job


## Whether it's raining: the week's rain in the campaign, every third seed outside it
## (scripts/fx/weather.gd asks too).
func raining() -> bool:
	if Raid.active:
		return Campaign.week_condition() == &"rain"
	return raid_seed % 3 == 0


## The week's condition takes hold: fog gets anyone behind a man, a feast day slows the
## garrison's blows, rain slackens crossbow strings (crossbowman.gd). Curfew is in the layout
## (Campaign.raid_options) and the strongboxes (crew_bonus).
func _apply_condition() -> void:
	condition = Campaign.week_condition()
	EnemyBase.condition = condition
	EnemyBase.windup_mult = Campaign.DIFFICULTIES[Campaign.difficulty].windup * (Campaign.FEAST_WINDUP if condition == &"feast" else 1.0)
	if condition == &"fog":
		player.behind_mult = maxf(player.behind_mult, 1.5)
	if condition != &"":
		hud.show_message(Campaign.CONDITIONS[condition].brief, 5.0)
	# Going quiet: every blow from behind counts.
	if Raid.quiet:
		player.behind_mult = maxf(player.behind_mult, 1.5)


## What an officer drops: their Named piece the first time they fall, otherwise a piece of
## gear (Light fingers makes it a tier better), and always something to sell. Captain Strand
## also carries his duty roster for the Night of the Gate (frame 2).
func _officer_drops() -> void:
	var data := DistrictData.get_district(district)
	var from := "Dropped by %s, week %d" % [data.officer, Campaign.week]
	if district == &"quays" and &"duty_roster" not in Items.keepsakes:
		Items.take_keepsake(&"duty_roster")
		var view: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
		add_child(view)
		view.open(&"duty_roster", Campaign.week)
	# Lieutenant Varga carries a Commission file: the treasury clerk's statement.
	if district == &"tanners_row" and &"treasury_statement" not in Items.keepsakes:
		Items.take_keepsake(&"treasury_statement")
		var statement: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
		add_child(statement)
		statement.open(&"treasury_statement", Campaign.week)
	# Once Nell has told the postern her way, an officer from Low Town up has the scouts' orders.
	if Story.flashback_done(&"postern") and data.get("tier", 1) >= 2 and &"postern_orders" not in Items.keepsakes:
		Items.take_keepsake(&"postern_orders")
		var orders: UiScreen = load("res://scripts/ui/inspect_view.gd").new()
		add_child(orders)
		orders.open(&"postern_orders", Campaign.week)
	var named := ItemData.named_for(district)
	if named != &"" and district not in Items.named_dropped:
		var piece := ItemData.gear(named)
		piece.from = from
		Items.pick_up(piece)
	else:
		var tier := _officer_tier()
		var line: StringName = [&"sword", &"jack", &"charm"].pick_random()
		if line == &"jack" and randf() < 0.4:
			line = &"leathers"
		var piece := ItemData.gear(Campaign.weapon_drop() if line == &"sword" else line, tier)
		piece.from = from
		Items.pick_up(piece)
	Items.pick_up([&"commission_seal", &"paymasters_purse"].pick_random())
	# Fingersmith (Nell): one more valuable than he meant to carry.
	for i in int(_crew_bonus().get("officer_valuables", 0)):
		Items.pick_up([&"commission_seal", &"paymasters_purse"].pick_random())


## The tier of an officer's piece: up the city, better kit (Waterside 0-1, Low Town 1-2, the
## Terraces and Citadel 2-3), and Light fingers makes it one better.
## An officer's (or rearguard's) gear: a tier below the district's (0 / 0-1 / 1-2 / 2-3), so the
## smith and Pell's man are the road to the top tier.
func _officer_tier() -> int:
	var top := clampi(int(DistrictData.get_district(district).get("tier", 1)), 1, 4)
	return clampi(randi_range(top - 2, top - 1) + int(_crew_bonus().get("officer_tier", 0)), 0, 3)


func _trooper_drops() -> void:
	if randf() < TROOPER_DROP * _crew_bonus().get("trooper_drops", 1.0):
		var line: StringName = [&"sword", &"jack"].pick_random()
		if line == &"jack" and randf() < 0.4:
			line = &"leathers"
		var top := clampi(int(DistrictData.get_district(district).get("tier", 1)), 1, 3)
		var piece := ItemData.gear(Campaign.weapon_drop() if line == &"sword" else line, randi_range(maxi(top - 2, 0), maxi(top - 1, 1)))
		piece.from = "Off a shock trooper, week %d" % Campaign.week
		Items.pick_up(piece)
	# The Smith's Price: the first trooper down gives up his Varn steel.
	if Story.is_active(&"smiths_price") and &"varn_steel" not in Items.keepsakes:
		Items.pick_up(&"varn_steel", "for the smith")


func _add_coins(amount: int, from_strongbox := false) -> void:
	coins_found += amount
	if Raid.active:
		Raid.coins += amount
		if from_strongbox:
			Raid.coin_boxes += amount
		else:
			Raid.coin_bodies += amount


func _on_enemy_defeated(enemy: EnemyBase) -> void:
	# His fall first (RaidScenes): the fight waits for it, then goes on.
	var fell := scenes.has_fall(enemy)
	if fell:
		await scenes.fall(enemy)
		if not is_inside_tree():
			return
	if enemy.coin_drop.y > 0:
		_add_coins(randi_range(enemy.coin_drop.x, enemy.coin_drop.y))
	if Raid.active and (enemy.max_poise >= 60.0):
		Raid.elites += 1
	if Raid.side == &"elite" and enemy.elite != &"":
		_side_done()
	if enemy.has_meta(&"lieutenant") and _job_is(&"target"):
		target_down = true
		_open_yard()
		_update_raid_line()
		hud.show_message("%s is dead. %s." % [DistrictOperation.thing(operation), _yard_order()], 6.0)
	# The Commission's hunter: his warrant, and none of an officer's business (Campaign.finish_raid
	# takes the Notice off).
	if enemy.get("hunter") == true:
		if Raid.active:
			Raid.hunter = Raid.HUNTER_KILLED
			var warrant := ItemData.gear(&"morrows_warrant")
			warrant.from = "Taken off %s, week %d" % [Campaign.HUNTER.name, Campaign.week]
			Items.pick_up(warrant)
		hud.show_message("%s is dead. The Commission will need a new man." % Campaign.HUNTER.name, 6.0)
		return
	if Raid.active:
		Story.enemy_killed(enemy.scene_file_path.get_file().get_basename())
		if enemy.scene_file_path.ends_with("officer.tscn"):
			_officer_drops()
			# His fall showed what he left behind instead.
			if not fell:
				_officer_letter()
		elif enemy.scene_file_path.ends_with("shock_trooper.tscn"):
			_trooper_drops()
	if enemy.scene_file_path.ends_with("officer.tscn") and _encounter() == "":
		exit.active = true
		_update_raid_line()
		_end_soon("%s is down. You slip out through the cellar." % DistrictData.get_district(district).officer)


## A breather after each ambush: a little health back.
func _on_section_cleared(section: Node3D) -> void:
	# Walking a quiet street (no gates) out of a fight doesn't end its drums.
	if section.kind != "street":
		Music.combat(false)
	if not operation.is_empty() or quest_rearguard:
		if section.kind == "objective" and _job_is(&"checkpoint"):
			checkpoint_cleared = true
			_open_yard()
			hud.show_message("%s is broken. %s." % [DistrictOperation.label(DistrictOperation.place(operation)), _yard_order()], 7.0)
		if section.kind == "officer" and objective_done():
			_open_hatch()
	if section.enemy_ids.is_empty() or not player.is_alive():
		return
	player.heal(BREATHER_HEAL)
	if section.kind != "officer":
		hud.show_message("You catch your breath.", 2.0)


func _on_player_died() -> void:
	await get_tree().create_timer(3.0).timeout
	_finish(false)


## From the pause screen: give up. It counts as a failed raid (loot lost, wounded).
func abandon(go_to_hub := true) -> void:
	if outcome != "":
		return
	outcome = "lost"
	if Raid.active:
		Campaign.finish_raid(false, 0, Raid.elites, go_to_hub)
	elif go_to_hub:
		get_tree().reload_current_scene()


func _finish(won: bool) -> void:
	if outcome != "":
		return
	outcome = "won" if won else "lost"
	Music.sting(&"victory" if won else &"defeat")
	# Side goals judged on the way out.
	if won and Raid.active:
		if Raid.side == &"unbound" and player.dressings >= _dressings_in:
			_side_done()
		elif Raid.side == &"swift" and elapsed <= float(Campaign.SIDE_GOALS[&"swift"].seconds):
			_side_done()
	# A fall still playing ends first; then, his officer dead, the street comes back out before the
	# report (RaidScenes.street).
	await scenes.idle()
	if won:
		await scenes.street()
	if Raid.active:
		finished.emit(won)
		hud.show_message("You slip away into the alleys." if won else "Hands drag you out of the gutter.", 2.5)
		await get_tree().create_timer(2.5).timeout
		Campaign.finish_raid(won, Raid.coins, Raid.elites)
	elif finished.get_connections().is_empty():
		# Played on its own (no campaign listening): report and start a fresh raid.
		hud.show_message("Raid %s." % ("won" if won else "lost"), 3.0)
		await get_tree().create_timer(3.0).timeout
		get_tree().reload_current_scene()
	else:
		finished.emit(won)
