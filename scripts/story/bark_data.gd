class_name BarkData
extends RefCounted
## What the Varn and their hirelings shout in a fight, and the words the raids leave behind:
## lines per enemy type for "spot" (an ambush springs), "hurt" (wounded), "ally_down" (a comrade
## falls), a line for each officer as you walk into the yard, and letters found on the dead.
## EnemyBase.bark() picks from these; a short shared cooldown keeps it from becoming a chorus.

const ENEMY := {
	&"footman": {
		"spot": ["There! The rebel!", "Form up!", "Rebels! On me!", "Don't let him reach the yard!"],
		"hurt": ["Gah!", "He's quick!", "Hold, damn you!"],
		"ally_down": ["Man down!", "They got Tamsk!", "Close the gap!"]},
	&"crossbowman": {
		"spot": ["Bolts ready!", "Clear shot!", "Keep your distance from him!"],
		"hurt": ["Get him off me!", "Ah! My arm!"],
		"ally_down": ["Reload, reload!", "We're thin here!"]},
	&"shock_trooper": {
		"spot": ["Mine.", "Stand aside. I'll break him.", "Rebel. Good."],
		"hurt": ["That all?", "Ha."],
		"ally_down": ["Weaklings.", "I'll do it myself."]},
	&"gang_tough": {
		"spot": ["Easy coin, lads!", "It's him! The one on the posters!", "Get him!"],
		"hurt": ["Ow! Ow!", "They didn't pay me for this!"],
		"ally_down": ["Run for it?", "Not worth the coin!"]},
	&"grenadier": {
		"spot": ["Fire pots! Spread out!", "Light him up!"],
		"hurt": ["Mind the pots, you fool!"],
		"ally_down": ["Burn the lot of them!"]},
	&"shieldman": {
		"spot": ["Shields up!", "Hold the line!"],
		"hurt": ["Through the shield? How?"],
		"ally_down": ["Close ranks!"]},
	&"butcher": {
		"spot": ["Fresh meat!", "Let's see what you're made of."],
		"hurt": ["You'll pay for that!"],
		"ally_down": ["More for me."]},
	&"tallow_lad": {
		"spot": ["Grist sends her love!", "Grease him up!"],
		"hurt": ["Ow! You'll pay for that."],
		"ally_down": ["Leg it!"]},
	&"warden": {
		"spot": ["Something's come up out of the water!", "Gaff him!"],
		"hurt": ["Bastard!"],
		"ally_down": ["Man in the water!"]},
	&"pavisier": {
		"spot": ["Wall up! Bows behind me!", "Pavise!"],
		"hurt": ["Hold, hold!"],
		"ally_down": ["Close the gap!"]},
	&"duellist": {
		"spot": ["A rebel with a blade? How quaint.", "The Commission sends its compliments."],
		"hurt": ["A touch. I'll allow it."],
		"ally_down": ["Sloppy. He was always sloppy."]},
	&"skirmisher": {
		"spot": ["Spread out, get behind him.", "Flank him!"],
		"hurt": ["Lucky."],
		"ally_down": ["Careful, he bites."]},
	&"clerk": {
		"spot": ["Guards! Guards!", "Your name, sir? For the record."],
		"hurt": ["This will be noted!"],
		"ally_down": ["Oh dear. Oh dear."]},
}

## Each officer, as you come into their yard (district -> line).
const OFFICERS := {
	&"quays": "Count them, then count yourselves. Strand, one.",
	&"saltmarket": "You're the one who cost me my salt. Ferren doesn't miss twice.",
	&"tanners_row": "S-stay back! Dorrow will hang me if you take Tanners' Row!",
	&"shambles": "Another side of beef walking in on its own. Sorn will weigh you.",
	&"weavers_steps": "One more thread loose. Vane will snip it.",
	&"candle_lane": "Dask doesn't waste tallow on rebels. Just steel.",
	&"goldsmiths_walk": "Halm weighs every man once. You'll come up light.",
	&"bourse": "You've cost the Commission a payday. Corbel collects.",
	&"lindenhall": "How very rude. Aster will teach you manners.",
	&"outer_ward": "Kask has been waiting a year for this. Come on.",
	&"treasury": "Another thief at the vaults. Vant hangs thieves.",
	&"keep": "Haldt. Marshal of the Confederacy. Kneel or die, rebel.",
}

