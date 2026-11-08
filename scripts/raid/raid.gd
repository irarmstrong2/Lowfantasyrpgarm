extends Node3D
## One raid on a district: generates the map from a seed, drops the player at the start, and
## runs the flow: fight through → fire the stores (objective) → the officer's yard unbars →
## kill the officer → slip away through the cellar exit. Emits `finished` with the result.

signal finished(won: bool)

@export var district: StringName = &"quays"
## 0 picks a random seed.
@export var raid_seed := 0

var layout: Dictionary
var sections: Array = []
var depots: Array = []
var exit: Node3D
var nav_ready := false
var outcome := ""
var coins_found := 0

@onready var region: NavigationRegion3D = $NavigationRegion3D
@onready var player: CharacterBody3D = $PlayerRig/Player
@onready var hud: CanvasLayer = $PlayerRig/HUD


func _ready() -> void:
	if raid_seed == 0:
		raid_seed = randi_range(1, 2_000_000_000)
	layout = RaidGenerator.generate(raid_seed, district)
	var built := RaidGenerator.build(layout, self)
	sections = built.sections
	depots = built.depots
	exit = built.exit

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
	for section in sections:
		section.enemy_defeated.connect(_on_enemy_defeated)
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


func _on_enemy_defeated(enemy: EnemyBase) -> void:
	if enemy.coin_drop.y > 0:
		coins_found += randi_range(enemy.coin_drop.x, enemy.coin_drop.y)
	if enemy.scene_file_path.ends_with("officer.tscn"):
		exit.active = true
		hud.show_message("%s is down.  Get out through the cellars." % DistrictData.get_district(district).officer, 5.0)


func _on_player_died() -> void:
	await get_tree().create_timer(3.0).timeout
	_finish(false)


func _finish(won: bool) -> void:
	if outcome != "":
		return
	outcome = "won" if won else "lost"
	if finished.get_connections().is_empty():
		# Played on its own (no campaign listening): report and start a fresh raid.
		hud.show_message("Raid %s." % ("won" if won else "lost"), 3.0)
		await get_tree().create_timer(3.0).timeout
		get_tree().reload_current_scene()
	else:
		finished.emit(won)
