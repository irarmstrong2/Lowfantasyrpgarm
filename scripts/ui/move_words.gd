extends RefCounted
## Plain words for the moves skills teach (docs/mockups/cycle9.html): how to throw one, its keys
## as bound now (Settings.key_text), what it does and its stamina, from CrewData "moves" and the
## SkillData move nodes. The crew board's move card and Moves line, and the raid briefing's
## "Who goes" line, read them here.

const MARK := preload("res://scripts/ui/move_mark.gd")


## A crew member's move nodes (SkillData "kind": "move"), in tree order.
static func move_nodes(crew_id: String) -> Array:
	var out := []
	for branch: Dictionary in SkillData.branches(crew_id):
		for node: Dictionary in branch.nodes:
			if node.get("kind", "") == "move":
				out.append(node)
	return out


## The move nodes `learned` holds, in tree order.
static func learned_nodes(crew_id: String, learned: Array) -> Array:
	return move_nodes(crew_id).filter(func(node: Dictionary) -> bool: return learned.has(node.id))


## A move's numbers (CrewData "moves").
static func data(crew_id: String, move_id) -> Dictionary:
	return CrewData.get_crew(crew_id).get("moves", {}).get(StringName(move_id), {})


## The input in plain words, F as bound now: "F after a parry", "Hold attack".
static func how(crew_id: String, move_id) -> String:
	var move := data(crew_id, move_id)
	var f := Settings.key_text("shove")
	match move.get("trigger", ""):
		"hold_attack":
			return "Hold attack"
		"after_parry":
			return "%s after a %s" % [f, "parry" if CrewData.get_crew(crew_id).get("has_shield", true) else "catch"]
		"roll_attack":
			return "Attack after a backward roll" if move.get("backward", false) else "Attack late in a roll"
		"locked_f":
			return "%s while locked on" % f
		"block_attack":
			return "Attack while blocking"
		"recovery_f":
			return "%s after a cut" % f
		"hold_block":
			return "Hold block"
		"after_powder":
			return "Attack just after the powder"
	return ""


## The keys to throw it: words and actions in turn (even items words, odd items an action to show
## as its key). `short` is the Moves line's form.
static func keys(crew_id: String, move_id, short := false) -> Array:
	var move := data(crew_id, move_id)
	var shield: bool = CrewData.get_crew(crew_id).get("has_shield", true)
	match move.get("trigger", ""):
		"hold_attack":
			return ["Hold", "attack"] if short else ["Hold", "attack", "half a second"]
		"after_parry":
			if short:
				return ["", "shove", "after a parry" if shield else "after a catch"]
			return ["Turn a blow with" if shield else "Catch a blade with", "block", "then", "shove", "straight after"]
		"roll_attack":
			if move.get("backward", false):
				return ["", "attack", "after rolling back"] if short else ["", "attack", "at the end of a", "dodge", "roll away from him"]
			return ["", "attack", "late in a roll"] if short else ["", "attack", "in the last part of a", "dodge", "roll"]
		"locked_f":
			if move.get("needs", "") == "open_guard":
				return ["", "shove", "locked on a shield"] if short else ["Lock on with", "lock_on", "then", "shove", "when his shield is in reach"]
			if move.has("max_range"):
				return ["", "shove", "locked on, near"] if short 					else ["Lock on with", "lock_on", "then", "shove", "%d to %d m off" % [int(move.get("min_range", 0.0)), int(move.max_range)]]
			if move.has("min_range"):
				return ["", "shove", "locked on, far off"] if short else ["Lock on with", "lock_on", "then", "shove", "over %d m off" % int(move.min_range)]
			return ["", "shove", "locked on"] if short else ["Lock on with", "lock_on", "then", "shove"]
		"block_attack":
			return ["", "attack", "while blocking"] if short else ["Hold", "block", "then", "attack"]
		"recovery_f":
			return ["", "shove", "as a cut recovers"]
		"hold_block":
			return ["Hold", "block"] if short else ["Hold", "block", "past the catch"]
		"after_powder":
			return ["", "attack", "after the powder"] if short else ["Throw the powder with", "shove", "then", "attack", "within a second"]
	return []


## The keys as plain text, with each key's name as bound now.
static func keys_text(parts: Array) -> String:
	var words: Array[String] = []
	for i in parts.size():
		var bit: String = Settings.key_text(parts[i]) if i % 2 == 1 else parts[i]
		if bit != "":
			words.append(bit)
	return " ".join(words)


## The keys drawn: words with key caps between them.
static func key_row(parts: Array, size := 17, colour := UiTheme.PARCHMENT) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in parts.size():
		if i % 2 == 1:
			var cap := UiTheme.key(Settings.key_text(parts[i]), size - 2)
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(cap)
		elif parts[i] != "":
			var words := UiTheme.text(parts[i], size, colour, "body", false)
			words.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(words)
	return row


## What it does, from its numbers: "8 damage. He always staggers."
static func does(crew_id: String, move_id) -> String:
	var move := data(crew_id, move_id)
	var damage := int(move.get("damage", 0.0))
	if move.get("trigger", "") == "hold_block":
		return "A man who charges onto the point takes %d damage." % damage
	var first := "%d damage" % damage
	if move.get("throw", false):
		first = "A knife flies at him: %d damage" % damage
	elif move.has("cone"):
		first = "A spray %d m long: %d damage to everyone in it" % [int(move.cone), damage]
	elif move.has("sweep"):
		first += " in a wide arc" if float(move.get("arc", 0.0)) < 0.0 else " to everyone in front of you"
	var bits: Array[String] = [first + "."]
	if move.has("bleed"):
		bits.append("He bleeds for %d more." % int(float(move.bleed) * int(move.get("bleed_ticks", 1))))
	if move.has("staggers"):
		bits.append("He always staggers.")
	if move.get("guarded", false):
		bits.append("Your guard stays up through the wind-up.")
	if move.get("from_behind", false):
		bits.append("It counts as a blow from behind.")
	if move.has("opens_guard"):
		bits.append("His guard stays open for %s seconds." % str(move.opens_guard))
	if move.has("pull"):
		bits.append("It pulls him toward you.")
	if move.has("guard_wear"):
		bits.append("It wears his guard down.")
	if move.get("keep_chain", false):
		bits.append("Your next cut follows on as if the chain never broke.")
	if move.has("cooldown"):
		bits.append("Once every %d seconds." % int(move.cooldown))
	return " ".join(bits)


## Its stamina: its own cost, or the crew member's plain cut when it names none.
static func stamina(crew_id: String, move_id) -> String:
	var move := data(crew_id, move_id)
	if move.get("trigger", "") == "hold_block":
		return "None to hold it"
	return str(int(move.get("cost", CrewData.get_crew(crew_id).get("attack_cost", 14.0))))


## The briefing's line: "Moves: Shield bash (F after a parry), Roll cut (attack late in a roll)."
## "" when none are learned.
static func briefing_line(crew_id: String, learned: Array) -> String:
	var known: Array[String] = []
	for node: Dictionary in learned_nodes(crew_id, learned):
		var words := how(crew_id, node.move)
		if words.begins_with("Hold") or words.begins_with("Attack"):
			words = words[0].to_lower() + words.substr(1)
		known.append("%s (%s)" % [node.name, words])
	return "" if known.is_empty() else "Moves: %s." % ", ".join(known)
