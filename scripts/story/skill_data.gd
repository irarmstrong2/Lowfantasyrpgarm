class_name SkillData
extends RefCounted
## The crew's skill trees, Brenner's (frame 8) and Nell's: three branches of five, each node
## needing the one before. CrewData names which tree is whose.
## Points: one per level gained and one per flashback. Learned node ids live in the crew
## entry; Campaign.crew_bonus() folds their effects in.
## Effect keys: "+key" adds to whatever is there, a plain key sets the value.
## Move nodes (docs/mockups/cycle9.html) unlock a move instead of a number: {"kind": "move",
## "move": a CrewData "moves" id (the node's own id too), "name", "text" (plain words, the input
## first), "against": the enemies it's good for, "replaces"/"was": the skill it took the place of
## and what that did, for its card}. effects() gathers them into "moves".

const TREES := {
	"brenner": [
		{"id": "shieldwall", "name": "Shieldwall", "line": "the shield first", "nodes": [
			{"id": &"braced", "name": "Braced", "effect": {"block_cost": 0.65},
				"text": "Blocking costs less: a blow on the shield takes 65% of its damage from stamina instead of 80%."},
			{"id": &"quick_hands", "name": "Quick hands", "effect": {"parry_window": 0.19},
				"text": "A little longer to parry: the window grows from 0.15 to 0.19 seconds after you raise the shield."},
			{"id": &"shield_bash", "kind": "move", "move": &"shield_bash", "name": "Shield bash",
				"text": "F after a parry: the shield's rim in his face. 12 damage, he always staggers, and your next cut is still the riposte. 15 stamina.",
				"against": "Shieldmen; a line of footmen",
				"replaces": "Shoulder in", "was": "the shove hit harder"},
			{"id": &"light_fingers", "name": "Light fingers", "effect": {"+officer_tier": 1},
				"text": "The piece an officer drops comes one tier better."},
			{"id": &"guarded_thrust", "kind": "move", "move": &"guarded_thrust", "name": "Guarded thrust",
				"text": "Attack while blocking: a thrust from behind the shield, which stays up through the wind-up. 20 damage, 18 stamina.",
				"against": "A harbour warden's hook; Commission duellists",
				"replaces": "Hold the line", "was": "free blocking for two seconds after a parry"},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"iron_wall", "name": "Iron wall", "effect": {"iron_wall": true}, "level": 10, "cost": 2,
				"text": "A perfect parry staggers every man within 3 m, not just the one who swung."},
		]},
		{"id": "veteran", "name": "Veteran", "line": "wind and nerve", "nodes": [
			{"id": &"deep_lungs", "name": "Deep lungs", "effect": {"+max_stamina": 15.0},
				"text": "15 more stamina."},
			{"id": &"roll_cut", "kind": "move", "move": &"roll_cut", "name": "Roll cut",
				"text": "Attack late in a roll: come up cutting, a wide stroke. 18 damage to everyone at your front and sides. 16 stamina.",
				"against": "The end man of a footman line; a crossbowman reloading",
				"replaces": "Light step", "was": "a roll cost 20 stamina, not 25"},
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
			{"id": &"overhand_chop", "kind": "move", "move": &"overhand_chop", "name": "Overhand chop",
				"text": "Hold attack half a second: both hands over the top. 45 damage to everyone in front of you. 28 stamina.",
				"against": "Pavisiers; shock troopers",
				"replaces": "Cleave", "was": "the heavy third blow swept everyone in front"},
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
			{"id": &"nell_thrown_knife", "kind": "move", "move": &"nell_thrown_knife", "name": "Thrown knife",
				"text": "F while locked on, over 4 m off: a knife off the belt. 12 damage, and a crossbowman taking aim loses the shot. 3 seconds before the next.",
				"against": "Crossbowmen; grenadiers",
				"replaces": "Keen edge", "was": "cuts did a tenth more damage"},
			{"id": &"nell_kick_in", "kind": "move", "move": &"nell_kick_in", "name": "Kick-in",
				"text": "F as a cut recovers: a boot to the knee, and the next cut follows on as if you never stopped.",
				"against": "Any man she's already cutting",
				"replaces": "Nimble fingers", "was": "each swing cost 3 less stamina"},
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
			{"id": &"nell_turn_the_blade", "kind": "move", "move": &"nell_turn_the_blade", "name": "Turn the blade",
				"text": "F after a catch: turn his blade back on him. He reels for a second and a half, and your next cut is still the riposte.",
				"against": "Any man who swings at her",
				"replaces": "Quick catch", "was": "a twentieth of a second more to catch"},
			{"id": &"nell_slip", "kind": "move", "move": &"nell_slip", "name": "Slip",
				"text": "Attack late in a roll past him: a stab as you go by, 14 damage, counted as from behind.",
				"against": "Commission duellists; shieldmen; pavisiers",
				"replaces": "Ghost", "was": "rolling through a blow made the next cut count as from behind"},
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
			{"id": &"oddo_hook_the_shield", "kind": "move", "move": &"oddo_hook_the_shield", "name": "Hook the shield",
				"text": "F while locked on to a man with a shield: the hook over its rim. His guard is open for a second and a half, and he's pulled 1.5 m to you.",
				"against": "Shieldmen; pavisiers",
				"replaces": "Hook and pull", "was": "the haft sweep broke a guard faster"},
			{"id": &"oddo_bill_edge", "name": "Bill edge", "effect": {"bleed": 2.0},
				"text": "The hooked edge makes them bleed: 2 a second for three seconds."},
			{"id": &"oddo_overhead", "kind": "move", "move": &"oddo_overhead", "name": "Overhead",
				"text": "Hold attack: the whole haft brought down from above. 40 damage, and it breaks a guard.",
				"against": "Pavisiers; shock troopers",
				"replaces": "Reaper", "was": "the spin at the end of the chain struck twice"},
			# The sixth: needs the five before it and level 10, and costs 2 points.
			{"id": &"oddo_sweep_the_line", "name": "Sweep the line", "effect": {"cleave": true}, "level": 10, "cost": 2,
				"text": "The heavy spin strikes every man around you, not just the ones in front."},
		]},
		{"id": "wall", "name": "The wall", "line": "what he stood for", "nodes": [
			{"id": &"oddo_wind", "name": "Long wind", "effect": {"+max_stamina": 15.0},
				"text": "15 more stamina."},
			# 5 under CrewData's dodge_cost of 24.
			{"id": &"oddo_backstep_jab", "kind": "move", "move": &"oddo_backstep_jab", "name": "Backstep jab",
				"text": "Attack late in a roll backwards: a stab at the very end of the haft. 16 damage.",
				"against": "Any man pressing him close",
				"replaces": "Footwork", "was": "a roll cost 5 less stamina"},
			{"id": &"oddo_set_the_haft", "kind": "move", "move": &"oddo_set_the_haft", "name": "Set the haft",
				"text": "Hold right mouse and keep still: butt to the ground, point out. A man who charges onto it is stunned and takes 30.",
				"against": "Shock troopers",
				"replaces": "Planted feet", "was": "a hit staggered him for less time"},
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
			{"id": &"ravel_bleeder", "kind": "move", "move": &"ravel_bleeder", "name": "Bleeder",
				"text": "Hold attack: one slow pull of the saw. He bleeds 4 a second for 4 seconds. 22 stamina.",
				"against": "Big men he can't finish quickly",
				"replaces": "Open vein", "was": "cuts bled 2.5 a second"},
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
			{"id": &"ravel_powder_then_cut", "kind": "move", "move": &"ravel_powder_then_cut", "name": "Powder, then cut",
				"text": "Attack within a second of the powder (F): the cut counts as from behind.",
				"against": "Any man facing him",
				"replaces": "Caustic powder", "was": "the powder broke a guard faster"},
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
			{"id": &"ravel_vitriol", "kind": "move", "move": &"ravel_vitriol", "name": "Vitriol",
				"text": "F while locked on, 3 to 6 m off: a short spray of oil of vitriol. It wears a guard down three times as fast.",
				"against": "Shieldmen; anyone holding a guard",
				"replaces": "Light step", "was": "a roll cost 5 less stamina"},
			{"id": &"ravel_pharmacopoeia", "name": "Pharmacopoeia", "effect": {"+valuable_price": 0.15},
				"text": "Valuables sell for 15% more. He knows what's rare."},
			{"id": &"ravel_lunge", "kind": "move", "move": &"ravel_lunge", "name": "Lunge",
				"text": "Attack late in a roll: out of it and in under his arm. 15 damage.",
				"against": "A crossbowman reloading",
				"replaces": "Composure", "was": "a hit staggered him for less time"},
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


## All learned effects merged: "+key" values add up, plain keys are set. Move nodes ("kind":
## "move") add their move id to "moves" instead (CrewData "moves"; Player.apply_loadout).
static func effects(crew_id: String, learned: Array) -> Dictionary:
	var out := {}
	for id in learned:
		var node := find(crew_id, id)
		if node.get("kind", "") == "move":
			if not out.has("moves"):
				out.moves = []
			out.moves.append(StringName(node.move))
			continue
		for key: String in node.get("effect", {}):
			var value = find(crew_id, id).effect[key]
			if key.begins_with("+"):
				var name := key.trim_prefix("+")
				out[name] = out.get(name, 0.0) + value
			else:
				out[key] = value
	return out
