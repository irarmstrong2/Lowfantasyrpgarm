extends Node3D
## The opening (docs/mockups/cycle14.html, part 1): SceneData.OPENING played by ScenePlayer on
## the opening stage, then "Thursday" and the prologue as before. If the stage can't be built,
## the old text cards (scenes/intro.tscn) play instead. The root is named "Intro", so Esc doesn't
## pause and play time doesn't count here (Pause.NOT_IN, Campaign.NO_PLAY_TIME).

const ID := &"opening"
const PROLOGUE := "res://scenes/prologue/prologue.tscn"
const CARDS := "res://scenes/intro.tscn"

## Where to go at the end: empty for the prologue; a replay (the journal) sets where it came from.
static var after := ""

var stage: Node3D
var player: ScenePlayer


func _ready() -> void:
	var scene := SceneData.get_scene(ID)
	var stage_script: Script = load(scene.get("stage", "")) if scene.has("stage") else null
	if stage_script == null:
		_fallback()
		return
	stage = stage_script.new()
	stage.name = "Stage"
	add_child(stage)
	if not stage.build():
		_fallback()
		return
	player = ScenePlayer.new()
	player.name = "ScenePlayer"
	add_child(player)
	player.finished.connect(_on_finished)
	player.play(scene, stage)


func _fallback() -> void:
	push_warning("The opening's stage didn't build; playing the text cards instead.")
	get_tree().change_scene_to_file.call_deferred(CARDS)


func _on_finished(_skipped: bool) -> void:
	var next := after if after != "" else PROLOGUE
	after = ""
	get_tree().change_scene_to_file.call_deferred(next)
