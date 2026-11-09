extends Node3D
## One raid on a district: generates the map from a seed, drops the player at the start, and
## runs the flow: fight through → fire the stores (objective) → the officer's yard unbars →
## kill the officer → slip away through the cellar exit. Emits `finished` with the result.
## Campaign raids open behind the district card (scripts/ui/district_card.gd), feed the Story
## (stores fired, kills) and carry the quest tracker, tips and the Tab raid map.

signal finished(won: bool)

const BREATHER_HEAL := 15.0
const CARD := "res://scripts/ui/district_card.gd"
const PENS_JOB := "res://scripts/raid/pens_job.gd"
## Valuables a strongbox may hold, and how often one does.
const BOX_VALUABLES: Array[StringName] = [&"varn_silver", &"salt_permit", &"silver_chalice", &"paymasters_purse"]
const BOX_VALUABLE_CHANCE := 0.4
## How often a shock trooper drops a piece of gear (Keen eye doubles it).
const TROOPER_DROP := 0.12

@export var district: StringName = &"quays"
## 0 picks a random seed.
@export var raid_seed := 0
## The district card while the raid loads (campaign raids only).
@export var show_card := true
## The objective section's template ("depot", "pens", "cold_cellar"). Empty: a quest's job here,
## else the stores.
@export var objective: StringName = &""

var layout: Dictionary
var sections: Array = []
var depots: Array = []
## A job that frees prisoners (the pens, the cold cellar) when a quest asks for it here instead
## of the stores.
var pens_job: Node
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
	var options := Campaign.raid_options()
	if objective != &"":
		options.objective = objective
	elif Raid.active:
		options.objective = Story.job_in(district).get("objective", "depot")
	layout = RaidGenerator.generate(raid_seed, district, options)
	var built := RaidGenerator.build(layout, self)
	sections = built.sections
	depots = built.depots
	exit = built.exit
	quiet_corners = built.quiet
	caches = built.caches
	if not built.pens.is_empty():
		pens_job = load(PENS_JOB).new()
		add_child(pens_job)
		var pens_section: Node3D = sections.filter(func(section: Node3D) -> bool: return section.kind == "objective")[0]
		pens_job.setup(self, pens_section, built.pens, _prison_job(StringName(options.get("objective", "pens"))))
		pens_job.done.connect(_on_pens_freed)
	if Raid.active:
		player.set_crew(Raid.crew_id)
		var bonus := Campaign.crew_bonus(Raid.crew_id)
		player.apply_loadout(bonus)
		player.set_dressings(Campaign.dressings_for_raid(Raid.crew_id))
		apply_traits(bonus)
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
	var data := DistrictData.get_district(district)
	for section in sections:
		section.enemy_defeated.connect(_on_enemy_defeated)
		section.entered.connect(_on_section_entered)
		section.cleared.connect(_on_section_cleared)
		section.officer_health = data.get("officer_health", 1.0)
		if section.kind == "officer":
			for gate in section.gates:
				gate.hold("barred")
	var job: String = pens_job.job.order if pens_job else "Fire the Varn stores"
	hud.show_message.call_deferred("%s.  %s, then find %s." % [data.name, job, data.officer], 5.0)
	_add_screens()
	_start_sound()


## The raid's music and weather: wind always, the harbour on the Quays, rain on some seeds.
func _start_sound() -> void:
	Music.play(&"raid")
	var loops := [&"wind"]
	if district == &"quays":
		loops.append(&"harbour")
	if raid_seed % 3 == 0:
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
	# The cellar grate, marked once the officer falls.
	var way_out: CanvasLayer = load("res://scripts/ui/exit_marker.gd").new()
	way_out.target = exit
	add_child(way_out)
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


func objective_done() -> bool:
	if pens_job:
		return pens_job.freed
	return depots.all(func(depot: Node3D) -> bool: return depot.lit)


func _on_depot_burned(_depot: Node3D) -> void:
	var lit := depots.filter(func(depot: Node3D) -> bool: return depot.lit).size()
	if Raid.active:
		Story.store_fired()
	if lit < depots.size():
		hud.show_message("The stores catch.  (%d of %d)" % [lit, depots.size()], 2.5)
		return
	_open_yard()
	hud.show_message("The stores are burning.  The yard gate is open.", 4.0)


func _on_pens_freed() -> void:
	_open_yard()
	hud.show_message("%s  The yard gate is open." % pens_job.job.through, 4.0)


func _open_yard() -> void:
	for section in sections:
		if section.kind == "officer":
			for gate in section.gates:
				gate.release("barred")


func _on_quiet_corner_used(_corner: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = raid_seed
	var choice: CanvasLayer = load("res://scripts/ui/advantage_choice.gd").new()
	add_child(choice)
	choice.open(Raid.offer(rng), player)


func _on_cache_opened(cache: Node3D) -> void:
	var bonus := _crew_bonus()
	var found := roundi(randi_range(15, 35) * (1.0 + bonus.get("strongbox_coin", 0.0)))
	_add_coins(found, true)
	Sfx.play("coins", cache.global_position)
	if Raid.active:
		toasts.show_coin(found, "from the strongbox")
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
	var named := ItemData.named_for(district)
	if named != &"" and district not in Items.named_dropped:
		var piece := ItemData.gear(named)
		piece.from = from
		Items.pick_up(piece)
	else:
		var tier := clampi(randi_range(0, 1) + int(_crew_bonus().get("officer_tier", 0)), 0, 3)
		var line: StringName = [&"sword", &"jack", &"charm"].pick_random()
		var piece := ItemData.gear(Campaign.weapon_drop() if line == &"sword" else line, tier)
		piece.from = from
		Items.pick_up(piece)
	Items.pick_up([&"commission_seal", &"paymasters_purse"].pick_random())
	# Fingersmith (Nell): one more valuable than he meant to carry.
	for i in int(_crew_bonus().get("officer_valuables", 0)):
		Items.pick_up([&"commission_seal", &"paymasters_purse"].pick_random())


func _trooper_drops() -> void:
	if randf() < TROOPER_DROP * _crew_bonus().get("trooper_drops", 1.0):
		var line: StringName = [&"sword", &"jack"].pick_random()
		var piece := ItemData.gear(Campaign.weapon_drop() if line == &"sword" else line, randi_range(0, 1))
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
	if enemy.coin_drop.y > 0:
		_add_coins(randi_range(enemy.coin_drop.x, enemy.coin_drop.y))
	if Raid.active and (enemy.max_poise >= 60.0):
		Raid.elites += 1
	if Raid.active:
		Story.enemy_killed(enemy.scene_file_path.get_file().get_basename())
		if enemy.scene_file_path.ends_with("officer.tscn"):
			_officer_drops()
		elif enemy.scene_file_path.ends_with("shock_trooper.tscn"):
			_trooper_drops()
	if enemy.scene_file_path.ends_with("officer.tscn"):
		exit.active = true
		Music.play(&"raid")
		hud.show_message("%s is down.  Get out through the cellar grate (marked)." % DistrictData.get_district(district).officer, 8.0)


## A breather after each ambush: a little health back.
func _on_section_cleared(section: Node3D) -> void:
	Music.combat(false)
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
