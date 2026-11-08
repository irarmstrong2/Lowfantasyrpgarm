extends Node
## Pooled positional sound effects. Each cue picks a random variant with slight pitch drift.

const POOL_SIZE := 16
const CUES := {
	"swing": ["rpg/knifeSlice.ogg", "rpg/knifeSlice2.ogg", "rpg/drawKnife1.ogg", "rpg/drawKnife2.ogg"],
	"hit": ["impact/impactPunch_heavy_000.ogg", "impact/impactPunch_heavy_001.ogg", "impact/impactPunch_heavy_002.ogg", "impact/impactPunch_heavy_003.ogg", "impact/impactPunch_heavy_004.ogg"],
	"hit_armour": ["impact/impactPlate_medium_000.ogg", "impact/impactPlate_medium_001.ogg", "impact/impactPlate_medium_002.ogg"],
	"stagger": ["impact/impactPlate_heavy_000.ogg", "impact/impactPlate_heavy_001.ogg", "impact/impactPlate_heavy_002.ogg"],
	"parry": ["impact/impactBell_heavy_000.ogg", "impact/impactBell_heavy_001.ogg", "impact/impactBell_heavy_002.ogg"],
	"hurt": ["impact/impactPunch_medium_000.ogg", "impact/impactPunch_medium_001.ogg", "impact/impactPunch_medium_002.ogg"],
	"dodge": ["rpg/cloth1.ogg", "rpg/cloth2.ogg", "rpg/cloth3.ogg", "rpg/cloth4.ogg"],
	"death": ["impact/impactSoft_heavy_000.ogg", "impact/impactSoft_heavy_001.ogg", "impact/impactSoft_heavy_002.ogg"],
	"step": ["impact/footstep_concrete_000.ogg", "impact/footstep_concrete_001.ogg", "impact/footstep_concrete_002.ogg", "impact/footstep_concrete_003.ogg", "impact/footstep_concrete_004.ogg"],
	"bolt": ["impact/impactWood_light_000.ogg", "impact/impactWood_light_001.ogg"],
	"wall_slam": ["impact/impactWood_heavy_000.ogg", "impact/impactWood_heavy_001.ogg", "impact/impactWood_heavy_002.ogg"],
	"coins": ["rpg/handleCoins.ogg", "rpg/handleCoins2.ogg"],
	"door": ["rpg/doorOpen_1.ogg", "rpg/doorOpen_2.ogg", "rpg/doorClose_1.ogg"],
}

var _streams := {}
var _players: Array[AudioStreamPlayer3D] = []
var _next := 0


func _ready() -> void:
	for cue in CUES:
		var variants: Array[AudioStream] = []
		for file in CUES[cue]:
			variants.append(load("res://assets/audio/" + file))
		_streams[cue] = variants
	for i in POOL_SIZE:
		var player := AudioStreamPlayer3D.new()
		player.unit_size = 8.0
		player.max_distance = 40.0
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)


func play(cue: String, at: Vector3, volume_db := 0.0) -> void:
	var variants: Array = _streams.get(cue, [])
	if variants.is_empty():
		push_warning("Unknown sound cue %s" % cue)
		return
	var player := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = variants.pick_random()
	player.pitch_scale = randf_range(0.9, 1.1)
	player.volume_db = volume_db
	player.global_position = at
	player.play()
