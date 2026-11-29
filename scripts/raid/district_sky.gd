extends RefCounted
## A district's own sky on the raid's NightEnvironment (DistrictData.SKIES; Codex sets the values).
## The environment is copied first, so the shared night in other scenes is untouched.

static func apply(night: Node, district: StringName) -> void:
	var sky: Dictionary = DistrictData.SKIES.get(district, {})
	if sky.is_empty() or night == null:
		return
	# The visual-only pass waits for the existing navigation bake before adding meshes.
	if district in [&"goldsmiths_walk", &"bourse", &"lindenhall", &"outer_ward", &"treasury", &"keep"] and night.get_node_or_null("DistrictAtmosphere") == null:
		var atmosphere := preload("res://scripts/fx/district_atmosphere.gd").new()
		atmosphere.name = "DistrictAtmosphere"
		atmosphere.district = district
		night.add_child(atmosphere)
	var world := night.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world and world.environment:
		var env: Environment = world.environment.duplicate()
		if sky.has("fog_color"):
			env.fog_light_color = sky.fog_color
		if sky.has("fog_density"):
			env.fog_density = sky.fog_density
		if sky.has("ambient_color"):
			env.ambient_light_color = sky.ambient_color
		if sky.has("ambient_energy"):
			env.ambient_light_energy = sky.ambient_energy
		world.environment = env
	var moon := night.get_node_or_null("Moon") as DirectionalLight3D
	if moon:
		if sky.has("moon_color"):
			moon.light_color = sky.moon_color
		if sky.has("moon_energy"):
			moon.light_energy = sky.moon_energy
		if sky.has("moon_pitch") or sky.has("moon_yaw"):
			moon.rotation_degrees = Vector3(-float(sky.get("moon_pitch", -moon.rotation_degrees.x)), float(sky.get("moon_yaw", moon.rotation_degrees.y)), 0.0)
