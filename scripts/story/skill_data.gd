class_name SkillData
extends RefCounted
## Brenner's skill tree (frame 8): three branches of five, each node needing the one before.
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
			{"id": &"iron_grip", "name": "Iron grip", "effect": {"guard_break_time": 0.4},
				"text": "When your guard breaks, you reel for 0.4 seconds instead of 0.8."},
			{"id": &"hold_the_line", "name": "Hold the line", "effect": {"hold_the_line": true},
				"text": "After a parry, blocking costs no stamina for two seconds."},
		]},
		{"id": "veteran", "name": "Veteran", "line": "wind and nerve", "nodes": [
			{"id": &"deep_lungs", "name": "Deep lungs", "effect": {"+max_stamina": 15.0},
				"text": "15 more stamina."},
			{"id": &"light_step", "name": "Light step", "effect": {"dodge_cost": 20.0},
				"text": "A roll costs 20 stamina instead of 25."},
			{"id": &"quick_binding", "name": "Quick binding", "effect": {"bind_time": 0.6},
				"text": "Binding a wound takes 0.6 seconds instead of a full second."},
			{"id": &"steady", "name": "Steady", "effect": {"hurt_time": 0.15},
				"text": "A hit staggers you for half as long."},
			{"id": &"second_wind", "name": "Second wind", "effect": {"second_wind": true},
				"text": "Once a raid, falling below a quarter of your health brings 25 back."},
		]},
		{"id": "looter", "name": "Looter", "line": "coin and kit", "nodes": [
			{"id": &"counting_house", "name": "Counting house", "effect": {"+strongbox_coin": 0.2},
				"text": "Strongboxes give a fifth more coin."},
			{"id": &"keen_eye", "name": "Keen eye", "effect": {"trooper_drops": 2.0},
				"text": "Shock troopers drop gear twice as often."},
			{"id": &"fair_price", "name": "Fair price", "effect": {"+valuable_price": 0.2},
				"text": "Valuables sell for a fifth more."},
			{"id": &"deep_pockets", "name": "Deep pockets", "effect": {"+belt_slots": 1},
				"text": "One more slot on the belt for a fire pot or a flask."},
			{"id": &"light_fingers", "name": "Light fingers", "effect": {"+officer_tier": 1},
				"text": "The piece an officer drops comes one tier better."},
		]},
	],
}


static func branches(crew_id: String) -> Array:
	return TREES.get(crew_id, [])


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


static func can_learn(crew_id: String, learned: Array, id, points: int) -> bool:
	var need := requires(crew_id, id)
	return points > 0 and not learned.has(StringName(id)) and not find(crew_id, id).is_empty() \
		and (need == &"" or learned.has(need))


## Points to spend: one per level gained and one per flashback, less what's been learned.
static func points(level: int, flashbacks: int, learned: Array) -> int:
	return maxi(level - 1 + flashbacks - learned.size(), 0)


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
