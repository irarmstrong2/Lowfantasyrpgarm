class_name FactionData
extends RefCounted
## Reprisals, and the factions that court the uprising (docs/design.md "Reprisals" and
## "Factions"): the numbers, the words for a contested district, and what each envoy's choices
## change. Pure data and static helpers, so tests can name it; Campaign keeps the state.

## A free district's chance of a reprisal at the end of each week:
## 10% + 3% per point of Varn Notice − 4% per point of the people's spirits (Campaign.morale).
const REPRISAL_BASE := 0.10
const REPRISAL_PER_NOTICE := 0.03
const REPRISAL_PER_MORALE := 0.04
## Nothing rolls below this much Varn Notice.
const REPRISAL_MIN_NOTICE := 3
## A district freed (or won back) fewer than this many weeks ago is safe.
const REPRISAL_GRACE_WEEKS := 2

## Influence with a faction runs from −3 to +3; its offers open at +2.
const INFLUENCE_MIN := -3
const INFLUENCE_MAX := 3
const OFFER_AT := 2
## Weeks a deal has to stand (the stipend taken, the cut paid) before its faction warms by one.
const STEADY_WEEKS := 4
## While a deal stands its envoy calls again every CHECK_IN_WEEKS to ask whether it still does:
## keeping it costs something each time, and you can end it there.
const CHECK_IN_WEEKS := 3
## The Council won't be seen paying a man the Varn are hunting: the stipend stops at this Notice.
const COUNCIL_DROPS_AT := 7

## The Old Council's coin a week, and what it rises to at +2.
const STIPEND := 40
const STIPEND_AT_OFFER := 60
## The Tallow Men take one coin in ten of a won raid's coin, rounded in Mother Grist's favour.
const TALLOW_SHARE := 10
## What Wick charges for a fire pot or a flask, and his price at +2.
const KIT_PRICE := 20
const KIT_PRICE_AT_OFFER := 15

const FACTIONS := {
	&"council": {"name": "The Old Council", "short": "The Council", "envoy": &"coss"},
	&"tallow": {"name": "The Tallow Men", "short": "The Tallow Men", "envoy": &"wick"},
}

## Who comes to the Old Baths for each faction, the quest that points to him, and the line on a
## quiet week's news when he arrives.
const ENVOYS := {
	&"coss": {"faction": &"council", "quest": &"council_word",
		"arrives": "The Old Council has sent a man down to the Old Baths. Clean boots. He asked for you by name."},
	&"wick": {"faction": &"tallow", "quest": &"tallow_word",
		"arrives": "A lad who smells of hot fat is waiting at the Old Baths. Mother Grist sends her regards."},
}

## What a choice in an envoy's conversation changes. Campaign.choose(id) applies it from the
## dialogue (`do Campaign.choose("coss_stipend")`), and the dialogue window shows it under the
## choice when the response is tagged [#effect=coss_stipend].
##   "envoy"                          whose offer this answers
##   "council", "tallow", "morale"    influence, and the people's spirits, up or down
##   "deal"                           a standing arrangement that begins: "stipend" or "tallow"
##   "notice"                         Varn notice, up or down
##   "end_deal"                       a standing arrangement that ends ("stipend" or "tallow")
##   "later"                          the envoy comes back next week instead
##   "again"                          the envoy calls again in CHECK_IN_WEEKS (so does a new deal)
##   "flag"                           a Campaign flag, for consequences later on
##   "note"                           words for the effect line, after any numbers
const CHOICES := {
	&"coss_stipend": {"envoy": &"coss", "deal": &"stipend", "council": 1, "morale": -1},
	&"coss_later": {"envoy": &"coss", "later": true, "note": "Nothing changes yet. He'll be back next week."},
	&"coss_warehouses": {"envoy": &"coss", "council": -1, "morale": 1},
	&"wick_deal": {"envoy": &"wick", "deal": &"tallow", "tallow": 1},
	&"wick_refuse": {"envoy": &"wick", "tallow": -1},
	&"wick_insult": {"envoy": &"wick", "tallow": -2, "flag": "tallow_grudge", "note": "They'll hold a grudge"},
	# Crew talk (Campaign.talk_done): only shown, never chosen through Campaign.choose.
	&"talk_comfort": {"morale": 1},
	&"talk_hard": {"morale": -1, "note": "They learn from it: +60 experience"},
	# The envoys' calls while a deal stands: keep it, at a price, or end it.
	&"coss_keep": {"envoy": &"coss", "again": true, "notice": 1, "note": "The Council's clerks talk"},
	&"coss_end": {"envoy": &"coss", "end_deal": &"stipend", "council": -1, "morale": 1},
	&"wick_keep": {"envoy": &"wick", "again": true, "morale": -1, "note": "His lads lean on the bread line"},
	&"wick_end": {"envoy": &"wick", "end_deal": &"tallow", "tallow": -2, "flag": "tallow_grudge", "note": "They'll hold a grudge"},
}

