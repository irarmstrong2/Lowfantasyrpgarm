extends Node
## What the crew owns, and what a raid picks up.
## - Worn gear per crew member (weapon, armour, trinket) and the spare gear in the stores.
## - Kit in the stores (fire pots, flasks) and the belt filled from it in the raid briefing.
## - Valuables in the stores, sold to Pell's man (half worth) or the fence (full worth).
## - Pell's man's weekly stock of gear for sale (the quartermaster), and the fence's piece.
## - Keepsakes: story items, each pinning a card to the case board.
## - The raid's pack: gear and valuables found on this raid, lost if the raid fails.
## Gear is stored as {"id", "tier"} (see ItemData). Saved inside the campaign save.

signal changed
## Something was picked up on a raid: `entry` is an item id or a gear entry, `note` the toast's
## second line.
signal picked_up(entry, note: String)

const START_KIT := {&"fire_pot": 2, &"flask": 1}

var worn := {}  # crew_id -> {"weapon": entry, "armour": entry, "trinket": entry} ({} = empty)
var spare: Array = []  # gear entries in the stores
var kit := {}  # id -> count in the stores
var valuables := {}  # id -> count in the stores
var keepsakes: Array[StringName] = []
## Officers whose Named piece has already dropped (only the first fall drops it).
var named_dropped: Array[StringName] = []
## How far each crew member's look has come (0-3): the best ordinary armour tier they've worn.
## Named armour shows this stage instead of its own (armour_stage()).
var stage := {}  # crew_id -> int
## The fence's piece for sale this week (a gear entry, or {}), and the week it was set.
var fence_offer := {}
var fence_week := 0
## Pell's man's stock (the quartermaster, docs/mockups/cycle5.html frame 1): six gear entries for
## the week, a sold mark for each, the week they were set, and whether the last is the fence's piece.
var stock: Array = []
var stock_sold: Array = []
var stock_week := 0
var stock_fence := false

## The raid in progress.
var belt: Array[StringName] = []  # one kit id per slot, &"" when empty
var pack_gear: Array = []
var pack_valuables := {}


func _ready() -> void:
	reset()


func reset() -> void:
	worn = {}
	stage = {}
	outfit("brenner")
	spare.clear()
	kit = START_KIT.duplicate()
	valuables.clear()
	keepsakes.clear()
	named_dropped.clear()
	fence_offer = {}
	fence_week = 0
	stock = []
	stock_sold = []
	stock_week = 0
	stock_fence = false
	_clear_raid()
	changed.emit()


func _clear_raid() -> void:
	belt.clear()
	pack_gear.clear()
	pack_valuables.clear()


# --- Gear -----------------------------------------------------------------------------

func wearing(crew_id: String) -> Dictionary:
	if not worn.has(crew_id):
		worn[crew_id] = {"weapon": {}, "armour": {}, "trinket": {}}
	return worn[crew_id]


## What a crew member arrives wearing (CrewData's starting gear), all of it Rusted.
func outfit(crew_id: String) -> void:
	var start: Dictionary = CrewData.get_crew(crew_id).get("start_gear", {})
	var slots := {}
	for slot: String in ItemData.SLOTS:
		slots[slot] = ItemData.gear(start[slot], 0) if start.has(slot) else {}
	worn[crew_id] = slots
	changed.emit()


## Puts spare piece `index` on `crew_id`; what was in that slot goes back to the stores.
func wear(crew_id: String, index: int) -> void:
	if index < 0 or index >= spare.size():
		return
	var piece: Dictionary = spare[index]
	var slot: String = ItemData.get_item(piece.id).slot
	var gear := wearing(crew_id)
	spare.remove_at(index)
	if not gear[slot].is_empty():
		spare.insert(index, gear[slot])
	gear[slot] = piece
	_note_stage(crew_id)
	changed.emit()


## The look's stage (0-3) for the worn armour: an ordinary piece shows its own tier; a Named
## piece (or none) shows the best they've earned. Brenner's wardrobe and dread read this.
func armour_stage(crew_id: String) -> int:
	var piece: Dictionary = wearing(crew_id).get("armour", {})
	if piece.is_empty() or ItemData.is_named(piece.id):
		return int(stage.get(crew_id, 0))
	return int(piece.get("tier", 0))


