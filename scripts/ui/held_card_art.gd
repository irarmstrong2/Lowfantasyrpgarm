extends RefCounted
## Loading-card artwork only; the campaign remains the source of raid state.

static func image_path(district: StringName, fallback: String, campaign: Node, story: Node) -> String:
	# A quest replaces the operation even when its district was freed earlier.
	if not story.job_in(district).is_empty():
		return fallback
	# Match Campaign.operation: contested districts retain freed_week, and Quays
	# also counts Strand's defeat. Hold alone does not imply liberation.
	var liberated: bool = campaign.freed_week.has(district) or (district == &"quays" and bool(campaign.flags.get("strand_defeated", false)))
	if not liberated:
		return fallback
	# Explicit authored held art takes precedence over the conventional filename.
	if campaign.operation(district).has("card"):
		return fallback
	var filename := "lindenhall" if district == &"lindenhall" else String(district)
	var path := "res://assets/ui/districts/%s_held_checkpoint.png" % filename
	return path if ResourceLoader.exists(path, "Texture2D") else fallback
