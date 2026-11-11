class_name SkillData
extends RefCounted
## The crew's skill trees, Brenner's (frame 8) and Nell's: three branches of five, each node
## needing the one before. CrewData names which tree is whose.
## Points: one per level gained and one per flashback. Learned node ids live in the crew
## entry; Campaign.crew_bonus() folds their effects in.
## Effect keys: "+key" adds to whatever is there, a plain key sets the value.

const TREES := {
	"brenner": [
		{"id": "shieldwall", "name": "Shieldwall", "line": "the shield first", "nodes": [
			{"id": &"braced", "name": "Braced", "effect": {"block_cost": 0.65},
				"text": "Blocking costs less: a blow on the shield takes 65% of its damage from stamina instead of 80%."},
			{"id": &"quick_hands", "name": "Quick hands", "effect": {"parry_window": 0.19},
				"text": "A little longer to parry: the window grows from 0.15 to 0.19 seconds after you raise the shield."},
			{"id": &"shoulder_in", "name": "Shoulder in", "effect": {"+shove_poise": 15.0},
				"text": "The shove hits harder: 15 more poise damage, enough to stagger most men outright."},
			{"id": &"light_fingers", "name": "Light fingers", "effect": {"+officer_tier": 1},
				"text": "The piece an officer drops comes one tier better."},
			{"id": &"hold_the_line", "name": "Hold the line", "effect": {"hold_the_line": true},
				"text": "After a parry, blocking costs no stamina for two seconds."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"iron_wall", "name": "Iron wall", "effect": {"iron_wall": true}, "level": 10, "cost": 2,
				"text": "A perfect parry staggers every man within 3 m, not just the one who swung."},
		]},
		{"id": "veteran", "name": "Veteran", "line": "wind and nerve", "nodes": [
			{"id": &"deep_lungs", "name": "Deep lungs", "effect": {"+max_stamina": 15.0},
				"text": "15 more stamina."},
			{"id": &"light_step", "name": "Light step", "effect": {"dodge_cost": 20.0},
				"text": "A roll costs 20 stamina instead of 25."},
			{"id": &"deep_pockets", "name": "Deep pockets", "effect": {"+belt_slots": 1},
				"text": "One more slot on the belt for a fire pot or a flask."},
			{"id": &"steady", "name": "Steady", "effect": {"hurt_time": 0.15},
				"text": "A hit staggers you for half as long."},
			{"id": &"second_wind", "name": "Second wind", "effect": {"second_wind": true},
				"text": "Once a raid, falling below a quarter of your health brings 25 back."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"long_night", "name": "Long night", "effect": {"kill_heal": 8.0}, "level": 10, "cost": 2,
				"text": "Every man you kill gives you 8 health back."},
		]},
		{"id": "sword", "name": "The sword", "line": "the killing end", "nodes": [
			{"id": &"edge", "name": "Edge", "effect": {"+damage": 0.15},
				"text": "Every blow does 15% more damage."},
			{"id": &"riposte", "name": "Riposte", "effect": {"riposte_mult": 2.5},
				"text": "The blow after a parry does x2.5 instead of x2."},
			{"id": &"cleave", "name": "Cleave", "effect": {"cleave": true},
				"text": "The heavy third blow sweeps everyone in front of you, not just who it meets."},
			{"id": &"butchers_work", "name": "Butcher's work", "effect": {"opening_mult": 2.0},
				"text": "A staggered man is wide open: your blows on him do x2 instead of x1.5."},
			{"id": &"momentum", "name": "Momentum", "effect": {"kill_stamina": 20.0},
				"text": "Every kill gives you 20 stamina back."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"executioner", "name": "Executioner", "effect": {"executioner": true}, "level": 10, "cost": 2,
				"text": "A heavy blow on a staggered man below a third of his health kills him outright."},
		]},
	],
	# Nell's tree. Ids carry "nell_" so none is shared with Brenner's.
	"nell": [
		{"id": "knives", "name": "Knives", "line": "the short blade", "nodes": [
			{"id": &"nell_keen_edge", "name": "Keen edge", "effect": {"+damage": 0.1},
				"text": "Your cuts do a tenth more damage."},
			{"id": &"nell_nimble_fingers", "name": "Nimble fingers", "effect": {"+swing_discount": 3.0},
				"text": "Each swing costs 3 less stamina. Knives swing often, so it adds up."},
			{"id": &"nell_blind_side", "name": "Blind side", "effect": {"behind_mult": 1.75},
				"text": "A strike from behind does ×1.75 instead of ×1.5."},
			{"id": &"nell_red_ribbon", "name": "Red ribbon", "effect": {"bleed": 2.0},
				"text": "Your cuts make them bleed: 2 a second for three seconds."},
			{"id": &"nell_flurry", "name": "Flurry", "effect": {"flurry": true},
				"text": "The fourth cut of the chain strikes twice."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"nell_unseen", "name": "Unseen", "effect": {"unseen": true}, "level": 10, "cost": 2,
				"text": "A strike from behind gives you back a roll."},
		]},
		{"id": "light_feet", "name": "Light feet", "line": "out of reach", "nodes": [
			# Soft feet sets Nell's roll from 18 to 14; keep it 4 under CrewData's dodge_cost.
			{"id": &"nell_soft_feet", "name": "Soft feet", "effect": {"dodge_cost": 14.0},
				"text": "A roll costs 4 less stamina."},
			{"id": &"nell_long_roll", "name": "Long roll", "effect": {"dodge_reach": 1.2},
				"text": "Your rolls carry you a fifth further."},
			{"id": &"nell_third_roll", "name": "Third roll", "effect": {"+dodge_charges": 1},
				"text": "A third roll in a row before you need a breather."},
			{"id": &"nell_quick_catch", "name": "Quick catch", "effect": {"+catch_window": 0.05},
				"text": "A little longer to catch a blow: a twentieth of a second more."},
			{"id": &"nell_ghost", "name": "Ghost", "effect": {"ghost": true},
				"text": "Roll through a blow and your next cut counts as from behind."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"nell_smoke_and_mirrors", "name": "Smoke and mirrors", "effect": {"vanish": true}, "level": 10, "cost": 2,
				"text": "A caught blade makes every man within 4 m lose you: they reel for two seconds."},
		]},
		{"id": "thief", "name": "Thief", "line": "coin and pockets", "nodes": [
			{"id": &"nell_light_purse", "name": "Light purse", "effect": {"+strongbox_coin": 0.2},
				"text": "Strongboxes give a fifth more coin."},
			{"id": &"nell_fingersmith", "name": "Fingersmith", "effect": {"+officer_valuables": 1},
				"text": "Officers turn out to be carrying one more valuable than they thought."},
			{"id": &"nell_fences_friend", "name": "Fence's friend", "effect": {"+valuable_price": 0.15},
				"text": "Valuables sell for 15% more. The fence remembers a friendly face."},
			{"id": &"nell_deep_pockets", "name": "Lined coat", "effect": {"+belt_slots": 1},
				"text": "One more slot on the belt for a fire pot or a flask, sewn inside where the Varn don't search."},
			{"id": &"nell_master_key", "name": "Master key", "effect": {"master_key": true},
				"text": "Every strongbox you open holds a valuable."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"nell_jackpot", "name": "Jackpot", "effect": {"+strongbox_coin": 1.0}, "level": 10, "cost": 2,
				"text": "Strongboxes hold twice the coin."},
		]},
	],
	"oddo": [
		{"id": "polearm", "name": "Polearm", "line": "the long haft", "nodes": [
			{"id": &"oddo_long_haft", "name": "Long haft", "effect": {"+damage": 0.1},
				"text": "Your strikes do a tenth more damage."},
			{"id": &"oddo_balanced", "name": "Balanced", "effect": {"+swing_discount": 3.0},
				"text": "Each swing costs 3 less stamina."},
			{"id": &"oddo_hook", "name": "Hook and pull", "effect": {"+shove_poise": 15.0},
				"text": "The haft sweep breaks a guard faster: 15 more poise."},
			{"id": &"oddo_bill_edge", "name": "Bill edge", "effect": {"bleed": 2.0},
				"text": "The hooked edge makes them bleed: 2 a second for three seconds."},
			{"id": &"oddo_reaper", "name": "Reaper", "effect": {"flurry": true},
				"text": "The spin at the end of the chain strikes twice."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"oddo_sweep_the_line", "name": "Sweep the line", "effect": {"cleave": true}, "level": 10, "cost": 2,
				"text": "The heavy spin strikes every man around you, not just the ones in front."},
		]},
		{"id": "wall", "name": "The wall", "line": "what he stood for", "nodes": [
			{"id": &"oddo_wind", "name": "Long wind", "effect": {"+max_stamina": 15.0},
				"text": "15 more stamina."},
			# 5 under CrewData's dodge_cost of 24.
			{"id": &"oddo_footwork", "name": "Footwork", "effect": {"dodge_cost": 19.0},
				"text": "A roll costs 5 less stamina."},
			{"id": &"oddo_steady", "name": "Planted feet", "effect": {"hurt_time": 0.15},
				"text": "A hit staggers you for less time."},
			{"id": &"oddo_turn_aside", "name": "Turn aside", "effect": {"+catch_window": 0.05},
				"text": "A little longer to turn a blade with the haft."},
			{"id": &"oddo_second_wind", "name": "Old soldier's luck", "effect": {"second_wind": true},
				"text": "Once a raid, falling to a sliver of health gives you some back."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"oddo_hold_the_gate", "name": "Hold the gate", "effect": {"+shove_poise": 30.0}, "level": 10, "cost": 2,
				"text": "The haft sweep breaks 30 more guard: it puts most men down."},
		]},
		{"id": "soldier", "name": "Soldier", "line": "what the army taught", "nodes": [
			{"id": &"oddo_scavenger", "name": "Scavenger", "effect": {"+strongbox_coin": 0.2},
				"text": "Strongboxes give a fifth more coin."},
			{"id": &"oddo_kit_bag", "name": "Kit bag", "effect": {"+belt_slots": 1},
				"text": "One more slot on the belt for a fire pot or a flask."},
			{"id": &"oddo_quartermaster", "name": "Quartermaster's eye", "effect": {"+valuable_price": 0.15},
				"text": "Valuables sell for 15% more."},
			{"id": &"oddo_salvage", "name": "Salvage", "effect": {"trooper_drops": 2.0},
				"text": "Shock troopers drop twice the loot."},
			{"id": &"oddo_old_rank", "name": "Old rank", "effect": {"+officer_tier": 1},
				"text": "Officers' gear comes a tier better."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"oddo_old_sweat", "name": "Old sweat", "effect": {"old_sweat": true}, "level": 10, "cost": 2,
				"text": "With three or more men within 4 m of you, you take 15% less damage."},
		]},
	],
	"ravel": [
		{"id": "saw", "name": "The saw", "line": "close work", "nodes": [
			{"id": &"ravel_sharp_teeth", "name": "Sharp teeth", "effect": {"+damage": 0.1},
				"text": "Your cuts do a tenth more damage."},
			{"id": &"ravel_steady_hand", "name": "Steady hand", "effect": {"+swing_discount": 3.0},
				"text": "Each cut costs 3 less stamina."},
			{"id": &"ravel_anatomy", "name": "Anatomy", "effect": {"behind_mult": 1.6},
				"text": "He knows where to cut: a strike from behind does x1.6."},
			{"id": &"ravel_open_vein", "name": "Open vein", "effect": {"bleed": 2.5},
				"text": "Your cuts make them bleed: 2.5 a second for three seconds."},
			{"id": &"ravel_amputate", "name": "Amputate", "effect": {"flurry": true},
				"text": "The chop at the end of the chain strikes twice."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"ravel_surgeons_eye", "name": "Surgeon's eye", "effect": {"opening_mult": 2.0}, "level": 10, "cost": 2,
				"text": "A staggered man takes double from your blows, not half again."},
		]},
		{"id": "bottles", "name": "Bottles", "line": "what burns and what heals", "nodes": [
			{"id": &"ravel_spare_rack", "name": "Spare rack", "effect": {"+belt_slots": 1},
				"text": "One more slot on the belt."},
			{"id": &"ravel_strong_brew", "name": "Strong brew", "effect": {"+dressing_heal": 10.0},
				"text": "Field dressings heal 10 more."},
			{"id": &"ravel_caustic", "name": "Caustic powder", "effect": {"+shove_poise": 15.0},
				"text": "The powder breaks a guard faster: 15 more poise."},
			{"id": &"ravel_quick_catch", "name": "Surgeon's reflex", "effect": {"+catch_window": 0.05},
				"text": "A little longer to catch a blade."},
			{"id": &"ravel_last_draught", "name": "Last draught", "effect": {"second_wind": true},
				"text": "Once a raid, falling to a sliver of health gives you some back."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"ravel_wildfire", "name": "Wildfire", "effect": {"pot_radius": 1.5}, "level": 10, "cost": 2,
				"text": "Your fire pots burn half again as wide."},
		]},
		{"id": "physician", "name": "Physician", "line": "the infirmary", "nodes": [
			{"id": &"ravel_fees", "name": "Fees", "effect": {"+strongbox_coin": 0.2},
				"text": "Strongboxes give a fifth more coin."},
			{"id": &"ravel_measured_breath", "name": "Measured breath", "effect": {"+max_stamina": 15.0},
				"text": "15 more stamina."},
			{"id": &"ravel_light_step", "name": "Light step", "effect": {"dodge_cost": 15.0},
				"text": "A roll costs 5 less stamina."},
			{"id": &"ravel_pharmacopoeia", "name": "Pharmacopoeia", "effect": {"+valuable_price": 0.15},
				"text": "Valuables sell for 15% more. He knows what's rare."},
			{"id": &"ravel_composure", "name": "Composure", "effect": {"hurt_time": 0.15},
				"text": "A hit staggers you for less time."},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"ravel_field_surgeon", "name": "Field surgeon", "effect": {"+dressing_heal": 20.0}, "level": 10, "cost": 2,
				"text": "Binding a wound heals 20 more, on top of Strong brew."},
		]},
	],
}


