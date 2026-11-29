class_name CrewData
extends RefCounted
## The crew: who can be sent on a raid, and how each of them fights. Player.set_crew() puts an
## entry on the player (model, stats, moves); Campaign keeps who has joined, with their levels and
## skills, and folds these base numbers into Campaign.crew_bonus().
##
## Moves have the shape of Player.COMBO (windup, active, recovery, damage, lunge, animation and the
## optional keys described there), plus two of their own: "finisher" marks the last cut of a chain
## (Nell's Flurry doubles it) and "blunt" a move that isn't a cut (no bleeding, no Quick hands).
## "f_move" is what F does: Brenner's shield shove, Nell's kick.
## "moves" are the moves skills unlock (SkillData "kind": "move"), each COMBO-shaped plus a
## "trigger", the gesture that fires it once learned (Player._pick_attack):
##   "hold_attack"  attack held (Player.HOLD_TIME into the first cut, which waits for it)
##   "after_parry"  F inside the riposte window after a parry or a catch
##   "roll_attack"  attack in the last 40% of a roll ("backward": only out of a roll away)
##   "locked_f"     F while locked on, with optional "min_range"/"max_range" (m) and "needs" (a
##                  method the target must have, as "open_guard")
##   "hold_block"   right mouse held past the catch (no shield): a stance, not a swing
##   "block_attack" attack while the shield is up
##   "recovery_f"   F in a cut's recovery
##   "after_powder" attack within Player.POWDER_TIME of Ravel's powder
## Their own keys: "sweep" (radius, m: hits everyone that close in front; "arc" the least dot with
## the facing, 0 a half-circle), "staggers" (seconds he reels, whatever his poise), "guarded"
## (the guard stays up through the wind-up), "from_behind" (counts as a blow from behind),
## "keep_chain" (the next cut follows on as if it never stopped), "cooldown" (s), "throw" (a
## knife flies at the lock target instead of a cut), "cone" (range, m: a short spray instead),
## "guard_wear" (times a guard is worn), "opens_guard" (s), "pull" (m toward you), "bleed"/
## "bleed_ticks" (its own bleeding), "damage" for "hold_block" (what a charge onto it takes).
## A weapon line may override any of them in lines.<line>.moves.
## Brenner's entry repeats the numbers in scripts/player.gd exactly; the smoke test holds them equal.