func _note_stage(crew_id: String) -> void:
	var piece: Dictionary = wearing(crew_id).get("armour", {})
	if not piece.is_empty() and piece.id == &"jack":
		stage[crew_id] = maxi(int(stage.get(crew_id, 0)), int(piece.get("tier", 0)))


## What worn gear adds: damage (fraction), health, stamina, and Named traits.
func bonus(crew_id: String) -> Dictionary:
	var out := {"damage": 0.0, "health": 0.0, "stamina": 0.0}
	for slot: String in wearing(crew_id):
		var stats := ItemData.stats(wearing(crew_id)[slot])
		for key: String in stats:
			if stats[key] is bool:
				out[key] = stats[key]
			else:
				out[key] = out.get(key, 0.0) + stats[key]
	return out


## The smith's work on a worn piece: one tier up, Masterwork at most, never a Named piece.
func can_reforge(crew_id: String, slot: String) -> bool:
	var piece: Dictionary = wearing(crew_id).get(slot, {})
	return not piece.is_empty() and not ItemData.is_named(piece.id) and int(piece.tier) < 3


func reforge(crew_id: String, slot: String) -> void:
	if can_reforge(crew_id, slot):
		wearing(crew_id)[slot].tier += 1
		_note_stage(crew_id)
		changed.emit()


# --- Kit ------------------------------------------------------------------------------

## Fills the belt from the stores for a raid (the briefing's choice); slots left empty stay &"".
func fill_belt(choice: Array) -> void:
	_clear_raid()
	for id in choice:
		id = StringName(id)
		if id != &"" and kit.get(id, 0) > 0:
			kit[id] -= 1
			belt.append(id)
		else:
			belt.append(&"")
	changed.emit()


func belt_count(id: StringName) -> int:
	return belt.count(id)


## Uses one of `id` from the belt; false when there's none left.
func use_kit(id: StringName) -> bool:
	var at := belt.find(id)
	if at < 0:
		return false
	belt[at] = &""
	changed.emit()
	return true


# --- Raid pickups ---------------------------------------------------------------------

## Something found on a raid goes into the pack; keepsakes are kept at once.
func pick_up(entry, note := "") -> void:
	var id: StringName = entry.id if entry is Dictionary else StringName(entry)
	match ItemData.get_item(id).get("kind", ""):
		"gear":
			pack_gear.append(entry if entry is Dictionary else ItemData.gear(id))
			if ItemData.is_named(id):
				named_dropped.append(ItemData.get_item(id).officer)
		"valuable":
			pack_valuables[id] = pack_valuables.get(id, 0) + 1
		"kit":
			kit[id] = kit.get(id, 0) + 1
		"keepsake":
			take_keepsake(id)
	picked_up.emit(entry, note)
	changed.emit()


## Keeps a story item, and pins its card to the case board.
func take_keepsake(id: StringName) -> void:
	if id in keepsakes:
		return
	keepsakes.append(id)
	var evidence: StringName = ItemData.get_item(id).get("evidence", &"")
	if evidence != &"":
		Story.add_evidence(evidence)
	changed.emit()


## Gives up a keepsake (Varn steel to the smith).
func hand_over(id: StringName) -> void:
	keepsakes.erase(id)
	changed.emit()


## At the raid's end: a win brings the pack home to the stores, a loss loses it. Unused kit on
## the belt goes back to the stores either way. Returns the loot for the report.
func raid_finished(won: bool) -> Array:
	var loot := []
	if won:
		for piece in pack_gear:
			spare.append(piece)
			loot.append(piece)
		for id: StringName in pack_valuables:
			valuables[id] = valuables.get(id, 0) + pack_valuables[id]
			loot.append({"id": id, "count": pack_valuables[id]})
	for id in belt:
		if id != &"":
			kit[id] = kit.get(id, 0) + 1
	_clear_raid()
	changed.emit()
	return loot


# --- Selling and the fence ------------------------------------------------------------

