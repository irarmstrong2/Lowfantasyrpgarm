extends RefCounted
## What a rebellion job (scripts/raid/rebel_job.gd: the gallows, the informer, bread, the
## armoury) costs or wins once its raid is over. Raid.job says what happened on the raid;
## Campaign.finish_raid applies outcome(): the people's spirits, Notice and flags, its rows on the
## raid report, and its lines in the next Gazette (Campaign._rebellion_news).
##   gallows:      each one hanged costs the people 1 and names them in the Gazette; saving two
##                 or more lifts the people 1. A lost raid hangs all three.
##   collaborator: CHOICES below. Keeping him sets "informer_<district>": while you have one the
##                 raid map shows the side rooms, as the informants do, and the Gazette carries
##                 his word the week after.
##   bread:        won, the people +1 and Notice +1; lost after a store was opened, the Varn hang
##                 people for the flour (the people −1).
##   armoury:      won, the people +1 and "armed_<district>" (its next reprisal is ARMED_REPRISAL
##                 as likely); lost after a rack was opened, they hang whoever they find arms on
##                 (the people −1).

## The armed district's next reprisal is this much as likely (Campaign.roll_reprisals).
const ARMED_REPRISAL := 0.5
## What to do with the informer, in the choice screen's order: what you do ("%s" is what he
## hangs from), what it costs as shown, and the change it makes.
const CHOICES := {
	&"hang": {"does": "Hang him from %s", "costs": "The people +1, Varn notice +1", "morale": 1, "notice": 1},
	&"run": {"does": "Let him run to the Commission with a message", "costs": "Varn notice −1, the people −1", "morale": -1, "notice": -1},
	&"keep": {"does": "Keep him alive, and informing for us", "costs": "No change now. His word comes later", "morale": 0, "notice": 0},
}
const COUNTS := ["Nobody", "One", "Two", "Three", "Four", "Five"]


## {"morale", "notice", "flags", "rows": [[label, words, note, good]], "headline", "story",
## "short" (the hanging in a line, when someone you know has the Gazette's lead), "rumours",
## "briefs" (the Commission's own notices of it, in the Gazette's Notices column)}.
static func outcome(job: Dictionary, won: bool) -> Dictionary:
	var out := {"morale": 0, "notice": 0, "flags": {}, "rows": [], "headline": "", "story": "", "short": "", "rumours": [], "briefs": []}
	match StringName(job.get("kind", "")):
		&"gallows":
			_gallows(job, won, out)
		&"collaborator":
			_collaborator(job, out)
		&"bread":
			_bread(job, won, out)
		&"armoury":
			_armoury(job, won, out)
	return out


static func _gallows(job: Dictionary, won: bool, out: Dictionary) -> void:
	var names: Array = job.get("condemned", [])
	var who: Array = job.get("who", [])
	var place: String = job.get("place", "the gallows")
	# Failing them is the whole scaffold full on Thursday, the ones you cut down taken again.
	var saved: Array = job.get("saved", []) if won else []
	var hanged: Array = names.filter(func(n: String) -> bool: return not n in saved)
	if not saved.is_empty():
		var lift := saved.size() >= 2
		if lift:
			out.morale += 1
		out.rows.append(["The gallows", "Cut down at %s: %s. They're over the roofs by now, and somebody's hiding them." % [place, _list(saved)],
			"The people: +1" if lift else "", true])
		out.rumours.append("%s, cut down off %s by Brenner's lot. The Varn are turning every cellar over for them." % [_list(saved), place])
	if hanged.is_empty():
		if saved.size() == names.size() and not names.is_empty():
			out.headline = "Disorder at %s" % place
			out.story = "%s condemned were carried off the scaffold at %s by the escaped prisoner Brenner and his gang. A reward is offered." % [COUNTS[mini(saved.size(), COUNTS.size() - 1)], place]
		return
	out.morale -= hanged.size()
	var said := "%s hanged at %s before you could reach %s." % [_list(hanged), place, "them" if hanged.size() > 1 else "the rope"]
	if not won:
		said = "Nobody cut them down. %s hanged at %s, and the street was made to watch." % [_list(hanged), place]
	out.rows.append(["The gallows", said, "The people: −%d" % hanged.size(), false])
	out.headline = "%s hanged at %s" % [COUNTS[mini(hanged.size(), COUNTS.size() - 1)], place]
	var lines: Array[String] = []
	for name: String in hanged:
		var i := names.find(name)
		var about: String = who[i] if i >= 0 and i < who.size() else ""
		lines.append(name + (", " + about if about != "" else ""))
	out.story = "Hanged at %s %s: %s." % [place, job.get("crime", "by order"), "; ".join(lines)]
	if not saved.is_empty():
		out.story += " %s more %s carried off by Brenner's gang. A reward is offered." % [COUNTS[mini(saved.size(), COUNTS.size() - 1)], "was" if saved.size() == 1 else "were"]
	out.short = "They hanged %s at %s this week." % [_list(hanged), place]
	out.rumours.append("They've left %s up at %s for the crows. Somebody sat under the rope all night, and the soldiers let them." % [_list(hanged), place])


