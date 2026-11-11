extends Node
## A crew call-in: once a raid, someone who stayed at the Old Baths does one thing for whoever
## is raiding, on the call_in key (C). The raid adds this after the loadout (raid.gd).
##   Nell: a stone off the rooftops, and every man near you looks round (staggered: an opening).
##   Oddo: his bill out of the dark, a sweep round you that wounds and throws them back.
##   Ravel: a fire pot where you aim.
##   Brenner (when someone else raids): a rallying shout, health and wind back.
## Who answers: the highest-level crew member at home (ties go to whoever joined first).

const ORDER := ["brenner", "nell", "oddo", "ravel"]
const CALLS := {
	"nell": {"brief": "Nell turns every man near you round", "words": "Nell, from the rooftops: a stone, and they all look round."},
	"oddo": {"brief": "Oddo's bill sweeps round you", "words": "Oddo, out of the dark: \"Down!\" The bill goes round."},
	"ravel": {"brief": "Ravel lobs a fire pot where you aim", "words": "Ravel, from a window: \"Mind your feet.\""},
	"brenner": {"brief": "Brenner rallies you: health and wind back", "words": "Brenner, from the wall: \"On your feet! Again!\""},
}
const NELL_REACH := 9.0
const NELL_STAGGER := 2.5
const ODDO_REACH := 3.5
const ODDO_DAMAGE := 30.0
const ODDO_PUSH := 8.0
const BRENNER_HEAL := 35.0

var player: Node3D
var helper := ""
var used := false
## Calls left this raid (Vant's keyring makes it two).
var left := 1

signal called(who: String)


## Who answers a call while `raider` is out: the highest level at home, earliest joined on ties.
static func pick(raider: String, crew: Dictionary) -> String:
	var best := ""
	for id: String in ORDER:
		if id == raider or not crew.has(id) or not CALLS.has(id):
			continue
		if best == "" or int(crew[id].get("level", 1)) > int(crew[best].get("level", 1)):
			best = id
	return best


## The briefing's line for it ("" when nobody's home): the key it's on, and how many calls the
## raider has (Campaign.crew_bonus "call_ins": two with Vant's keyring).
static func brief(raider: String, crew: Dictionary, calls := 1, key := "C") -> String:
	var who := pick(raider, crew)
	var times: String = {1: "once", 2: "twice"}.get(calls, "%d times" % calls)
	return "" if who == "" else "Call-in (%s), %s: %s." % [key, times, CALLS[who].brief]


func _process(_delta: float) -> void:
	if not used and helper != "" and InputMap.has_action("call_in") and Input.is_action_just_pressed("call_in"):
		call_in()


func call_in() -> bool:
	if used or helper == "" or not is_instance_valid(player) or not player.is_alive():
		return false
	left -= 1
	used = left <= 0
	match helper:
		"nell":
			for enemy in _near(NELL_REACH):
				enemy.stagger(Vector3.ZERO, NELL_STAGGER)
		"oddo":
			for enemy in _near(ODDO_REACH):
				var away: Vector3 = enemy.global_position - player.global_position
				away.y = 0.0
				enemy.take_damage(ODDO_DAMAGE, player.global_position)
				if enemy.is_alive():
					enemy.knock_back(away.normalized() * ODDO_PUSH)
			Fx.shake(0.5)
		"ravel":
			player._throw(player._throw_target())
		"brenner":
			player.heal(BRENNER_HEAL)
			player.stamina = player.max_stamina
			player.stamina_changed.emit(player.stamina, player.max_stamina)
	Fx.bark(player.global_position + Vector3.UP * 2.6, CALLS[helper].words)
	called.emit(helper)
	return true


func _near(reach: float) -> Array:
	var found: Array = []
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_alive() and enemy.global_position.distance_to(player.global_position) <= reach:
			found.append(enemy)
	return found