## What one valuable fetches: half at Pell's man, full worth at the fence, plus Fair price.
func price(id: StringName, at_fence: bool, bonus_fraction := 0.0) -> int:
	var base := ItemData.worth(id) * (1.0 if at_fence else 0.5)
	return roundi(base * (1.0 + bonus_fraction))


func sell(id: StringName, at_fence: bool, bonus_fraction := 0.0) -> int:
	if valuables.get(id, 0) <= 0:
		return 0
	valuables[id] -= 1
	if valuables[id] <= 0:
		valuables.erase(id)
	changed.emit()
	return price(id, at_fence, bonus_fraction)


## One random piece of gear a week at the fence: Issue or Forged.
func fence_piece(week: int) -> Dictionary:
	if fence_week != week:
		fence_week = week
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([week, "fence"])
		var lines := [&"sword", &"jack", &"charm"]
		var line: StringName = lines[rng.randi() % lines.size()]
		var tier := rng.randi_range(1, 2)
		if line == &"sword":
			# Knives instead, sometimes, once Nell is in the crew.
			line = Campaign.weapon_drop(rng)
		fence_offer = ItemData.gear(line, tier)
	return fence_offer


func buy_fence_piece() -> void:
	if fence_offer.is_empty():
		return
	spare.append(fence_offer)
	fence_offer = {}
	changed.emit()


func valuables_worth(at_fence := true) -> int:
	var total := 0
	for id: StringName in valuables:
		total += price(id, at_fence) * valuables[id]
	return total


# --- Pell's man's stock (the quartermaster) -------------------------------------------

const STOCK_SIZE := 6
## He sells at two and a half times a piece's worth: Forged about 150, Masterwork about 300.
const STOCK_MARKUP := 2.5
## Three weapons, two armour, a charm.
const STOCK_SLOTS := ["weapon", "weapon", "weapon", "armour", "armour", "trinket"]
## How likely each tier is, by how far it is below the best the city allows (best, one below,
## two below); anything further down isn't stocked.
const STOCK_TIER_WEIGHTS := [5, 3, 1]


## The best tier he can get: Issue from the start, Forged once a Low Town (tier 2) district is
## free, Masterwork once a Terraces (tier 3) one is.
func stock_best_tier() -> int:
	for tier in [3, 2]:
		if DistrictData.in_tier(tier).any(func(id: StringName) -> bool: return Campaign.is_free(id)):
			return tier
	return 1


## The lines he stocks, by slot: every crew member's weapons (second lines too), both armour
## lines, and charms.
func stock_lines() -> Dictionary:
	var weapons: Array[StringName] = []
	for id: String in Campaign.crew:
		for line: StringName in CrewData.weapon_lines(id):
			if line not in weapons:
				weapons.append(line)
	if weapons.is_empty():
		weapons.append(&"sword")
	return {"weapon": weapons, "armour": [&"jack", &"leathers"], "trinket": [&"charm"]}


## This week's six pieces: the same all week, new after a raid (like fence_piece). One is always
## the best tier the city allows; the rest lean that way. Once the fence deals here (Saltmarket
## freed), his piece of the week takes the last place, in place of one of its kind.
func quartermaster_stock(week: int) -> Array:
	if stock_week == week and stock.size() == STOCK_SIZE:
		return stock
	stock_week = week
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Campaign.rng_seed, week, "quartermaster"])
	var slots: Array = STOCK_SLOTS.duplicate()
	var fence := {}
	stock_fence = Campaign.has_service(&"fence")
	if stock_fence:
		fence = fence_piece(week)
		var kind: String = ItemData.get_item(fence.id).slot if not fence.is_empty() else "weapon"
		slots.remove_at(slots.rfind(kind))
	var best := stock_best_tier()
	var lead := rng.randi() % slots.size()
	var lines := stock_lines()
	var bags := {}
	stock = []
	for i in slots.size():
		var slot: String = slots[i]
		var piece := {}
		# A line not yet drawn for this slot where there is one, and no piece twice.
		for attempt in 8:
			if bags.get(slot, []).is_empty():
				bags[slot] = lines[slot].duplicate()
			var line: StringName = bags[slot][rng.randi() % bags[slot].size()]
			piece = ItemData.gear(line, best if i == lead else _stock_tier(rng, best))
			if piece not in stock:
				bags[slot].erase(line)
				break
		stock.append(piece)
	if stock_fence:
		stock.append(fence)
	stock_sold = []
	for piece: Dictionary in stock:
		stock_sold.append(piece.is_empty())
	return stock