static func _collaborator(job: Dictionary, out: Dictionary) -> void:
	var choice := StringName(job.get("choice", ""))
	if not CHOICES.has(choice):
		return
	var name: String = job.get("informer", "the informer")
	var trade: String = job.get("trade", "")
	var from: String = job.get("hang_from", "his own sign")
	out.morale += int(CHOICES[choice].morale)
	out.notice += int(CHOICES[choice].notice)
	match choice:
		&"hang":
			out.rows.append(["The informer", "%s hangs from %s. Nobody has cut him down, and nobody will." % [name, from], "The people: +1  ·  Varn notice: +1", true])
			out.rumours.append("Somebody hanged %s the %s from %s. People walk past him and don't look up." % [name, trade, from])
			out.briefs.append("%s, %s and a loyal subject, was murdered by the rebel Brenner's gang. The Commission will find every hand that held the rope." % [name, _a(trade)])
		&"run":
			out.rows.append(["The informer", "%s ran to the Commission with your message, every word of it wrong. The street saw an informer walk away alive." % name, "Varn notice: −1  ·  The people: −1", false])
			out.rumours.append("%s the %s walked off with Varn coin in his pocket and his neck whole. People are asking whose side Brenner's on." % [name, trade])
			out.briefs.append("The Commission thanks %s, %s of %s, whose information is being acted upon." % [name, _a(trade), _district(job)])
		&"keep":
			out.flags["informer_" + String(job.get("district", ""))] = name
			out.rows.append(["The informer", "%s is yours now. What the Varn say in front of him, he'll say to you." % name, "Nothing yet: his word comes later", true])
			out.rumours.append("%s the %s has been very generous with his neighbours lately. He's in a hurry to be liked." % [name, trade])


static func _bread(job: Dictionary, won: bool, out: Dictionary) -> void:
	if won:
		out.morale += 1
		out.notice += 1
		out.rows.append(["The bread line", _or(job.get("won", ""), "The flour went out on the bread line before dawn, and the ovens ran all night."), "The people: +1  ·  Varn notice: +1", true])
		out.rumours.append(_or(job.get("rumour", ""), "Flour on the bread line and nobody asking where it came from. The Varn are asking."))
		out.briefs.append("Flour has been stolen from the Crown stores in %s. Unstamped bread is stolen bread, and whoever eats it will answer for it." % _district(job))
	elif int(job.get("opened", 0)) > 0:
		out.morale -= 1
		var lost := _or(job.get("lost", ""), "The Varn took the flour back off the street, and hanged two who'd been seen eating.")
		out.rows.append(["The bread line", lost, "The people: −1", false])
		out.headline = "Hanged for stolen bread"
		out.story = lost
		out.short = lost


static func _armoury(job: Dictionary, won: bool, out: Dictionary) -> void:
	if won:
		out.morale += 1
		out.flags["armed_" + String(job.get("district", ""))] = true
		out.rows.append(["The armoury", _or(job.get("won", ""), "The arms are under the floorboards now. When the Varn come back, they'll be met."), "The people: +1  ·  A reprisal here is half as likely", true])
		out.rumours.append(_or(job.get("rumour", ""), "There's steel under the floorboards now, where there used to be nothing worth taking."))
		out.briefs.append("Crown arms have gone missing in %s. Any house found holding a blade will be burned, with whoever is inside." % _district(job))
	elif int(job.get("opened", 0)) > 0:
		out.morale -= 1
		var lost := _or(job.get("lost", ""), "The Varn went door to door for the arms. Wherever they found one, they hanged a man from the window.")
		out.rows.append(["The armoury", lost, "The people: −1", false])
		out.headline = "Hanged for hidden arms"
		out.story = lost
		out.short = lost


## "Agna Pruett", "Agna Pruett and Tobin Shaw", "Agna Pruett, Tobin Shaw and Cuddy Marl".
static func _list(names: Array) -> String:
	if names.size() <= 1:
		return "" if names.is_empty() else String(names[0])
	return "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names[-1]]


## "a chandler", "an ostler"; "a tradesman" when there's no trade.
static func _a(trade: String) -> String:
	if trade == "":
		return "a tradesman"
	return ("an " if trade.substr(0, 1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + trade


## The job's district as the Gazette writes it mid-sentence ("the Quays", "Saltmarket").
static func _district(job: Dictionary) -> String:
	var data: Dictionary = DistrictData.DISTRICTS.get(StringName(job.get("district", "")), {})
	return FactionData.mid_sentence(data.name) if data.has("name") else "the city"


static func _or(words: Variant, fallback: String) -> String:
	return String(words) if String(words) != "" else fallback