## The bread line, the week the Tallow Men's grudge begins (Campaign.tallow_hunting).
const GRUDGE_RUMOUR := "Mother Grist has put coin on the Old Baths crew. Her lads are asking after you on every corner from the Quays to Candle Lane."

## What the Varn come back for in each district: "what" on the City page and the report,
## "notice" in the Gazette (the Commission words it its own way), and the bread line's rumour
## while the district is contested. Districts not listed use their names.
const RETAKEN := {
	&"quays": {"what": "the Quays' warehouses", "notice": "the Quays warehouses",
		"rumour": "The Varn are back in the Quays warehouses. They brought a list of everyone who cheered."},
	&"saltmarket": {"what": "the salt sheds", "notice": "the Saltmarket salt sheds",
		"rumour": "Varn crossbowmen are back on the Saltmarket steps, weighing the salt again. And the men who carry it."},
	&"tanners_row": {"what": "the tannery yards", "notice": "the tannery yards of Tanners' Row",
		"rumour": "The Varn are back in the tannery yards. Nobody will say who showed them the way in."},
}

## What a reprisal costs the Old Baths while the Varn hold a district, by its service, and the
## line when they're driven out. Services not listed use the general lines below.
const SERVICE_LINES := {
	&"smith": {"lost": "The smith's forge is cold", "back": "The smith's forge is lit again."},
	&"fence": {"lost": "The fence won't buy a thing", "back": "The fence is buying again."},
	&"apothecary": {"lost": "The apothecary's shutters stay down", "back": "The apothecary's shutters are up again."},
}

## The City page's last word on a contested district.
const WARNING := "Reprisals come when Varn notice runs high and the people's spirits run low."
const LEGEND := "Contested: the Varn came back"
## (A no-break space keeps "‘to restore" together on the page.)
const NOTICE_TAIL := "‘to restore order’. Residents are reminded that order is a privilege."


# --- Reprisals ------------------------------------------------------------------------------

## This week's chance of a reprisal on each free district, from Varn Notice and the people's
## spirits (0 to 10 each).
static func reprisal_chance(notice: int, morale: int) -> float:
	if notice < REPRISAL_MIN_NOTICE:
		return 0.0
	return maxf(0.0, REPRISAL_BASE + REPRISAL_PER_NOTICE * notice - REPRISAL_PER_MORALE * morale)


## "The Quays" -> "the Quays", for the middle of a sentence.
static func mid_sentence(name: String) -> String:
	return "t" + name.substr(1) if name.begins_with("The ") else name


static func _place(district: StringName, key: String) -> String:
	if RETAKEN.has(district):
		return RETAKEN[district][key]
	return mid_sentence(DistrictData.get_district(district).name)


static func _lost(service: StringName) -> String:
	if service == &"":
		return "The Varn are digging in"
	if SERVICE_LINES.has(service):
		return SERVICE_LINES[service].lost
	return "No %s at the Old Baths" % service


static func _back(service: StringName) -> String:
	if service == &"":
		return "The district is free again."
	if SERVICE_LINES.has(service):
		return SERVICE_LINES[service].back
	return "The Old Baths has its %s back." % service


## The City page (frame 4): "The Varn came back for the Quays' warehouses in week 9. The
## smith's forge is cold until you drive them out."
static func contested_text(district: StringName, since_week: int, service: StringName) -> String:
	return "The Varn came back for %s in week %d. %s until you drive them out." % [_place(district, "what"), since_week, _lost(service)]