func _stock_tier(rng: RandomNumberGenerator, best: int) -> int:
	var total := 0
	for tier in best + 1:
		total += _tier_weight(tier, best)
	var roll := rng.randi() % total
	for tier in range(best, -1, -1):
		roll -= _tier_weight(tier, best)
		if roll < 0:
			return tier
	return best


func _tier_weight(tier: int, best: int) -> int:
	# Never Rusted: everyone starts in it, so nobody would pay for it.
	if tier < 1:
		return 0
	var below := best - tier
	return STOCK_TIER_WEIGHTS[below] if below < STOCK_TIER_WEIGHTS.size() else 0


## Whether stock piece `index` is still for sale.
func stock_open(index: int) -> bool:
	return index >= 0 and index < stock.size() and not stock[index].is_empty() and not bool(stock_sold[index])


## What he asks for stock piece `index`; -1 when there's nothing there.
func stock_price(index: int) -> int:
	if index < 0 or index >= stock.size() or stock[index].is_empty():
		return -1
	return roundi(ItemData.worth(stock[index]) * STOCK_MARKUP)


## Stock piece `index` into the stores, its place marked sold (Campaign.buy_gear takes the coin).
## False when it's gone already.
func buy_stock(index: int) -> bool:
	if not stock_open(index):
		return false
	spare.append(stock[index].duplicate())
	stock_sold[index] = true
	if stock_fence and index == stock.size() - 1:
		fence_offer = {}
	changed.emit()
	return true


# --- Saving ---------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"worn": worn, "spare": spare, "kit": kit, "valuables": valuables, "keepsakes": keepsakes,
		"named_dropped": named_dropped, "fence_offer": fence_offer, "fence_week": fence_week, "stage": stage,
		"stock": stock, "stock_sold": stock_sold, "stock_week": stock_week, "stock_fence": stock_fence}


func from_dict(data: Dictionary) -> void:
	reset()
	worn = {}
	for crew_id: String in data.get("worn", {}):
		var slots := {}
		for slot: String in data.worn[crew_id]:
			slots[slot] = _entry(data.worn[crew_id][slot])
		worn[crew_id] = slots
	if worn.is_empty():
		reset()
	spare = data.get("spare", []).map(_entry)
	kit = _counts(data.get("kit", START_KIT))
	valuables = _counts(data.get("valuables", {}))
	for id in data.get("keepsakes", []):
		keepsakes.append(StringName(id))
	for id in data.get("named_dropped", []):
		named_dropped.append(StringName(id))
	fence_offer = _entry(data.get("fence_offer", {}))
	fence_week = int(data.get("fence_week", 0))
	stage = {}
	for crew_id: String in data.get("stage", {}):
		stage[crew_id] = int(data.stage[crew_id])
	# Optional: saves from before the quartermaster have no stock; it's drawn on the first visit.
	stock = data.get("stock", []).map(_entry)
	var sold: Array = data.get("stock_sold", [])
	stock_sold = []
	for i in stock.size():
		stock_sold.append(stock[i].is_empty() or (i < sold.size() and bool(sold[i])))
	stock_week = int(data.get("stock_week", 0))
	stock_fence = bool(data.get("stock_fence", false))
	changed.emit()


## A save from before items (version 2): Brenner's weapon tier becomes the matching sword.
func from_weapon_tier(tier: int) -> void:
	reset()
	worn.brenner.weapon = ItemData.gear(&"sword", clampi(tier, 0, 3))
	changed.emit()


static func _entry(value) -> Dictionary:
	if not (value is Dictionary) or value.is_empty():
		return {}
	var entry := {"id": StringName(value.id), "tier": int(value.get("tier", 0))}
	if value.has("temper"):
		entry.temper = StringName(value.temper)
	return entry


static func _counts(value) -> Dictionary:
	var out := {}
	for id in value:
		out[StringName(id)] = int(value[id])
	return out
