extends RefCounted
## What the city says about the raid's other deeds in the next Gazette (Campaign._end_week): a
## prisoner cut loose, a district freed and its officer dead, a contested district won back, and
## Inquirer Morrow killed. Each has the Commission's notice of it ("briefs", the Gazette's
## Notices column) and, where the bread line doesn't already have it, the street's version.
## The rebellion jobs' own lines are in scripts/raid/rebellion.gd; Morrow's rumour is
## Campaign.HUNTER.dead_rumour.

const PRISONER_BRIEF := "A prisoner held for questioning in %s was taken from his chains by force. Whoever shelters him shares his sentence."
const PRISONER_RUMOUR := "The man they had chained up in %s walked in his own door last night. His wife screamed. She thought he was dead."
const FREED_BRIEF := "%s has been recalled with honours. Order in %s is not in question."
const FREED_RUMOUR := "They say %s's last words were \"%s\" The children in %s are saying it in the street, and laughing."
const FREED_RUMOUR_PLAIN := "%s is dead in the gutter in %s, and nobody has troubled to close the eyes."
const DRIVEN_OUT_BRIEF := "The company in %s has been withdrawn to winter quarters, as planned."
const DRIVEN_OUT_RUMOUR := "The Varn company in %s went out the back gate at a run. Somebody's been ringing a bell there every hour since, just because they can."
const HUNTER_BRIEF := "Inquirer Morrow has died in the Commission's service. His warrants are not cancelled."


## {"briefs": [the Commission's lines], "rumours": [the bread line's]} for a raid's report (from
## Campaign.finish_raid); nothing for a quiet week.
static func lines(report: Dictionary) -> Dictionary:
	var out := {"briefs": [], "rumours": []}
	if not report.has("district"):
		return out
	var data: Dictionary = DistrictData.DISTRICTS.get(report.district, {})
	var place := FactionData.mid_sentence(String(data.get("name", "the city")))
	# Most notable first: the Gazette prints the first notice.
	if report.get("hunter_killed", false):
		out.briefs.append(HUNTER_BRIEF)
	if report.get("driven_out", false):
		out.briefs.append(DRIVEN_OUT_BRIEF % place)
		out.rumours.append(DRIVEN_OUT_RUMOUR % place)
	elif report.get("won", false) and int(report.get("hold_before", 0)) > 0 and int(report.get("hold_after", 1)) == 0:
		var officer: String = data.get("officer", "The garrison's officer")
		var last: String = data.get("officer_signature", {}).get("death", "")
		out.briefs.append(FREED_BRIEF % [officer, place])
		out.rumours.append(FREED_RUMOUR % [officer, last, place] if last != "" else FREED_RUMOUR_PLAIN % [officer, place])
	if report.has("prisoner"):
		out.briefs.append(PRISONER_BRIEF % place)
		out.rumours.append(PRISONER_RUMOUR % place)
	return out
