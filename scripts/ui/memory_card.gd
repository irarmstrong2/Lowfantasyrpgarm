extends UiScreen
## The closing card of a memory (frame 10b): the last of the scene, warm and dark behind the
## teller's closing words, then the verdict ("That's how he tells it.") and what it earned.
## A memory with the cold look (the honest telling) gets a cold, grey-blue dark instead.
## Space (or Esc) goes back to the Old Baths.

const HUB := "res://scenes/old_baths.tscn"
const TITLE := "res://scenes/title.tscn"
## Per look: the dark behind the card and the tint over the scene's last frame.
const LOOKS := {
	"warm": {"dark": Color(0.03, 0.022, 0.015), "shade": Color(0.03, 0.024, 0.016), "still": Color(0.8, 0.66, 0.5)},
	"cold": {"dark": Color(0.012, 0.017, 0.024), "shade": Color(0.012, 0.018, 0.026), "still": Color(0.6, 0.67, 0.76)},
}

var _done := false
var _ending := false


## `id` names the memory in StoryData.FLASHBACKS; `result` is Campaign.finish_flashback()'s;
## `still` is the last frame of the scene (or null).
func open(id: StringName, result: Dictionary, still: Texture2D = null) -> void:
	closes_on_cancel = false
	# The campaign's endings (StoryData.ENDINGS) use the same card, and lead back to the title.
	_ending = StoryData.ENDINGS.has(id)
	var data: Dictionary = StoryData.ENDINGS[id] if _ending else StoryData.FLASHBACKS[id]
	var look: Dictionary = LOOKS.get(data.get("look", "warm"), LOOKS.warm)
	var root := make_root()
	var back := ColorRect.new()
	back.color = look.dark
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	if still:
		var picture := TextureRect.new()
		picture.texture = still
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.modulate = look.still
		var blur := ShaderMaterial.new()
		blur.shader = UiTheme.BLUR
		picture.material = blur
		root.add_child(picture)
	# Dark from the left, where the words go.
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.48, 0.85])
	var dark: Color = look.shade
	fade.gradient.colors = PackedColorArray([Color(dark, 0.96), Color(dark, 0.86), Color(dark, 0.35)])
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

	# An ending also sets out the campaign it ends (Campaign.campaign_record), on the right.
	if _ending:
		var record := VBoxContainer.new()
		record.add_theme_constant_override("separation", 12)
		record.custom_minimum_size.x = 400
		place(record, Vector2(1080, 250))
		root.add_child(record)
		record.add_child(UiTheme.text("Your campaign", 24, UiTheme.DIM, "sc", false))
		for row: Array in Campaign.campaign_record():
			var line := VBoxContainer.new()
			line.add_theme_constant_override("separation", 0)
			line.add_child(UiTheme.text(row[0], 16, UiTheme.DIM, "sc", false))
			var value := UiTheme.text(row[1], 22, UiTheme.PARCHMENT)
			value.custom_minimum_size.x = 400
			line.add_child(value)
			record.add_child(line)
		record.modulate.a = 0.0
		create_tween().tween_property(record, "modulate:a", 1.0, 1.0).set_delay(3.2)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 30)
	place(foot, Vector2(140, 900 - 70 - 40))
	root.add_child(foot)
	var earned := HBoxContainer.new()
	earned.add_theme_constant_override("separation", 0)
	if _ending:
		earned.add_child(UiTheme.text("Week %d. The campaign is over." % Campaign.week, 22, UiTheme.DIM, "sc", false))
	elif result.get("first", false):
		earned.add_child(UiTheme.text("+%d experience  ·  " % int(result.xp), 22, UiTheme.PARCHMENT, "sc", false))
		earned.add_child(UiTheme.text("a skill point", 22, UiTheme.OCHRE, "sc", false))
		if result.get("levelled", false):
			earned.add_child(UiTheme.text("  ·  level %d" % int(result.level), 22, UiTheme.PARCHMENT, "sc", false))
	else:
		earned.add_child(UiTheme.text("Told again. Nothing new in the telling.", 22, UiTheme.DIM, "sc", false))
	foot.add_child(earned)
	foot.add_child(UiTheme.key_hint("Space", "back to the title" if _ending else "back to the Old Baths", 19))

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
	get_tree().change_scene_to_file(TITLE if _ending else HUB)