## The report's line for a reprisal this week.
static func reprisal_line(district: StringName, service: StringName) -> String:
	return "The Varn came back for %s. %s until you drive them out." % [_place(district, "what"), _lost(service)]


## The briefing's note for a raid on a contested district.
static func briefing_line(district: StringName, since_week: int, service: StringName) -> String:
	var back := _back(service)
	return "The Varn came back for %s in week %d. Win here and %s" % [_place(district, "what"), since_week, back[0].to_lower() + back.substr(1)]


## The report's Hold note after a raid on a contested district.
static func driven_out_line(district: StringName, service: StringName) -> String:
	return "The Varn are driven out of %s. %s" % [mid_sentence(DistrictData.get_district(district).name), _back(service)]


static func still_held_line(district: StringName) -> String:
	return "The Varn still hold %s." % _place(district, "what")


## The bread line's talk while a district is contested.
static func contested_rumour(district: StringName) -> String:
	if RETAKEN.has(district):
		return RETAKEN[district].rumour
	return "The Varn are back in %s. Nobody will say who showed them the way in." % mid_sentence(DistrictData.get_district(district).name)


## The Gazette's boxed notice (frame 5) for the week's reprisals.
static func gazette_notice(districts: Array) -> Dictionary:
	var names: Array[String] = []
	var places: Array[String] = []
	for id: StringName in districts:
		names.append(mid_sentence(DistrictData.get_district(id).name))
		places.append(_place(id, "notice"))
	if districts.size() == 1:
		return {"title": "Reprisal in %s" % names[0], "text": "A Varn company has retaken %s %s" % [places[0], NOTICE_TAIL]}
	return {"title": "Reprisals in %s" % _listed(names), "text": "Varn companies have retaken %s %s" % [_listed(places), NOTICE_TAIL]}


static func _listed(words: Array[String]) -> String:
	if words.size() <= 1:
		return "".join(words)
	return ", ".join(words.slice(0, words.size() - 1)) + " and " + words[-1]


# --- Choices and their effect lines ----------------------------------------------------------

## A whole number with its sign, as the standing bars and effect lines show it: "+1", "−2", "0".
static func signed(value: int) -> String:
	if value > 0:
		return "+%d" % value
	if value < 0:
		return "−%d" % -value
	return "0"


## What a choice changes, in parts for the dialogue window: {"text"} alone, or {"text",
## "value", "up"} where the value is coloured up or down. `stipend` is the Council's coin a
## week as it stands. An id that isn't a choice is shown as written.
static func effect_parts(choice: String, stipend := STIPEND) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var data: Dictionary = CHOICES.get(StringName(choice), {})
	if data.is_empty():
		if choice != "":
			parts.append({"text": choice})
		return parts
	match data.get("deal", &""):
		&"stipend":
			parts.append({"text": "+%d coin a week" % stipend})
		&"tallow":
			parts.append({"text": "A tenth of raid coin to Mother Grist"})
			parts.append({"text": "Pots and flasks for sale here"})
	match data.get("end_deal", &""):
		&"stipend":
			parts.append({"text": "No more coin from the Council"})
		&"tallow":
			parts.append({"text": "No more tenth, and no barrow"})
	for faction: StringName in FACTIONS:
		var by: int = data.get(String(faction), 0)
		if by != 0:
			parts.append({"text": FACTIONS[faction].short + ":", "value": signed(by), "up": by > 0})
	var morale: int = data.get("morale", 0)
	if morale != 0:
		parts.append({"text": "The people:", "value": signed(morale), "up": morale > 0})
	var notice: int = data.get("notice", 0)
	if notice != 0:
		parts.append({"text": "Varn notice:", "value": signed(notice), "up": notice < 0})
	if data.has("note"):
		parts.append({"text": data.note})
	return parts


## The effect line as plain words: "+40 coin a week · The Council: +1 · The people: −1".
static func effect_line(choice: String, stipend := STIPEND) -> String:
	var words: Array[String] = []
	for part: Dictionary in effect_parts(choice, stipend):
		words.append(part.text + (" " + part.value if part.has("value") else ""))
	return " · ".join(words)
