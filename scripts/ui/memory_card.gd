extends UiScreen
## The closing card of a memory (frame 10b): the last of the scene, warm and dark behind the
## teller's closing words, then the verdict ("That's how he tells it.") and what it earned.
## Space (or Esc) goes back to the Old Baths.

const HUB := "res://scenes/old_baths.tscn"

var _done := false


## `id` names the memory in StoryData.FLASHBACKS; `result` is Campaign.finish_flashback()'s;
## `still` is the last frame of the scene (or null).
func open(id: StringName, result: Dictionary, still: Texture2D = null) -> void:
	closes_on_cancel = false
	var data: Dictionary = StoryData.FLASHBACKS[id]
	var root := make_root()
	var back := ColorRect.new()
	back.color = Color(0.03, 0.022, 0.015)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	if still:
		var picture := TextureRect.new()
		picture.texture = still
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.modulate = Color(0.8, 0.66, 0.5)
		var blur := ShaderMaterial.new()
		blur.shader = UiTheme.BLUR
		picture.material = blur
		root.add_child(picture)
	# Dark from the left, where the words go.
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.48, 0.85])
	fade.gradient.colors = PackedColorArray([Color(0.03, 0.024, 0.016, 0.96), Color(0.03, 0.024, 0.016, 0.86), Color(0.03, 0.024, 0.016, 0.35)])
	fade.fill_from = Vector2(0, 0)
	fade.fill_to = Vector2(1, 0)
	shade.texture = fade
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(shade)

	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 26)
	words.custom_minimum_size.x = 860
	place(words, Vector2(140, 250))
	root.add_child(words)
	words.add_child(UiTheme.text(data.title, 24, UiTheme.DIM, "sc", false))
	var closing := UiTheme.text(data.closing, 46, UiTheme.PARCHMENT)
	closing.custom_minimum_size.x = 860
	words.add_child(closing)
	var verdict := UiTheme.text(data.verdict, 40, UiTheme.OCHRE, "italic", false)
	words.add_child(verdict)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 30)
	place(foot, Vector2(140, 900 - 70 - 40))
	root.add_child(foot)
	var earned := HBoxContainer.new()
	earned.add_theme_constant_override("separation", 0)
	if result.get("first", false):
		earned.add_child(UiTheme.text("+%d experience  ·  " % int(result.xp), 22, UiTheme.PARCHMENT, "sc", false))
		earned.add_child(UiTheme.text("a skill point", 22, UiTheme.OCHRE, "sc", false))
		if result.get("levelled", false):
			earned.add_child(UiTheme.text("  ·  level %d" % int(result.level), 22, UiTheme.PARCHMENT, "sc", false))
	else:
		earned.add_child(UiTheme.text("Told again. Nothing new in the telling.", 22, UiTheme.DIM, "sc", false))
	foot.add_child(earned)
	foot.add_child(UiTheme.key_hint("Space", "back to the Old Baths", 19))

	# The words come up out of the dark.
	words.modulate.a = 0.0
	foot.modulate.a = 0.0
	verdict.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(words, "modulate:a", 1.0, 1.2)
	tween.tween_interval(1.4)
	tween.tween_property(verdict, "modulate:a", 1.0, 1.0)
	tween.tween_property(foot, "modulate:a", 1.0, 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		leave()


func leave() -> void:
	if _done:
		return
	_done = true
	close()
	get_tree().change_scene_to_file(HUB)