static func branches(crew_id: String) -> Array:
	return TREES.get(CrewData.tree_of(crew_id), [])


static func find(crew_id: String, id) -> Dictionary:
	for branch: Dictionary in branches(crew_id):
		for node: Dictionary in branch.nodes:
			if node.id == StringName(id):
				return node
	return {}


## The node before `id` in its branch, which must be learned first (&"" for the first).
static func requires(crew_id: String, id) -> StringName:
	for branch: Dictionary in branches(crew_id):
		for i in branch.nodes.size():
			if branch.nodes[i].id == StringName(id):
				return &"" if i == 0 else branch.nodes[i - 1].id
	return &""


## Where `id` sits: [branch index, node index], or [-1, -1].
static func position_of(crew_id: String, id) -> Vector2i:
	var list := branches(crew_id)
	for b in list.size():
		for i in list[b].nodes.size():
			if list[b].nodes[i].id == StringName(id):
				return Vector2i(b, i)
	return Vector2i(-1, -1)


## Whether `id` can be learned now: the one before it learned, enough points for its "cost" (1
## unless it says), and the crew member at its "level" (the sixth of each branch needs 10).
static func can_learn(crew_id: String, learned: Array, id, points: int, level := 99) -> bool:
	var need := requires(crew_id, id)
	var node := find(crew_id, id)
	return not node.is_empty() and points >= int(node.get("cost", 1)) and level >= int(node.get("level", 1)) \
		and not learned.has(StringName(id)) and (need == &"" or learned.has(need))


## Points to spend: one per level gained and one per flashback, plus any the crew member joined
## with (CrewData "start_points": Nell's three), less what's been learned.
static func points(level: int, flashbacks: int, learned: Array, start := 0, crew_id := "") -> int:
	var spent := 0
	for id in learned:
		spent += int(find(crew_id, id).get("cost", 1)) if crew_id != "" else 1
	return maxi(level - 1 + flashbacks + start - spent, 0)


## All learned effects merged: "+key" values add up, plain keys are set.
static func effects(crew_id: String, learned: Array) -> Dictionary:
	var out := {}
	for id in learned:
		for key: String in find(crew_id, id).get("effect", {}):
			var value = find(crew_id, id).effect[key]
			if key.begins_with("+"):
				var name := key.trim_prefix("+")
				out[name] = out.get(name, 0.0) + value
			else:
				out[key] = value
	return out
