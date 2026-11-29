extends SceneTree
## Headless checks for the Music autoload: every mood and sting has a track, moods switch,
## an ambush crossfades to the drums and the raid track comes back after it, and ambience
## loops fade in and out. (The dummy audio driver mixes nothing, so this checks choices,
## not sound.)
## Run: godot --headless --path . -s res://tests/music_test.gd

var failures: Array[String] = []
var music: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	music = root.get_node("Music")
	for mood in music.MOODS:
		_expect(music._clips.has(mood), "the %s mood has a track" % mood)
	for id in music.TIER_MOODS:
		_expect(music._clips.has(id), "the %s tier track loads" % id)
	for id in [&"victory", &"defeat"]:
		_expect(music.load_loop(music.MUSIC_DIR, StringName("sting_" + id), false) != null, "the %s sting loads" % id)
	for id in music.AMBIENCE_DB:
		_expect(music.load_loop(music.AMBIENCE_DIR, id) != null, "the %s ambience loads" % id)
	for id in [&"gulls", &"flies", &"crowd", &"birds", &"bells", &"forge"]:
		var stream: AudioStream = music.load_loop(music.AMBIENCE_DIR, id)
		_expect(music.AMBIENCE_DB.has(id), "%s has its own level" % id)
		_expect(stream is AudioStreamWAV and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
			"%s loops forwards" % id)
		if stream:
			_expect(stream.get_length() >= 20.0 and stream.get_length() <= 60.0,
				"%s is 20–60 seconds" % id)
		if stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			_expect(wav.format == AudioStreamWAV.FORMAT_16_BITS and not wav.stereo,
				"%s keeps its mono PCM samples" % id)
			if wav.format == AudioStreamWAV.FORMAT_16_BITS and not wav.stereo and wav.data.size() >= 4:
				var samples := wav.data
				_expect(samples.decode_s16(0) == samples.decode_s16(samples.size() - 2),
					"%s has matched loop endpoints" % id)

	music.play(&"title")
	await _frames(2)
	_expect(music._player.playing and music.current_clip() == &"title", "the title music plays")
	music.play(&"raid")
	await _frames(2)
	_expect(music.current_clip() == &"raid", "a raid switches to the raid track")
	music.combat(true)
	_expect(music.current_clip() == &"combat", "an ambush brings in the drums")
	music.combat(false)
	_expect(music.current_clip() == &"combat", "the drums linger a moment after the ambush")
	await create_timer(music.COMBAT_LINGER + 0.3).timeout
	_expect(music.current_clip() == &"raid", "the raid track comes back after the ambush")
	# A tier with its own track plays it; one without falls back to the shared raid and drums.
	music.raid_tier = 2
	var had: bool = music._clips.has(&"raid_2")
	if not had:
		music._clips[&"raid_2"] = music._clips[&"raid"]
	_expect(music.current_clip() == &"raid_2", "a tier with its own raid track plays it")
	music.in_combat = true
	var drums := StringName("combat_2") if music._clips.has(&"combat_2") else &"combat"
	_expect(music.current_clip() == drums, "and its ambushes have drums (%s)" % music.current_clip())
	music.in_combat = false
	if not had:
		music._clips.erase(&"raid_2")
	music.raid_tier = 9
	_expect(music.current_clip() == &"raid", "a tier without its own track keeps the shared one")
	music.raid_tier = 0
	for id: StringName in DistrictData.DISTRICTS:
		_expect(DistrictData.AMBIENCE.has(id), "%s has its own ambience" % id)
	music.combat(true)
	music.play(&"officer")
	_expect(music.current_clip() == &"officer" and not music.in_combat, "the officer's yard has its own music")
	music.play(&"hub")
	_expect(music.current_clip() == &"hub", "back at the Old Baths")

	music.ambience([&"wind", &"rain"])
	await _frames(1)
	_expect(music._ambience.has(&"wind") and music._ambience.has(&"rain"), "ambience loops start")
	music.ambience([&"drips"])
	await create_timer(music.AMBIENCE_FADE + 0.3).timeout
	_expect(music._ambience.keys() == [&"drips"], "ambience loops that aren't wanted fade out (%s)" % [music._ambience.keys()])
	music.sting(&"victory")

	if failures.is_empty():
		print("MUSIC TEST PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, what: String) -> void:
	if not condition:
		failures.append(what)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
