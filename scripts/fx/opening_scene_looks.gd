extends RefCounted
## Opening-only look adapter; unknown looks remain with the shared scene look hook.
const ART := preload("res://scripts/fx/opening_art.gd")
const FILM := preload("res://scripts/fx/opening_film_art.gd")
static func apply(preset: String, _camera: Camera3D, stage: Node3D) -> bool:
 if preset not in ["opening_night", "opening_day"]: return false
 var host := stage.get_parent()
 var player := host.get_node_or_null("ScenePlayer") if host else null
 if player == null: return false
 ART.install(stage, player)
 var film: Node = FILM.install(stage, player)
 if film: film.apply_look(preset)
 return true
