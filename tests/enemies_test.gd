extends SceneTree
## The newer enemy types, each on its own: what makes them different works.
##   godot --headless --path . -s res://tests/enemies_test.gd

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _shieldman()
	await _butcher()
	await _clerk()
	await _skirmisher()
	await _duellist()
	await _pavisier()
	await _warden()
	await _quays_pool()
	await _officers()
	_flavour()
	_elites()
	if failures.is_empty():
		print("ENEMIES TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _spawn(path: String) -> Node3D:
	var enemy: Node3D = load(path).instantiate()
	enemy.respawn_time = 0.0
	root.add_child(enemy)
	enemy.global_position = Vector3.ZERO
	enemy.bt_player.active = false
	await _frames(2)
	return enemy


## Blows from the front land on the shield and wear his guard; from behind they wound.
func _shieldman() -> void:
	var man = await _spawn("res://scenes/enemies/shieldman.tscn")
	man.body.rotation.y = 0.0  # facing -z
	var health: float = man.health
	man.take_damage(15.0, Vector3(0, 0, -2))
	_expect(man.health == health and man.poise < man.max_poise, "a blow from the front lands on the shield and wears his guard")
	man.poise = man.max_poise
	man.take_damage(15.0, Vector3(0, 0, 2))
	_expect(man.health == health - 15.0, "a blow from behind wounds him (%.0f)" % man.health)
	man.state = man.State.ACTIVE
	man.poise = man.max_poise
	for i in 6:
		man.take_damage(15.0, Vector3(0, 0, -2))
	_expect(man.state == man.State.STAGGER, "enough blows on the shield break his guard")
	man.queue_free()
	await _frames(2)


## His first cut is followed by two quicker ones, then he's open; staggering him breaks the chain.
func _butcher() -> void:
	var butcher = await _spawn("res://scenes/enemies/butcher.tscn")
	var dummy := Node3D.new()
	root.add_child(dummy)
	dummy.global_position = Vector3(0, 0, -1.2)
	var seen: Array[String] = []
	butcher.start_action(&"cut", dummy)
	for i in 240:
		await physics_frame
		var now := String(butcher._action_name) if butcher.state == butcher.State.ACTION else ""
		if now != "" and (seen.is_empty() or seen[-1] != now):
			seen.append(now)
	_expect(seen == ["cut", "cut_quick", "cut_last"], "three cuts in a row (%s)" % [seen])
	butcher.start_action(&"cut", dummy)
	butcher.stagger(Vector3.ZERO, 0.2)
	for i in 60:
		await physics_frame
	_expect(butcher.state == butcher.State.ACTIVE and butcher._cuts_left == 0, "a stagger breaks the chain")
	dummy.queue_free()
	butcher.queue_free()
	await _frames(2)


## He keeps away, and whistles once if he's still standing six seconds after seeing you.
func _clerk() -> void:
	var clerk = await _spawn("res://scenes/enemies/clerk.tscn")
	var player := Node3D.new()
	player.add_to_group("player")
	root.add_child(player)
	player.global_position = Vector3(0, 0, -3)
	var heard := []
	clerk.whistled.connect(func(_e) -> void: heard.append(true))
	for i in 60 * 7:
		await physics_frame
	_expect(heard.size() == 1 and clerk.has_whistled, "he whistles once after six seconds (%d)" % heard.size())
	_expect(clerk.global_position.distance_to(player.global_position) > 3.2, "he backs away from you")
	player.queue_free()
	clerk.queue_free()
	await _frames(2)


## He circles to your back before he strikes.
## The duellist turns two blows from the front, then his guard is spent; from behind he's hurt.
func _duellist() -> void:
	var man = await _spawn("res://scenes/enemies/duellist.tscn")
	var front: Vector3 = man.global_position + (-man.body.global_basis.z) * 2.0
	var back: Vector3 = man.global_position + man.body.global_basis.z * 2.0
	var full: float = man.health
	man.take_damage(10.0, front)
	man.take_damage(10.0, front)
	var turned: bool = is_equal_approx(man.health, full)
	man._riposte = false
	man.take_damage(10.0, front)
	_expect(turned and man.health < full, "the duellist turns two blows from the front, then the third lands (%.0f of %.0f)" % [man.health, full])
	man.parries_left = man.PARRIES
	var before: float = man.health
	man.take_damage(10.0, back)
	_expect(man.health < before, "from behind he's hurt even with his guard up")
	man.queue_free()
	await _frames(2)


## The pavisier stands between you and his crossbowman, and his pavise turns blows from the front.
func _pavisier() -> void:
	var bow = await _spawn("res://scenes/enemies/crossbowman.tscn")
	bow.global_position = Vector3(0, 0, -6)
	bow.set_physics_process(false)
	var man = await _spawn("res://scenes/enemies/pavisier.tscn")
	man.global_position = Vector3(3, 0, -3)
	var player := Node3D.new()
	player.add_to_group("player")
	root.add_child(player)
	player.global_position = Vector3(0, 0, 4)
	for i in 120:
		await physics_frame
	var flat := Vector2(man.global_position.x, man.global_position.z)
	var between: bool = man.ward == bow and flat.distance_to(Vector2(0, -4.4)) < 1.2
	_expect(between, "the pavisier screens his crossbowman (at %s, ward %s)" % [man.global_position, man.ward])
	var full: float = man.health
	man.take_damage(20.0, man.global_position + (-man.body.global_basis.z) * 2.0)
	var held: bool = is_equal_approx(man.health, full)
	man.take_damage(20.0, man.global_position + man.body.global_basis.z * 2.0)
	_expect(held and man.health < full, "the pavise turns a blow from the front; from behind he's hurt")
	player.queue_free()
	man.queue_free()
	bow.queue_free()
	await _frames(2)


## The warden's hook drags whoever it catches to his feet.
func _warden() -> void:
	var man = await _spawn("res://scenes/enemies/warden.tscn")
	man.set_physics_process(false)
	var caught := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	caught.add_child(shape)
	root.add_child(caught)
	caught.global_position = Vector3(0, 1.2, 5)  # clear of the floor an earlier check left
	man._pull(caught)
	await _frames(30)
	var flat := Vector2(caught.global_position.x, caught.global_position.z).length()
	_expect(flat < 2.5, "the warden's hook drags his catch in (%.1f m off)" % flat)
	caught.queue_free()
	man.queue_free()
	await _frames(2)


func _skirmisher() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(40, 1, 40)
	ground.add_child(shape)
	root.add_child(ground)
	ground.global_position = Vector3(0, -0.5, 0)
	var man = await _spawn("res://scenes/enemies/skirmisher.tscn")
	var player := Node3D.new()
	player.add_to_group("player")
	root.add_child(player)
	player.global_position = Vector3(0, 0, -4)  # facing -z, his back toward +z... and toward him
	var struck := false
	for i in 60 * 4:
		await physics_frame
		if man.state == man.State.ACTION:
			struck = true
			break
	var back := player.global_basis.z
	var flat: Vector3 = man.global_position - player.global_position
	flat.y = 0.0  # no floor in this test: he falls while he circles
	var side: float = flat.normalized().dot(back)
	_expect(struck and side > 0.3, "he strikes from behind you (%.2f at %s, player %s)" % [side, man.global_position, player.global_position])
	player.queue_free()
	man.queue_free()
	await _frames(2)


## Every enemy type has its shouts, every district its officer's line and arrival lines, and
## every letter names its officer.
## Officers from the Terraces up: the charge, wrath at half health, and reinforcements.
func _officers() -> void:
	var path := "res://scenes/enemies/officer.tscn"
	var charger: Node3D = await _named(path, DistrictData.get_district(&"outer_ward").officer_signature.merged({"district": &"outer_ward"}))
	var kask: Dictionary = charger.melee_actions
	_expect(float(kask[&"lunge"].damage) == 28.0 and float(kask[&"lunge"].marker) == 8.0 and float(kask[&"lunge"].width) == 2.0, "Kask's lunge is a wide charge")
	_expect(kask[&"sweep"].animation == "2H_Melee_Attack_Chop" and float(kask[&"sweep"].damage) == 22.0 and kask[&"lunge"].animation == "2H_Melee_Attack_Stab", "Kask slams with her wall shield and charges behind it")
	_expect(_animations_missing(charger).is_empty(), "Kask's moves are on the rig (%s)" % [_animations_missing(charger)])
	var mark := Node3D.new()
	root.add_child(mark)
	mark.global_position = charger.global_position + Vector3(0, 0, -8)
	charger.start_action(&"charge", mark)
	_expect(charger._action_name == &"lunge" and charger.state == charger.State.ACTION, "and her charge comes from 6.5-10 m, twice as far")
	charger.queue_free()

	var duellist = await _spawn(path)
	duellist.signature = DistrictData.get_district(&"lindenhall").officer_signature
	var windup: float = duellist.melee_actions[&"sweep"].windup
	duellist.take_damage(duellist.max_health * 0.3, duellist.global_position + Vector3.FORWARD)
	_expect(not duellist.roused, "no wrath above half health")
	duellist.take_damage(duellist.max_health * 0.25, duellist.global_position + Vector3.FORWARD)
	_expect(duellist.roused and is_equal_approx(float(duellist.melee_actions[&"sweep"].windup), windup * 0.7), "Aster's wrath at half health: everything comes quicker")
	duellist.queue_free()

	var caller = await _spawn(path)
	caller.signature = DistrictData.get_district(&"treasury").officer_signature
	var yard := _YardStub.new()
	caller.section = yard
	caller.take_damage(caller.max_health * 0.6, caller.global_position + Vector3.FORWARD)
	_expect(yard.called == [&"shock_trooper"], "Vant lets a shock trooper out when he's hurt (%s)" % [yard.called])
	caller.take_damage(caller.max_health * 0.1, caller.global_position + Vector3.FORWARD)
	_expect(yard.called.size() == 1, "only once")
	caller.queue_free()

	# The lower six: habits, and every officer has a voice.
	for id: StringName in DistrictData.DISTRICTS:
		var sig: Dictionary = DistrictData.get_district(id).get("officer_signature", {})
		_expect(sig.get("line", "") != "" and sig.get("death", "") != "" and sig.get("brief", "") != "", "%s's officer has a voice and a briefing line" % id)
	var vane: Node3D = await _named(path, DistrictData.get_district(&"weavers_steps").officer_signature)
	vane.set_physics_process(false)
	mark.global_position = vane.global_position + Vector3(0, 0, -1.5)
	vane.start_action(&"sweep", mark)
	var beats: Array = [vane._action_name]
	for i in 2:
		vane._end_action()
		var next: StringName = vane._combo_next
		vane._combo_next = &""
		vane.start_action(next, mark)
		beats.append(vane._action_name)
	vane._end_action()
	_expect(beats == [&"sweep", &"sweep_two", &"lunge_beat"], "Vane strikes sweep, sweep, lunge, each following the last (%s)" % [beats])
	_expect(vane._combo_next == &"" and vane.counts_finished == 1, "and the lunge ends her count")
	_expect(vane.melee_actions.has(&"lunge") and _animations_missing(vane).is_empty(), "keeps a lunge for mid range, and her moves are on the rig (%s)" % [_animations_missing(vane)])
	vane.queue_free()
	var far := Node3D.new()
	root.add_child(far)
	far.global_position = Vector3(0, 0, -8)
	for pair in [[&"saltmarket", &"shoot"], [&"candle_lane", &"throw"]]:
		var ranged = await _spawn(path)
		ranged.signature = DistrictData.get_district(pair[0]).officer_signature
		ranged.ranged_cooldown = 0.0
		_expect(ranged.habit_action(&"lunge", far) == pair[1], "%s's officer answers distance with %s" % pair)
		far.global_position = Vector3(0, 0, -2)
		_expect(ranged.habit_action(&"lunge", far) == &"", "but not up close")
		far.global_position = Vector3(0, 0, -8)
		# The tree's ranged band (4.5-14 m): nothing while the habit is cooling down...
		ranged.ranged_cooldown = 3.0
		ranged.start_action(&"ranged", far)
		_expect(ranged.state == ranged.State.ACTIVE, "%s's officer lets the ranged band pass while reloading" % pair[0])
		# ...then a bolt or a burning pot actually flies at a target 8 m off.
		ranged.ranged_cooldown = 0.0
		ranged.start_action(&"ranged", far)
		_expect(ranged._action_name == pair[1], "%s's officer answers the ranged band with %s" % pair)
		var flew := false
		for i in 120:
			await physics_frame
			flew = root.get_children().any(func(n: Node) -> bool: return n.scene_file_path.ends_with("bolt.tscn") if pair[1] == &"shoot" else n.get("flying") == true)
			if flew:
				break
		_expect(flew, "%s's officer's %s really spawns at 8 m" % [pair[0], "bolt" if pair[1] == &"shoot" else "pot"])
		if pair[1] == &"shoot":
			_expect(ranged.model.current_action() == "2H_Ranged_Shoot", "and Ferren plays the shot at release (%s)" % ranged.model.current_action())
		ranged.queue_free()
	far.queue_free()
	var varga = await _spawn(path)
	varga.signature = DistrictData.get_district(&"tanners_row").officer_signature
	var recovery: float = varga.melee_actions[&"sweep"].recovery
	varga.take_damage(varga.max_health * 0.55, varga.global_position + Vector3.FORWARD)
	_expect(is_equal_approx(float(varga.melee_actions[&"sweep"].recovery), recovery * 1.6), "Varga panics at half health: long, open recoveries")
	varga.queue_free()
	var sorn: Node3D = await _named(path, DistrictData.get_district(&"shambles").officer_signature.merged({"district": &"shambles"}))
	var cleaver: Dictionary = sorn.melee_actions
	_expect(sorn.melee_actions.has(&"chop"), "Sorn has a cleaver chop to follow his sweep")
	_expect(cleaver[&"sweep"].animation == "1H_Melee_Attack_Slice_Horizontal" and cleaver[&"lunge"].animation == "1H_Melee_Attack_Slice_Diagonal" and float(cleaver[&"lunge"].lunge) == 13.0, "Sorn swings his cleaver one-handed")
	_expect(_animations_missing(sorn).is_empty(), "Sorn's moves are on the rig (%s)" % [_animations_missing(sorn)])
	_expect(not sorn.model.find_child("2H_Sword", true, false).visible, "and no greatsword shows in his hand")
	sorn.start_action(&"ranged", mark)
	sorn.start_action(&"charge", mark)
	_expect(sorn.state == sorn.State.ACTIVE, "officers without the habit let the ranged and charge bands pass")
	sorn.queue_free()
	var morrow: Node3D = load(path).instantiate()
	morrow.hunter = true
	morrow.signature = load("res://scripts/autoload/campaign.gd").HUNTER.signature
	morrow.respawn_time = 0.0
	root.add_child(morrow)
	morrow.bt_player.active = false
	await _frames(2)
	var hunted: Dictionary = morrow.melee_actions
	_expect(hunted[&"sweep"].animation == "1H_Melee_Attack_Slice_Horizontal" and hunted[&"lunge"].animation == "1H_Melee_Attack_Stab" and float(hunted[&"lunge"].damage) == 28.0, "Morrow fights one-handed, his charge on top")
	_expect(_animations_missing(morrow).is_empty(), "Morrow's moves are on the rig (%s)" % [_animations_missing(morrow)])
	_expect(morrow.model.find_child("1H_Sword", true, false).visible and not morrow.model.find_child("2H_Sword", true, false).visible, "and he carries the one-handed sword")
	morrow.queue_free()
	await _haldt(mark)
	mark.queue_free()
	await _strand()
	await _frames(2)


## A named officer with his signature from the start (his own "moves" are read in _ready).
func _named(path: String, signature: Dictionary) -> Node3D:
	var officer: Node3D = load(path).instantiate()
	officer.signature = signature
	officer.respawn_time = 0.0
	root.add_child(officer)
	officer.bt_player.active = false
	await _frames(2)
	return officer


## The animations an enemy's melee actions name that his rig doesn't have.
func _animations_missing(enemy: Node3D) -> Array:
	var missing := []
	for action: Dictionary in enemy.melee_actions.values():
		if enemy.model._player.get_animation(action.get("animation", "1H_Melee_Attack_Stab")) == null:
			missing.append(action.animation)
	return missing


## Haldt's squad: his own name on the orders, each guard sent to do what he can, no Strand
## softening, and no more orders once he's thrown off his guard.
func _haldt(mark: Node3D) -> void:
	var path := "res://scenes/enemies/officer.tscn"
	var plain: Node3D = load(path).instantiate()
	var full_health: float = plain.max_health
	plain.free()
	var haldt: Node3D = load(path).instantiate()
	haldt.signature = DistrictData.get_district(&"keep").officer_signature.merged({"district": &"keep"})
	haldt.commands_enabled = true
	haldt.respawn_time = 0.0
	root.add_child(haldt)
	haldt.bt_player.active = false
	haldt.set_physics_process(false)
	await _frames(2)
	_expect(is_equal_approx(haldt.max_health, full_health), "Haldt gets none of Strand's first-tier softening (%.0f)" % haldt.max_health)
	var trooper: Node3D = await _spawn("res://scenes/enemies/shock_trooper.tscn")
	var spear: Node3D = await _spawn("res://scenes/enemies/footman.tscn")
	var bow: Node3D = await _spawn("res://scenes/enemies/crossbowman.tscn")
	mark.global_position = Vector3(0, 0, -5)
	trooper.global_position = Vector3(3, 0, 0)
	spear.global_position = Vector3(0, 0, -3.5)
	bow.global_position = Vector3(-4, 0, 0)
	for guard in [trooper, spear, bow]:
		guard.set_physics_process(false)
	haldt.escort.assign([trooper, spear, bow])
	haldt.order_cooldown = 0.0
	haldt.start_action(&"sweep", mark)
	_expect(haldt._action_name == &"command" and haldt._order_words.text.begins_with("Haldt: "), "Haldt calls his own orders (%s)" % haldt._order_words.text)
	haldt._state_time = haldt.ORDER_WINDUP * haldt.windup_mult + 0.01
	haldt._process_custom_action(0.016)
	_expect(haldt._order_words.text == "Haldt: Strike!", "Haldt: Strike! (%s)" % haldt._order_words.text)
	_expect(trooper._action_name == &"charge" and trooper.state == trooper.State.ACTION, "his shock trooper is ordered to charge (%s)" % trooper._action_name)
	_expect(spear._action_name == &"thrust" and bow._action_name == &"shoot", "his spearman thrusts and his crossbowman shoots (%s, %s)" % [spear._action_name, bow._action_name])
	haldt._end_action()
	bow._end_action()
	haldt.roused = true
	haldt.order_cooldown = 0.0
	haldt.start_action(&"sweep", mark)
	_expect(haldt._action_name == &"sweep", "roused, he throws off his guard and gives no more orders (%s)" % haldt._action_name)
	for node in [haldt, trooper, spear, bow]:
		node.queue_free()
	await _frames(2)


## Strand's own weapon and his counted three cuts (DistrictData "weapon", "moves", "combo").
func _strand() -> void:
	var strand: Node3D = load("res://scenes/enemies/officer.tscn").instantiate()
	strand.signature = DistrictData.get_district(&"quays").officer_signature.merged({"district": &"quays"})
	root.add_child(strand)
	strand.set_physics_process(false)
	strand.bt_player.active = false
	await _frames(2)
	var sabre: MeshInstance3D = strand.model.find_child("1H_Sword", true, false)
	var greatsword: MeshInstance3D = strand.model.find_child("2H_Sword", true, false)
	_expect(sabre.visible and not greatsword.visible, "Strand carries his own blade, not the greatsword")
	_expect(strand.model.idle_animation == "Idle", "and stands like a man with a one-handed blade")
	_expect(not strand.melee_actions.has(&"sweep") and strand.melee_actions.has(&"cut_three") and strand.melee_actions.has(&"lunge"), "Strand fights with his own moves")
	_expect(strand.call_name() == "Strand" and strand.squad() == "strand", "and calls his orders as Strand")
	var target := Node3D.new()
	root.add_child(target)
	target.global_position = strand.global_position + Vector3(0, 0, -1.5)
	strand.start_action(&"sweep", target)
	_expect(strand._action_name == &"cut_one", "his close-in attack opens the count")
	strand._end_action()
	_expect(strand._combo_next == &"cut_two", "two follows one")
	strand._combo_next = &""
	strand.start_action(&"cut_two", target)
	strand.stagger(Vector3.ZERO, 0.5)
	_expect(strand._combo_next == &"" and strand.counts_broken == 1, "a stagger between cuts breaks the count")
	strand._recover()
	strand.bt_player.active = false
	strand.start_action(&"cut_three", target)
	strand._end_action()
	_expect(strand._combo_next == &"" and strand.counts_finished == 1, "three ends the count")
	var cuts: Dictionary = strand.melee_actions
	_expect(float(cuts[&"cut_three"].recovery) >= 3.0 * float(cuts[&"cut_one"].recovery), "and leaves him wide open after three")
	target.queue_free()
	strand.queue_free()


class _YardStub extends Node:
	var spawns: Array[Vector3] = [Vector3.ZERO]
	var called: Array = []
	func spawn_wave(ids: Array[StringName], _points: Array[Vector3]) -> void:
		called.append_array(ids)


## Elite soldiers (EnemyBase.ELITES): each trait does what it says, with its tag and more coin.
func _elites() -> void:
	var base: Script = load("res://scripts/enemies/enemy_base.gd")  # by path: autoloads first
	var scene: PackedScene = load("res://scenes/enemies/footman.tscn")
	var plain: Node = scene.instantiate()
	for id: StringName in base.ELITES:
		var man: Node = scene.instantiate()
		man.apply_elite(id)
		var data: Dictionary = base.ELITES[id]
		_expect(man.elite == id and man.has_node("EliteTag") and man.coin_drop == plain.coin_drop * base.ELITE_COIN
			and is_equal_approx(man.max_health, plain.max_health * float(data.get("health", 1.0)))
			and is_equal_approx(man.move_speed, plain.move_speed * float(data.get("speed", 1.0)))
			and is_equal_approx(man.pace, float(data.get("pace", 1.0))) and man.burn_seconds == int(data.get("burn", 0)),
			"an elite %s footman is what it says" % id)
		man.free()
	plain.free()


func _flavour() -> void:
	var barks := load("res://scripts/story/bark_data.gd")
	var sections := load("res://scripts/raid/raid_section.gd")
	var districts := load("res://scripts/raid/district_data.gd")
	for id: StringName in sections.ENEMIES:
		if id not in [&"officer", &"hunter", &"lieutenant"]:  # the hunter is an officer and the lieutenant a shock trooper, with their shouts
			_expect(["spot", "hurt", "ally_down"].all(func(kind: String) -> bool: return barks.line(id, kind) != ""), "%s has its shouts" % id)
	for id: StringName in districts.DISTRICTS:
		_expect(barks.OFFICERS.has(id) and barks.ARRIVALS.get(id, []).size() >= 2, "%s has its officer's line and arrival lines" % id)
	_expect(barks.LETTERS.all(func(l: String) -> bool: return l.count("%s") == 1), "every letter names its officer once")


## The Quays pool fights apart: footmen form a shield line, the crossbowman holds his shot while
## he moves, the tough squares up and rushes, the clerk runs for a door, the warden waits at his
## post and then works round your flank.
func _quays_pool() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(60, 1, 60)
	ground.add_child(shape)
	root.add_child(ground)
	ground.global_position = Vector3(0, -0.5, 0)
	var player := _Target.new()
	player.add_to_group("player")
	root.add_child(player)
	player.global_position = Vector3.ZERO

	# Three footmen closing from the north form a line across your front, in order.
	var men: Array = []
	for x in [-2.0, 0.5, 2.5]:
		var man = await _spawn("res://scenes/enemies/footman.tscn")
		man.set_physics_process(false)
		man.global_position = Vector3(x, 0, -5)
		men.append(man)
	var slots: Array = men.map(func(m) -> Vector3: return m.line_slot(player))
	var ordered: bool = slots[0].x < slots[1].x and slots[1].x < slots[2].x
	var close: bool = slots.all(func(s: Vector3) -> bool: return Vector2(s.x, s.z).length() < 2.2)
	_expect(ordered and close and absf(slots[1].x - slots[0].x - 1.6) < 0.1, "footmen form a line across your front, side by side and in reach (%s)" % [slots])
	men[0].in_line = true
	men[0].body.rotation.y = 0.0
	var before: float = men[0].health
	men[0].take_damage(20.0, men[0].global_position + Vector3(0, 0, -2))
	_expect(is_equal_approx(before - men[0].health, 13.0), "a shield in the line turns part of a blow from the front (%.0f)" % (before - men[0].health))
	men[1].queue_free()
	men[2].queue_free()
	await _frames(2)
	_expect(men[0].line_slot(player) == Vector3.INF, "a footman alone keeps no line")
	men[0].queue_free()

	# The crossbowman holds his shot while he moves to his new mark, and gets there.
	var bow = await _spawn("res://scenes/enemies/crossbowman.tscn")
	bow._shift_to = Vector3(3, 0, 0)
	bow._shift_left = 1.5
	bow.start_action(&"shoot", player)
	_expect(bow.state == bow.State.ACTIVE, "no shot while the crossbowman shifts")
	for i in 60:
		await physics_frame
	_expect(Vector2(bow.global_position.x - 3.0, bow.global_position.z).length() < 1.0, "he moves to his new mark (%s)" % bow.global_position)
	bow.queue_free()

	# The tough squares up, then rushes you into a jab.
	var tough = await _spawn("res://scenes/enemies/gang_tough.tscn")
	tough.global_position = Vector3(0, 0, -6)
	tough._rush_wait = 0.0
	for i in 20:
		await physics_frame
	_expect(tough.rushes == 1 and tough.is_rushing() and Vector2(tough.global_position.x, tough.global_position.z + 6.0).length() < 0.6, "the tough squares up before his rush")
	for i in 70:
		await physics_frame
	var reached: float = Vector2(tough.global_position.x, tough.global_position.z).length()
	_expect(reached < 2.6 and tough.state == tough.State.ACTION, "then rushes you into a jab (%.1f m off)" % reached)
	tough.queue_free()

	# In a hand-built room the clerk runs for its door and whistles there, well before six seconds.
	var clerk = await _spawn("res://scenes/enemies/clerk.tscn")
	clerk.global_position = Vector3(0, 0, -3)
	var room := _DoorRoom.new()
	room.doors = [Vector3(6, 0, -3)]
	root.add_child(room)
	clerk.section = room
	for i in 60 * 3:
		await physics_frame
		if clerk.has_whistled:
			break
	_expect(clerk.has_whistled and clerk.global_position.distance_to(Vector3(6, 0, -3)) < 2.0 and room.called.size() == 2, "the clerk runs for the door and whistles from it (%s)" % clerk.global_position)
	clerk.queue_free()
	room.queue_free()

	# The warden keeps his post until raised; then he works round your flank between casts.
	var warden = await _spawn("res://scenes/enemies/warden.tscn")
	warden.global_position = Vector3(0, 0, -4.5)
	warden.alerted = false
	warden.post_look = Vector3(0, 0, -1)
	player.global_position = Vector3(0, 0, 4)
	for i in 30:
		await physics_frame
	_expect(Vector2(warden.global_position.x, warden.global_position.z + 4.5).length() < 0.3, "the warden keeps his post until he's raised")
	player.global_position = Vector3.ZERO
	warden.alerted = true
	warden._hook_wait = 99.0
	for i in 60:
		await physics_frame
	_expect(absf(warden.global_position.x) > 0.8, "raised, he works round your side (%s)" % warden.global_position)
	warden.queue_free()
	player.queue_free()
	ground.queue_free()
	await _frames(2)


class _Target extends Node3D:
	func is_alive() -> bool:
		return true


class _DoorRoom extends Node3D:
	var hand_built := true
	var doors: Array[Vector3] = []
	var spawns: Array[Vector3] = [Vector3.ZERO]
	var called: Array = []
	func spawn_wave(ids: Array[StringName], _points: Array[Vector3]) -> void:
		called.append_array(ids)


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
