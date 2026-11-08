extends Node3D
## One raid on a district: generates the map from a seed, drops the player at the start, and
## runs the flow: fight through → fire the stores (objective) → the officer's yard unbars →
## kill the officer → slip away through the cellar exit. Emits `finished` with the result.

signal finished(won: bool)

const BREATHER_HEAL := 15.0

@export var district: StringName = &"quays"
## 0 picks a random seed.
@export var raid_seed := 0

var layout: Dictionary
var sections: Array = []
var depots: Array = []
var quiet_corners: Array = []
var caches: Array = []
var exit: Node3D
var nav_ready := false
var outcome := ""
var coins_found := 0

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	if Raid.active:
		district = Raid.district
		raid_seed = Raid.raid_seed
	if raid_seed == 0:
		raid_seed = randi_range(1, 2_000_000_000)
	layout = RaidGenerator.generate(raid_seed, district)
	var built := RaidGenerator.build(layout, self)
	sections = built.sections
	depots = built.depots
	exit = built.exit
	quiet_corners = built.quiet
	caches = built.caches
	if Raid.active:
		player.apply_loadout(Campaign.crew_bonus(Raid.crew_id))
		player.set_dressings(Campaign.dressings_for_raid())

	player.global_position = built.start
	player.reset_physics_interpolation()
	$PlayerRig/PlayerCam.teleport_position.call_deferred()
	region.bake_finished.connect(func() -> void: nav_ready = true)
	region.bake_navigation_mesh(true)

	hud.reload_on_death = false
	player.died.connect(_on_player_died)
	for depot in depots:
		depot.burned.connect(_on_depot_burned)
	exit.used.connect(_finish.bind(true))
	for corner in quiet_corners:
		corner.used.connect(_on_quiet_corner_used)
	for cache in caches:
		cache.used.connect(_on_cache_opened)
	for section in sections:
		section.enemy_defeated.connect(_on_enemy_defeated)
		section.cleared.connect(_on_section_cleared)
		if section.kind == "officer":
			for gate in section.gates:
				gate.hold("barred")
	var data := DistrictData.get_district(district)
	hud.show_message.call_deferred("%s.  Fire the Varn stores, then find %s." % [data.name, data.officer], 5.0)


func objective_done() -> bool:
	return depots.all(func(depot: Node3D) -> bool: return depot.lit)


func _on_depot_burned(_depot: Node3D) -> void:
	var lit := depots.filter(func(depot: Node3D) -> bool: return depot.lit).size()
	if lit < depots.size():
		hud.show_message("The stores catch.  (%d of %d)" % [lit, depots.size()], 2.5)
		return
	for section in sections:
		if section.kind == "officer":
			for gate in section.gates:
				gate.release("barred")
	hud.show_message("The stores are burning.  The yard gate is open.", 4.0)


func _on_quiet_corner_used(_corner: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = raid_seed
	var choice: CanvasLayer = load("res://scripts/ui/advantage_choice.gd").new()
	add_child(choice)
	choice.open(Raid.offer(rng), player)


func _on_cache_opened(cache: Node3D) -> void:
	var found := randi_range(15, 35)
	_add_coins(found)
	Sfx.play("coins", cache.global_position)
	hud.show_message("%d coin in the strongbox." % found, 2.5)


func _add_coins(amount: int) -> void:
	coins_found += amount
	if Raid.active:
		Raid.coins += amount


func _on_enemy_defeated(enemy: EnemyBase) -> void:
	if enemy.coin_drop.y > 0:
		_add_coins(randi_range(enemy.coin_drop.x, enemy.coin_drop.y))
	if Raid.active and (enemy.max_poise >= 60.0):
		Raid.elites += 1
	if enemy.scene_file_path.ends_with("officer.tscn"):
		exit.active = true
		hud.show_message("%s is down.  Get out through the cellars." % DistrictData.get_district(district).officer, 5.0)


## A breather after each ambush: a little health back.
func _on_section_cleared(section: Node3D) -> void:
	if section.enemy_ids.is_empty() or not player.is_alive():
		return
	player.heal(BREATHER_HEAL)
	if section.kind != "officer":
		hud.show_message("You catch your breath.", 2.0)


func _on_player_died() -> void:
	await get_tree().create_timer(3.0).timeout
	_finish(false)


func _finish(won: bool) -> void:
	if outcome != "":
		return
	outcome = "won" if won else "lost"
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