## Brenner's own: lines only the man who was there that night would hear (officer_line).
const OFFICERS_BRENNER := {
	&"lindenhall": "How very rude, sergeant. Aster will teach you manners.",
	&"treasury": "You. I know you. You were here the night the gold went.",
	&"keep": "Haldt. Marshal of the Confederacy. Kneel or die, sergeant.",
}

## Letters found on a fallen officer, about half the time. %s is the officer's name.
const LETTERS := [
	"A letter in %s's coat: \"Mother, the city is quiet now. I think they will let me come home in the spring.\"",
	"A letter in %s's coat, never sent: \"I have done things here I will not write down.\"",
	"%s carried a child's drawing of a boat. On the back: \"for papa, come home.\"",
	"A letter in %s's coat from the Commission: \"Your request for transfer is denied.\"",
	"%s carried a list of names, most crossed through. Yours is at the bottom, not yet crossed.",
	"A letter in %s's coat: \"They say the rebels are only bakers and thieves. Then why are we losing?\"",
]

## What the crew says as a raid begins, per district.
## When Brenner comes in Defaced plate: the garrison knows who he is.
const DREAD := ["It's him. The one they hanged.", "That's the Thursday man!", "He came back for us...", "Hold! HOLD!"]

const ARRIVALS := {
	&"quays": ["Smells of fish and Varn boots.", "The customs boats are in. Quiet now."],
	&"saltmarket": ["Salt in the air. And something worse.", "The pens are up past the market."],
	&"tanners_row": ["Lye. My eyes are watering already.", "Varga's boys are jumpy. Good."],
	&"shambles": ["Blood in the gutters. Some of it animal.", "Mind the hooks."],
	&"weavers_steps": ["Four hundred steps. Every one watched.", "The looms have stopped. They know we're here."],
	&"candle_lane": ["Tallow smoke. Can't see ten paces.", "Mother Grist's street. Mind your manners."],
	&"goldsmiths_walk": ["Shutters down, prices up.", "Even the cobbles look expensive."],
	&"bourse": ["The Council used to trade here. Now the Varn do.", "Pay chests. Somewhere."],
	&"lindenhall": ["Gardens. Haven't seen grass in a year.", "The officers live well up here."],
	&"outer_ward": ["The first wall. Last time I was here, it fell.", "Kask is somewhere on the walls."],
	&"treasury": ["Gold behind every door, and a guard on each.", "The vaults are down there. So is Vant."],
	&"keep": ["The keep stair is up there.", "This is where it ends."],
}

## Brenner's own arrival lines: he was in these halls on the Night of the Gate (arrival_lines).
const ARRIVALS_BRENNER := {
	&"treasury": ["I know these halls.", "The vaults. I remember the vaults."],
}


## The officer's words as `crew_id` walks into `district`'s yard.
static func officer_line(district: StringName, crew_id: String) -> String:
	if crew_id == "brenner" and OFFICERS_BRENNER.has(district):
		return OFFICERS_BRENNER[district]
	return OFFICERS.get(district, "")


## What `crew_id` might say arriving in `district`.
static func arrival_lines(district: StringName, crew_id: String) -> Array:
	if crew_id == "brenner" and ARRIVALS_BRENNER.has(district):
		return ARRIVALS_BRENNER[district]
	return ARRIVALS.get(district, [])


static func line(enemy: StringName, kind: String) -> String:
	var lines: Array = ENEMY.get(enemy, {}).get(kind, [])
	return lines.pick_random() if not lines.is_empty() else ""
