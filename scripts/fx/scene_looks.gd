extends RefCounted
## CODEX'S FILE: the cinematics' looks (docs/cinematics-handover.md). A shot's "look" key calls
## apply() with its name, the scene camera and the stage (the opening's OpeningStage, or a raid's
## RaidScenes.Stage for the officer scenes). Set the grade, fog, light and any post here: find the
## WorldEnvironment under the stage's scene (stage.get_tree().current_scene), duplicate its
## Environment before changing it (it's shared), and keep what you change so "default" can restore it.
## Unknown names do nothing, so shots can name looks before they exist.

static func apply(look: String, camera: Camera3D, stage: Node3D) -> void:
	pass
