extends Node
## Music and ambience.
## - One player on the Music bus runs an AudioStreamInteractive with a clip per mood (title,
##   prologue, hub, raid, combat, officer) and crossfades when the mood changes.
## - In a raid, an ambush crossfades to the combat drums, and the exploration track comes
##   back a few seconds after the ambush is cleared. (The drums don't share the exploration
##   track's tempo, so they replace it rather than layer over it.)
## - Stings (victory, defeat) play on a second player while the music ducks under them.
## - Ambience loops (wind, rain, harbour, drips) fade in and out on the SFX bus; braziers carry
##   their own positional crackle (scripts/brazier.gd).
## Files: assets/audio/music/<mood>.ogg|.mp3|.wav and sting_<id>; assets/audio/ambience/<id>.
## A missing file is skipped, so a gap means silence rather than an error. Credits: CREDITS.md.

const MUSIC_DIR := "res://assets/audio/music/"
const AMBIENCE_DIR := "res://assets/audio/ambience/"
const MOODS: Array[StringName] = [&"title", &"prologue", &"hub", &"raid", &"combat", &"officer"]
## Each tier's own raid and ambush music (raid_1/combat_1 … raid_4/combat_4), where its file exists;
## a tier without one plays the shared raid/combat track.
const TIER_MOODS: Array[StringName] = [&"raid_1", &"raid_2", &"raid_3", &"raid_4", &"combat_1", &"combat_2", &"combat_3", &"combat_4"]
## The city tier of the raid under way (DistrictData "tier", 1-4; 0 for none), set by the raid.
var raid_tier := 0
## Seconds to crossfade between moods (no BPM is set, so fades are read as seconds).
const FADE := 2.5
const INTO_COMBAT := 1.0
const OUT_OF_COMBAT := 3.0
## How long the drums carry on after an ambush is cleared.
const COMBAT_LINGER := 3.0
const MUSIC_DB := -3.0
## Loudness of each ambience loop.
const AMBIENCE_DB := {
	&"wind": -17.0, &"rain": -14.0, &"harbour": -16.0, &"drips": -15.0, &"fire": -8.0,
	&"gulls": -20.0, &"flies": -19.0, &"crowd": -22.0, &"birds": -21.0,
	&"bells": -24.0, &"forge": -23.0,
}
const AMBIENCE_FADE := 2.0

## The mood the scene asked for; the clip playing is "combat" instead while an ambush is live.
var mood: StringName = &""
var in_combat := false

var _player: AudioStreamPlayer
var _sting: AudioStreamPlayer
var _stream: AudioStreamInteractive
var _clips := {}  # mood -> clip index in _stream
var _playing: StringName = &""
var _linger: SceneTreeTimer
var _duck_tween: Tween
var _ambience := {}  # id -> AudioStreamPlayer
var _ambience_tweens := {}  # id -> Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = &"Music"
	_player.volume_db = MUSIC_DB
	add_child(_player)
	_sting = AudioStreamPlayer.new()
	_sting.bus = &"Music"
	add_child(_sting)
	_build()


func _build() -> void:
	var streams := {}
	for id in MOODS + TIER_MOODS:
		var clip := load_loop(MUSIC_DIR, id)
		if clip:
			streams[id] = clip
	if streams.is_empty():
		return
	_stream = AudioStreamInteractive.new()
	_stream.clip_count = streams.size()
	var index := 0
	for id: StringName in streams:
		_stream.set_clip_name(index, id)
		_stream.set_clip_stream(index, streams[id])
		_clips[id] = index
		index += 1
	var any := AudioStreamInteractive.CLIP_ANY
	_transition(any, any, FADE)
	# Any raid track into any ambush drums quickly, and back slowly.
	for explore: StringName in _clips:
		if not String(explore).begins_with("raid"):
			continue
		for fight: StringName in _clips:
			if String(fight).begins_with("combat"):
				_transition(_clips[explore], _clips[fight], INTO_COMBAT)
				_transition(_clips[fight], _clips[explore], OUT_OF_COMBAT)
	_player.stream = _stream


func _transition(from: int, to: int, seconds: float) -> void:
	_stream.add_transition(from, to, AudioStreamInteractive.TRANSITION_FROM_TIME_IMMEDIATE,
		AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_CROSS, seconds)


# --- Music --------------------------------------------------------------------

