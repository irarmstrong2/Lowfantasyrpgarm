extends "res://scripts/character_model.gd"
## A character held in one moment of a clip, for the memories' set pieces: Pim Arlan on his knees
## at the foot of the keep stair is a moment of Lie_StandUp. That frame becomes the model's
## idle before its AnimationTree is built; everything else is the usual CharacterModel.

## The clip to take the frame from, and when in it. Empty: an ordinary CharacterModel.
@export var pose_clip := ""
@export var pose_time := 0.0


func _build_tree() -> void:
	var source := _player.get_animation(pose_clip) if pose_clip != "" else null
	if source:
		var clip_name := StringName("%s@%.2f" % [pose_clip, pose_time])
		var library_name := _player.find_animation_library(source)
		var library := _player.get_animation_library(library_name)
		if not library.has_animation(clip_name):
			library.add_animation(clip_name, still_frame(source, pose_time))
		idle_animation = String(clip_name) if library_name == &"" else "%s/%s" % [library_name, clip_name]
	super()


## One frame of `source` at `time`, as a clip of its own (each bone's position, rotation and scale).
static func still_frame(source: Animation, time: float) -> Animation:
	var frame := Animation.new()
	frame.length = 0.001
	for track in source.get_track_count():
		var type := source.track_get_type(track)
		if type not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			continue
		var copy := frame.add_track(type)
		frame.track_set_path(copy, source.track_get_path(track))
		match type:
			Animation.TYPE_POSITION_3D:
				frame.position_track_insert_key(copy, 0.0, source.position_track_interpolate(track, time))
			Animation.TYPE_ROTATION_3D:
				frame.rotation_track_insert_key(copy, 0.0, source.rotation_track_interpolate(track, time))
			Animation.TYPE_SCALE_3D:
				frame.scale_track_insert_key(copy, 0.0, source.scale_track_interpolate(track, time))
	return frame