const CREW := {
	"brenner": {
		"name": "Hask Brenner", "short": "Brenner", "portrait": "brenner",
		"model": "res://assets/characters/Knight.glb", "gear": ["1H_Sword", "Round_Shield"],
		"hidden": ["Knight_Helmet"], "tint": Color(0.82, 0.95, 0.95, 1),
		"max_health": 100.0, "max_stamina": 100.0, "speed_mult": 1.0,
		"has_shield": true, "attack_cost": 14.0, "dodge_cost": 25.0,
		# Rolls in a row before landing, and how long after the last roll they all come back.
		"dodge_charges": 1, "dodge_refill": 0.0,
		# Damage for a blow from behind (within Player.behind_arc_degrees of the enemy's back).
		"behind_mult": 1.0,
		# No shield: the catch's window and the recovery after it (seconds). Brenner has a shield.
		"catch_window": 0.0, "catch_recovery": 0.0,
		"combo": [
			{"windup": 0.10, "active": 0.10, "recovery": 0.28, "damage": 15.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Slice_Diagonal", "next": 1},
			{"windup": 0.08, "active": 0.10, "recovery": 0.30, "damage": 18.0, "lunge": 3.5, "animation": "1H_Melee_Attack_Slice_Horizontal", "next": 2},
			{"windup": 0.22, "active": 0.14, "recovery": 0.55, "damage": 34.0, "lunge": 6.0, "animation": "1H_Melee_Attack_Chop", "heavy": true, "poise": 45.0, "push": 4.0},
		],
		"thrust": {"windup": 0.08, "active": 0.14, "recovery": 0.42, "damage": 22.0, "lunge": 9.0, "cost": 18.0,
			"animation": "1H_Melee_Attack_Stab", "carry": true, "brake": 40.0, "next": 1},
		"f_move": {"windup": 0.12, "active": 0.12, "recovery": 0.36, "damage": 5.0, "poise": 25.0, "push": 10.0,
			"lunge": 2.0, "cost": 20.0, "animation": "Block_Attack"},
		"moves": {
			&"shield_bash": {"trigger": "after_parry", "windup": 0.1, "active": 0.12, "recovery": 0.36, "damage": 12.0,
				"poise": 60.0, "staggers": 1.1, "push": 6.0, "lunge": 2.0, "cost": 15.0, "animation": "Block_Attack", "blunt": true},
			&"overhand_chop": {"trigger": "hold_attack", "windup": 0.3, "active": 0.16, "recovery": 0.6, "damage": 45.0,
				"poise": 70.0, "push": 5.0, "lunge": 3.0, "cost": 28.0, "animation": "1H_Melee_Attack_Chop", "heavy": true, "sweep": 2.2},
			&"roll_cut": {"trigger": "roll_attack", "windup": 0.06, "active": 0.12, "recovery": 0.4, "damage": 18.0,
				"lunge": 4.0, "cost": 16.0, "animation": "1H_Melee_Attack_Slice_Horizontal", "sweep": 2.2, "arc": -0.4},
			&"guarded_thrust": {"trigger": "block_attack", "windup": 0.22, "active": 0.12, "recovery": 0.4, "damage": 20.0,
				"lunge": 4.0, "cost": 18.0, "animation": "1H_Melee_Attack_Stab", "guarded": true},
		},
		"tree": "brenner",
		"start_gear": {"weapon": &"sword", "armour": &"jack"},
		# Other weapon lines he can fight with, and their moves (Player.apply_loadout swaps them in).
		# The axe: slower blows that break a guard, about the sword's damage over a chain.
		"lines": {&"axe": {"attack_cost": 18.0, "combo": [
			{"windup": 0.16, "active": 0.12, "recovery": 0.4, "damage": 21.0, "poise": 30.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Chop", "next": 1},
			{"windup": 0.14, "active": 0.12, "recovery": 0.42, "damage": 24.0, "poise": 32.0, "lunge": 3.5, "animation": "1H_Melee_Attack_Slice_Horizontal", "next": 2},
			{"windup": 0.3, "active": 0.16, "recovery": 0.7, "damage": 44.0, "poise": 60.0, "push": 5.0, "lunge": 6.0, "animation": "1H_Melee_Attack_Chop", "heavy": true},
		]}},
		# The crew screens (cycle 4 frames 1-2): the dossier's line and chips, the briefing's note
		# on how they fight, and skill points they join with.
		"role": "Sergeant of the palace guard, disgraced",
		"chips": ["Sword and shield"],
		"fights": "Sword and shield. Blows land on the shield; raised just as one lands, it turns it aside.",
		"start_points": 0, "pronoun": "he",
	},
	"nell": {
		"name": "Nell Quarry", "short": "Nell", "portrait": "nell",
		"model": "res://assets/characters/Rogue.glb", "gear": ["Knife", "Knife_Offhand"],
		"hidden": ["Rogue_Cape"], "tint": Color(0.74, 0.66, 0.58, 1),
		"max_health": 90.0, "max_stamina": 100.0, "speed_mult": 1.08,
		"has_shield": false, "attack_cost": 9.0, "dodge_cost": 18.0,
		"dodge_charges": 2, "dodge_refill": 0.8,
		"behind_mult": 1.5,
		"catch_window": 0.2, "catch_recovery": 0.45,
		# Four quick cuts with both knives; the fourth is the heavy one.
		"combo": [
			{"windup": 0.07, "active": 0.08, "recovery": 0.22, "damage": 10.0, "lunge": 3.0, "animation": "Dualwield_Melee_Attack_Slice", "next": 1},
			{"windup": 0.06, "active": 0.08, "recovery": 0.22, "damage": 10.0, "lunge": 3.0, "animation": "Dualwield_Melee_Attack_Stab", "next": 2},
			{"windup": 0.06, "active": 0.08, "recovery": 0.24, "damage": 11.0, "lunge": 3.5, "animation": "Dualwield_Melee_Attack_Slice", "next": 3},
			{"windup": 0.16, "active": 0.12, "recovery": 0.45, "damage": 20.0, "lunge": 5.0, "animation": "Dualwield_Melee_Attack_Chop", "heavy": true, "finisher": true},
		],
		"thrust": {"windup": 0.07, "active": 0.12, "recovery": 0.36, "damage": 16.0, "lunge": 9.5, "cost": 12.0,
			"animation": "Dualwield_Melee_Attack_Stab", "carry": true, "brake": 40.0, "next": 2},
		# The kick: hardly a wound, but it knocks the wind out of them and puts a metre between you.
		"f_move": {"windup": 0.10, "active": 0.10, "recovery": 0.30, "damage": 3.0, "poise": 30.0, "push": 7.0,
			"lunge": 1.5, "cost": 15.0, "animation": "Unarmed_Melee_Attack_Kick", "blunt": true},
		"moves": {
			&"nell_slip": {"trigger": "roll_attack", "windup": 0.06, "active": 0.1, "recovery": 0.3, "damage": 14.0,
				"lunge": 4.0, "cost": 10.0, "animation": "Dualwield_Melee_Attack_Stab", "from_behind": true, "next": 1},
			&"nell_thrown_knife": {"trigger": "locked_f", "min_range": 4.0, "windup": 0.1, "active": 0.06, "recovery": 0.3,
				"damage": 12.0, "lunge": 0.0, "cost": 10.0, "animation": "Throw", "throw": true, "cooldown": 3.0},
			&"nell_turn_the_blade": {"trigger": "after_parry", "windup": 0.06, "active": 0.1, "recovery": 0.3, "damage": 4.0,
				"poise": 20.0, "staggers": 1.5, "lunge": 1.5, "cost": 10.0, "animation": "Unarmed_Melee_Attack_Punch_B", "blunt": true},
			&"nell_kick_in": {"trigger": "recovery_f", "windup": 0.06, "active": 0.1, "recovery": 0.22, "damage": 3.0,
				"poise": 20.0, "push": 2.0, "lunge": 1.0, "cost": 8.0, "animation": "Unarmed_Melee_Attack_Kick", "blunt": true, "keep_chain": true},
		},
		"tree": "nell",
		"start_gear": {"weapon": &"knives", "armour": &"jack", "trinket": &"charm"},
		# The hooks: three slower cuts that break a guard (an opening for her blows from behind).
		"lines": {&"hooks": {"attack_cost": 11.0, "combo": [
			{"windup": 0.09, "active": 0.1, "recovery": 0.28, "damage": 12.0, "poise": 20.0, "lunge": 3.0, "animation": "Dualwield_Melee_Attack_Slice", "next": 1},
			{"windup": 0.08, "active": 0.1, "recovery": 0.28, "damage": 12.0, "poise": 20.0, "lunge": 3.0, "animation": "Dualwield_Melee_Attack_Stab", "next": 2},
			{"windup": 0.2, "active": 0.12, "recovery": 0.5, "damage": 24.0, "poise": 55.0, "push": 3.0, "lunge": 4.0, "animation": "Dualwield_Melee_Attack_Chop", "heavy": true, "finisher": true},
		]}},
		"role": "Dock thief, out of the pens",
		"chips": ["Paired knives", "Double roll", "No shield"],
		"fights": "Paired knives. Rolls twice. No shield: right mouse catches a blade instead.",
		"start_points": 3, "pronoun": "she",
	},
	# Oddo Lenk, a conscript of the wall: a bill polearm. Long reach, slow to recover, sweeps.
	"oddo": {
		"name": "Oddo Lenk", "short": "Oddo", "portrait": "oddo",
		"model": "res://assets/costumes/oddo/Barbarian.tscn", "gear": ["2H_Axe"],
		"hidden": ["Barbarian_Hat"], "tint": Color(0.7, 0.68, 0.62, 1),
		"max_health": 115.0, "max_stamina": 100.0, "speed_mult": 0.94,
		"has_shield": false, "attack_cost": 16.0, "dodge_cost": 24.0,
		"dodge_charges": 1, "dodge_refill": 0.0,
		"behind_mult": 1.0,
		# He turns a blade aside with the haft: a short catch.
		"catch_window": 0.12, "catch_recovery": 0.55,
		# How far his strikes reach, against a sword's (the hitbox is stretched this much).
		"reach": 1.45,
		# A wide cut, a jab with the point, then the heavy spin.
		"combo": [
			{"windup": 0.16, "active": 0.12, "recovery": 0.4, "damage": 15.0, "lunge": 2.0, "animation": "2H_Melee_Attack_Slice", "next": 1},
			{"windup": 0.14, "active": 0.12, "recovery": 0.42, "damage": 15.0, "lunge": 3.0, "animation": "2H_Melee_Attack_Stab", "next": 2},
			{"windup": 0.26, "active": 0.16, "recovery": 0.7, "damage": 28.0, "lunge": 2.0, "animation": "2H_Melee_Attack_Spin", "heavy": true, "finisher": true},
		],
		"thrust": {"windup": 0.12, "active": 0.14, "recovery": 0.5, "damage": 20.0, "lunge": 7.0, "cost": 16.0,
			"animation": "2H_Melee_Attack_Stab", "carry": true, "brake": 30.0, "next": 1},
		# The haft sweep: low and wide, it takes their feet and their guard.
		"f_move": {"windup": 0.14, "active": 0.14, "recovery": 0.4, "damage": 6.0, "poise": 25.0, "push": 5.0,
			"lunge": 1.0, "cost": 16.0, "animation": "2H_Melee_Attack_Spinning", "blunt": true},
		"moves": {
			&"oddo_overhead": {"trigger": "hold_attack", "windup": 0.32, "active": 0.16, "recovery": 0.7, "damage": 40.0,
				"poise": 80.0, "push": 4.0, "lunge": 2.0, "cost": 26.0, "animation": "2H_Melee_Attack_Chop", "heavy": true},
			# The hook needs a guard to open, in the haft's reach.
			&"oddo_hook_the_shield": {"trigger": "locked_f", "needs": "open_guard", "max_range": 2.6, "windup": 0.14, "active": 0.14,
				"recovery": 0.4, "damage": 6.0, "opens_guard": 1.5, "pull": 1.5, "lunge": 0.5, "cost": 16.0,
				"animation": "2H_Melee_Attack_Slice", "blunt": true},
			# A stance: what a charge onto the point takes.
			&"oddo_set_the_haft": {"trigger": "hold_block", "damage": 30.0, "animation": "Block"},
			&"oddo_backstep_jab": {"trigger": "roll_attack", "backward": true, "windup": 0.08, "active": 0.14, "recovery": 0.45,
				"damage": 16.0, "lunge": 6.0, "cost": 14.0, "animation": "2H_Melee_Attack_Stab", "carry": true, "brake": 30.0},
		},
		"tree": "oddo",
		"start_gear": {"weapon": &"polearm", "armour": &"jack"},
		# The maul: slow, heavy blows that break a guard and throw men back.
		"lines": {&"maul": {"attack_cost": 20.0, "combo": [
			{"windup": 0.22, "active": 0.14, "recovery": 0.5, "damage": 20.0, "poise": 35.0, "push": 3.0, "lunge": 2.0, "animation": "2H_Melee_Attack_Chop", "next": 1},
			{"windup": 0.24, "active": 0.14, "recovery": 0.55, "damage": 22.0, "poise": 38.0, "push": 4.0, "lunge": 2.0, "animation": "2H_Melee_Attack_Slice", "next": 2},
			{"windup": 0.36, "active": 0.18, "recovery": 0.8, "damage": 40.0, "poise": 80.0, "push": 7.0, "lunge": 2.0, "animation": "2H_Melee_Attack_Spin", "heavy": true, "finisher": true},
		]}},
		"role": "Conscript of the wall, out of Tanners' Row",
		"chips": ["Polearm", "Long reach", "No shield"],
		"fights": "A polearm. Long reach and wide sweeps, slow to recover. No shield: right mouse turns a blade with the haft.",
		"start_points": 2, "pronoun": "he",
	},
	# Master Ravel, the palace physician: a bone saw up close, and his own fire pots and flasks.
	"ravel": {
		"name": "Master Ravel", "short": "Ravel", "portrait": "ravel",
		"model": "res://assets/costumes/ravel/Mage.tscn", "gear": ["1H_Wand"],
		"hidden": ["Mage_Hat"], "tint": Color(0.68, 0.66, 0.6, 1),
		"max_health": 85.0, "max_stamina": 100.0, "speed_mult": 1.0,
		"has_shield": false, "attack_cost": 11.0, "dodge_cost": 20.0,
		"dodge_charges": 1, "dodge_refill": 0.0,
		"behind_mult": 1.25,
		"catch_window": 0.14, "catch_recovery": 0.5,
		# Two more belt slots, and what he brews before every raid (ItemData.KIT ids).
		"belt_slots": 2,
		"brews": {&"fire_pot": 1, &"flask": 1},
		# Saw cuts: quick, shallow, then a heavy chop.
		"combo": [
			{"windup": 0.09, "active": 0.1, "recovery": 0.26, "damage": 11.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Slice_Diagonal", "next": 1},
			{"windup": 0.08, "active": 0.1, "recovery": 0.28, "damage": 11.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Slice_Horizontal", "next": 2},
			{"windup": 0.2, "active": 0.12, "recovery": 0.5, "damage": 22.0, "lunge": 4.0, "animation": "1H_Melee_Attack_Chop", "heavy": true, "finisher": true},
		],
		"thrust": {"windup": 0.08, "active": 0.12, "recovery": 0.38, "damage": 15.0, "lunge": 8.0, "cost": 12.0,
			"animation": "1H_Melee_Attack_Stab", "carry": true, "brake": 36.0, "next": 1},
		# A handful of caustic powder in the face: no wound, but it takes the fight out of them.
		"f_move": {"windup": 0.12, "active": 0.12, "recovery": 0.35, "damage": 2.0, "poise": 28.0, "push": 3.0,
			"lunge": 0.5, "cost": 15.0, "animation": "Throw", "blunt": true},
		"moves": {
			&"ravel_powder_then_cut": {"trigger": "after_powder", "windup": 0.08, "active": 0.1, "recovery": 0.28, "damage": 11.0,
				"lunge": 3.0, "animation": "1H_Melee_Attack_Slice_Horizontal", "from_behind": true, "next": 2},
			&"ravel_bleeder": {"trigger": "hold_attack", "windup": 0.26, "active": 0.14, "recovery": 0.5, "damage": 14.0,
				"lunge": 2.0, "cost": 22.0, "animation": "1H_Melee_Attack_Slice_Diagonal", "bleed": 4.0, "bleed_ticks": 4},
			&"ravel_vitriol": {"trigger": "locked_f", "min_range": 3.0, "max_range": 6.0, "windup": 0.16, "active": 0.1,
				"recovery": 0.4, "damage": 6.0, "poise": 12.0, "lunge": 0.0, "cost": 16.0, "animation": "Spellcast_Shoot",
				"cone": 6.5, "cone_degrees": 30.0, "guard_wear": 3.0, "blunt": true},
			&"ravel_lunge": {"trigger": "roll_attack", "windup": 0.06, "active": 0.12, "recovery": 0.38, "damage": 15.0,
				"lunge": 9.0, "cost": 14.0, "animation": "1H_Melee_Attack_Stab", "carry": true, "brake": 36.0},
		},
		"tree": "ravel",
		"start_gear": {"weapon": &"sword", "armour": &"jack"},
		# How his gear looks in the stores when he wears it: the sword line is his bone saw.
		"item_looks": {&"sword": {"model": "res://assets/items/crew_weapons/saw_0.scn", "words": "his saw"}},
		# The sword-cane: four quick, cheap thrusts, the last a long lunge.
		"lines": {&"cane": {"attack_cost": 7.0, "combo": [
			{"windup": 0.06, "active": 0.08, "recovery": 0.2, "damage": 8.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Stab", "next": 1},
			{"windup": 0.06, "active": 0.08, "recovery": 0.2, "damage": 8.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Stab", "next": 2},
			{"windup": 0.06, "active": 0.08, "recovery": 0.22, "damage": 8.0, "lunge": 3.0, "animation": "1H_Melee_Attack_Stab", "next": 3},
			{"windup": 0.14, "active": 0.12, "recovery": 0.4, "damage": 18.0, "lunge": 7.0, "animation": "1H_Melee_Attack_Stab", "heavy": true, "finisher": true},
		]}},
		"role": "Palace physician, in hiding",
		"chips": ["Bone saw", "Two more belt slots", "Brews a pot and a flask"],
		"fights": "A bone saw and a belt full of bottles. He brews a fire pot and a flask before every raid. No shield: right mouse catches a blade.",
		"start_points": 2, "pronoun": "he",
	},
}


static func get_crew(id) -> Dictionary:
	return CREW.get(String(id), {})


static func display_name(id) -> String:
	return get_crew(id).get("name", String(id))


## "Brenner", "Nell": for buttons ("Send Nell").
static func short_name(id) -> String:
	return get_crew(id).get("short", display_name(id))


## Which tree in SkillData their skills come from.
static func tree_of(id) -> String:
	return get_crew(id).get("tree", String(id))


## The gear line their weapon belongs to (&"sword", &"knives"); &"" when unknown.
static func weapon_line(id) -> StringName:
	return get_crew(id).get("start_gear", {}).get("weapon", &"")


## How they fight, for the stores: their first chip, lowercased, and "no shield" when they
## carry none ("sword and shield", "bone saw, no shield").
static func fighting_words(id) -> String:
	var data := get_crew(id)
	var chips: Array = data.get("chips", [])
	var words: String = (chips[0] as String).to_lower() if not chips.is_empty() else ""
	if not data.get("has_shield", true):
		words += (", " if words != "" else "") + "no shield"
	return words


## Who fights with this weapon line, out of `among` (crew ids, first match) or else the whole
## roster; "" when nobody does.
static func line_owner(line: StringName, among: Array = []) -> String:
	for id in among + CREW.keys():
		if line in weapon_lines(id):
			return String(id)
	return ""


## Every weapon line they fight with: their own, then any others ("lines": Brenner's axe).
static func weapon_lines(id) -> Array[StringName]:
	var out: Array[StringName] = []
	if weapon_line(id) != &"":
		out.append(weapon_line(id))
	for line: StringName in get_crew(id).get("lines", {}):
		out.append(line)
	return out
