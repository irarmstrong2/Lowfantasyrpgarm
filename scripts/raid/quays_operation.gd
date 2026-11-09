class_name QuaysOperation
extends RefCounted
## Hold is the operation's progress. Only an extracted victory advances it.

const STAGES := [
	{"title": "1 / 3 · Empty the larders", "objective": &"depot", "encounter": "rearguard",
		"order": "Burn the three supply stacks",
		"brief": "Burn three stacks in the warehouse, then clear the rearguard at the cellar exit. Strand stays behind his customs-house walls.",
		"officer": "The warehouse rearguard", "officer_line": "Strand has left his stores to a handful of men.",
		"rumour": "Burn the flour and Strand will have to move his accounts out into the open.",
		"tip": "Fire all three stacks, then clear the rearguard to open the cellar exit."},
	{"title": "2 / 3 · Take his measure", "objective": &"dispatches", "encounter": "rearguard",
		"sections": [&"harbour_street", &"harbour_quay", &"quays_burned_store"],
		"order": "Seize the dispatch chest and defeat the counterattack",
		"brief": "Take the dispatch chest in the counting house. Hold for fifteen seconds AND defeat the counterattack, then clear the cellar rearguard. The papers reveal Strand's last checkpoint.",
		"officer": "The counting-house rearguard", "officer_line": "Hungry guards protecting the captain's accounts.",
		"rumour": "His flour is ash. Now his clerks carry the patrol orders from warehouse to warehouse.",
		"tip": "Taking the dispatches brings a counterattack. Kill its soldiers as well as waiting out the hold."},
	{"title": "3 / 3 · Break the count", "objective": &"checkpoint", "encounter": "strand",
		"sections": [&"checkpoint", &"harbour_quay", &"quays_burned_store"],
		"order": "Break the checkpoint, then defeat Captain Strand",
		"brief": "Clear the customs checkpoint to reach Strand's yard. He orders his surviving guards to strike together. Shove him while he calls an order to break it. Defeat the whole squad, then escape to free the Quays.",
		"officer": "Captain Ebbe Strand", "officer_line": "Counts the beat, calls the thrust. Break his command.",
		"rumour": "You have his patrol orders. There is one checkpoint left between the harbour and Strand.",
		"tip": "Strand's orders can be interrupted with a shield shove. Kill his guards to silence his command for good."},
]

static func at_hold(hold: int, liberated := false) -> Dictionary:
	if liberated:
		return {"title": "Hold the harbour", "objective": &"checkpoint", "encounter": "rearguard",
			"order": "Clear the checkpoint and the occupation rearguard",
			"brief": "Strand is dead. Clear the new occupation checkpoint, then the rearguard at the cellar exit. Escape to restore the Quays if they are contested.",
			"officer": "The occupation rearguard", "officer_line": "Replacement troops. Strand will not return.",
			"rumour": "New boots on the quay. None of them are Strand's.",
			"tip": "Clear the checkpoint, then the cellar rearguard. The captain is already dead."}
	return STAGES[clampi(3 - hold, 0, 2)].duplicate(true)