## Crossfades to `id` (title, prologue, hub, raid, officer). Leaving a raid ends any combat.
func play(id: StringName) -> void:
	mood = id
	if id != &"raid":
		in_combat = false
	_refresh()


## An ambush started (true) or was cleared (false). Only changes the music during a raid.
func combat(on: bool) -> void:
	if on:
		_linger = null
		in_combat = true
		_refresh()
	elif in_combat:
		var timer := get_tree().create_timer(COMBAT_LINGER, true)
		_linger = timer
		await timer.timeout
		if _linger == timer:
			in_combat = false
			_refresh()


## The clip that should be playing for the mood and the fighting.
func current_clip() -> StringName:
	if mood != &"raid":
		return mood
	var fight := StringName("combat_%d" % raid_tier)
	var explore := StringName("raid_%d" % raid_tier)
	if in_combat:
		if _clips.has(fight):
			return fight
		if _clips.has(&"combat"):
			return &"combat"
	return explore if _clips.has(explore) else &"raid"


func _refresh() -> void:
	var clip := current_clip()
	if not _clips.has(clip):
		return
	if clip == _playing and _player.playing:
		return
	_playing = clip
	if not _player.playing:
		_stream.initial_clip = _clips[clip]
		_player.play()
		return
	var playback := _player.get_stream_playback() as AudioStreamPlaybackInteractive
	if playback:
		playback.switch_to_clip(_clips[clip])


## A short phrase over the music (victory, defeat). The music ducks under it.
func sting(id: StringName) -> void:
	var stream := load_loop(MUSIC_DIR, StringName("sting_" + id), false)
	if stream == null:
		return
	_sting.stream = stream
	_sting.play()
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(_player, "volume_db", MUSIC_DB - 14.0, 0.3)
	_duck_tween.tween_interval(maxf(stream.get_length() - 1.0, 0.5))
	_duck_tween.tween_property(_player, "volume_db", MUSIC_DB, 1.5)


## Fades the music out over `seconds`, then stops it (a story scene's quiet: ScenePlayer).
## A mood played before the fade ends keeps playing.
func fade_out(seconds := 2.0) -> void:
	var fading := mood
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(_player, "volume_db", -50.0, seconds)
	_duck_tween.tween_callback(func() -> void:
		if mood == fading:
			stop()
		_player.volume_db = MUSIC_DB)


func stop() -> void:
	_player.stop()
	mood = &""
	_playing = &""


# --- Ambience -----------------------------------------------------------------

## Fades in the named loops and fades out any others.
func ambience(ids: Array) -> void:
	for id: StringName in _ambience.keys():
		if not ids.has(id):
			_fade_ambience(id, -60.0, true)
	for id in ids:
		id = StringName(id)
		if not _ambience.has(id):
			var stream := load_loop(AMBIENCE_DIR, id)
			if stream == null:
				continue
			var loop := AudioStreamPlayer.new()
			loop.bus = &"SFX"
			loop.stream = stream
			loop.volume_db = -60.0
			add_child(loop)
			loop.play(randf() * maxf(stream.get_length() - 1.0, 0.0))
			_ambience[id] = loop
		_fade_ambience(id, AMBIENCE_DB.get(id, -15.0), false)


func _fade_ambience(id: StringName, db: float, then_stop: bool) -> void:
	var loop: AudioStreamPlayer = _ambience[id]
	if _ambience_tweens.has(id):
		_ambience_tweens[id].kill()
	var tween := create_tween()
	tween.tween_property(loop, "volume_db", db, AMBIENCE_FADE)
	if then_stop:
		tween.tween_callback(func() -> void:
			loop.queue_free()
			_ambience.erase(id)
			_ambience_tweens.erase(id))
	_ambience_tweens[id] = tween


## A looping stream from `dir`, preferring .ogg, then .mp3, then .wav; null when there's no file.
static func load_loop(dir: String, id: StringName, looped := true) -> AudioStream:
	for ext: String in [".ogg", ".mp3", ".wav"]:
		var path := dir + String(id) + ext
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
				stream.loop = looped
			elif stream is AudioStreamWAV:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if looped else AudioStreamWAV.LOOP_DISABLED
				if looped:
					stream.loop_begin = 0
					stream.loop_end = int(stream.get_length() * stream.mix_rate)
			return stream
	return null
