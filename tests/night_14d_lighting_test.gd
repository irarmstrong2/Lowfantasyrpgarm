extends SceneTree
## Real raid startup, not a direct call to the sky helper.
var failures: Array[String] = []
var source: Environment
var source_values: Array
var previous: Environment
var previous_values: Array
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
 var campaign: Node = root.get_node("Campaign")
 campaign.save_path = "user://night_14d_check_%d.json" % Time.get_ticks_usec()
 campaign.new_campaign()
 var shared: Node = load("res://scenes/night_environment.tscn").instantiate()
 source = shared.get_node("WorldEnvironment").environment
 source_values = _values(source)
 for district in [&"keep", &"tanners_row", &"shambles"]:
  for number in [4243,4242]: await _case(district,number)
 _expect(_values(source) == source_values,"shared source environment changed")
 var fresh: Node = load("res://scenes/night_environment.tscn").instantiate()
 _expect(_values(fresh.get_node("WorldEnvironment").environment) == source_values,"fresh shared environment changed")
 fresh.free()
 shared.free()
 if FileAccess.file_exists(campaign.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.save_path))
 for failure in failures: printerr("FAIL: ",failure)
 if failures.is_empty(): print("NIGHT LIGHTING TEST PASSED: six dry/rain raids, profile, weather multipliers, environment isolation")
 quit(0 if failures.is_empty() else 1)
func _case(district: StringName, number: int) -> void:
 root.get_node("Raid").end()
 seed(number)
 var raid: Node3D = load("res://scenes/raid/raid.tscn").instantiate()
 raid.district = district
 raid.raid_seed = number
 raid.stage = 3
 raid.event = ""
 raid.show_card = false
 root.add_child(raid)
 current_scene = raid
 for frame in 1200:
  if raid.player: raid.player.set_physics_process(false)
  for enemy in raid.get_node("Enemies").get_children():
   enemy.set_physics_process(false)
   if enemy.get("bt_player") != null: enemy.bt_player.active = false
  await process_frame
  if raid.nav_ready and raid.get_node("DistrictLandmarkArt").finished and frame > 12: break
 for i in 8: await process_frame
 var world: WorldEnvironment = raid.get_node("NightEnvironment/WorldEnvironment")
 var moon: DirectionalLight3D = raid.get_node("NightEnvironment/Moon")
 var weather: Node = raid.get_node("NightEnvironment/Weather")
 var env := world.environment
 var sky: Dictionary = DistrictData.SKIES[district]
 var wet: bool = number % 3 == 0
 var label := "%s %d" % [district,number]
 _expect(raid.nav_ready and raid.region.navigation_mesh.get_polygon_count() > 0,label + " navigation not ready")
 _expect(weather.raining == wet,label + " weather mismatch")
 _expect(env != source and (previous == null or env != previous),label + " environment is shared")
 _expect(previous == null or _values(previous) == previous_values,label + " previous raid environment changed")
 _expect(_values(source) == source_values,label + " source changed")
 _expect(env.fog_light_color.is_equal_approx(sky.fog_color) and is_equal_approx(env.fog_density,sky.fog_density * (1.4 if wet else 1.0)),label + " fog mismatch")
 _expect(is_equal_approx(env.volumetric_fog_density, source.volumetric_fog_density * (1.5 if wet else 1.0)),label + " volumetric weather mismatch")
 _expect(env.ambient_light_color.is_equal_approx(sky.ambient_color) and is_equal_approx(env.ambient_light_energy,sky.ambient_energy),label + " ambient mismatch")
 _expect(moon.light_color.is_equal_approx(sky.moon_color) and is_equal_approx(moon.light_energy,sky.moon_energy * (0.8 if wet else 1.0)),label + " moon/weather mismatch")
 _expect(moon.shadow_enabled and moon.rotation_degrees.is_equal_approx(Vector3(-sky.moon_pitch,sky.moon_yaw,0)),label + " moon shadow or direction mismatch")
 _expect(env.fog_enabled and env.volumetric_fog_enabled,label + " fog disabled")
 if district == &"keep": _expect(env.ambient_light_energy < .5 and sky.moon_color.b > sky.moon_color.r and sky.moon_color.g > sky.moon_color.r,label + " cold hard contrast not configured")
 if district == &"tanners_row": _expect(env.ambient_light_energy < .53 and sky.fog_color.g > sky.fog_color.b,label + " yellow murk/darker shadows not configured")
 if not wet:
  weather.start()
  _expect(weather.raining and is_equal_approx(world.environment.fog_density,sky.fog_density*1.4) and is_equal_approx(moon.light_energy,sky.moon_energy*.8),label + " rain transition failed")
  _expect(_values(source) == source_values,label + " rain altered source")
 previous = world.environment
 previous_values = _values(previous)
 print("NIGHT CHECK ",label," wet=",wet," nav=",raid.region.navigation_mesh.get_polygon_count())
 raid.queue_free()
 await process_frame
 await process_frame
func _values(env: Environment) -> Array:
 return [env.fog_light_color,env.fog_density,env.volumetric_fog_density,env.ambient_light_color,env.ambient_light_energy,env.tonemap_exposure,env.adjustment_contrast,env.ssao_intensity]
func _expect(ok: bool, message: String) -> void:
 if not ok: failures.append(message)

