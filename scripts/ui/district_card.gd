extends CanvasLayer
## The district card while a raid is built (frame 15): district art, a line about it, the
## officer, one tip for its enemies, and the raid seed. Holds the raid paused until the
## navmesh is ready, then fades out.

signal finished

const MIN_TIME := 1.8
const HELD_CARD_ART := preload("res://scripts/ui/held_card_art.gd")

var raid: Node3D

var _elapsed := 0.0
var _bar: Control
var _leaving := false


func open(raid_node: Node3D, district: StringName, raid_seed: int) -> void:
	raid = raid_node
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var data := Campaign.raid_data(district)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var black := ColorRect.new()
	black.color = Color(0.02, 0.02, 0.02)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(black)
	var image := TextureRect.new()
	image.texture = load(HELD_CARD_ART.image_path(district, data.card, Campaign, Story))
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(image)
	var fade := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.set_color(0, Color(0.025, 0.023, 0.022, 0.97))
	gradient.gradient.set_color(1, Color(0.025, 0.023, 0.022, 0.08))
	gradient.gradient.add_point(0.46, Color(0.025, 0.023, 0.022, 0.78))
	gradient.fill_to = Vector2(0.86, 0)
	fade.texture = gradient
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(fade)

	# A quiet frame and a compact column leave the scene itself unobstructed.
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 24
	frame.offset_top = 24
	frame.offset_right = -24
	frame.offset_bottom = -24
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := StyleBoxFlat.new()
	border.bg_color = Color.TRANSPARENT
	border.border_color = Color(0.65, 0.49, 0.28, 0.55)
	border.set_border_width_all(1)
	frame.add_theme_stylebox_override("panel", border)
	root.add_child(frame)

	var words := VBoxContainer.new()
	words.position = Vector2(120, 170)
	words.size = Vector2(700, 0)
	words.add_theme_constant_override("separation", 12)
	root.add_child(words)
	words.add_child(UiTheme.text(DistrictData.TIER_NAMES[data.tier], 22, UiTheme.OCHRE, "sc", false))
	words.add_child(UiTheme.text(data.name, 78, UiTheme.PARCHMENT, "sc"))
	# A quest's raid names the quest; an operation's, its stage.
	var title := String(data.get("quest_title", data.get("title", "")))
	if not title.is_empty():
		words.add_child(UiTheme.text(title, 27, UiTheme.OCHRE, "sc"))
	var rule := ColorRect.new()
	rule.color = Color(0.67, 0.5, 0.29, 0.7)
	rule.custom_minimum_size = Vector2(110, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(rule)
	# A quest's job line in place of the district's flavour.
	words.add_child(UiTheme.text(String(data.get("job_line", "")) if data.get("job_line", "") != "" else data.flavor, 29, UiTheme.PARCHMENT, "italic"))
	words.add_child(UiTheme.text("Held by %s: %s" % [data.officer, data.officer_line], 23, UiTheme.DIM))

	var foot := VBoxContainer.new()
	foot.position = Vector2(120, 700)
	foot.size = Vector2(700, 0)
	foot.add_theme_constant_override("separation", 12)
	root.add_child(foot)
	var tip := HBoxContainer.new()
	tip.add_theme_constant_override("separation", 14)
	tip.add_child(UiTheme.text("Tip", 22, UiTheme.OCHRE, "sc", false))
	var tip_text := UiTheme.text(data.tip, 22)
	tip_text.custom_minimum_size.x = 625
	tip.add_child(tip_text)
	foot.add_child(tip)
	var progress := HBoxContainer.new()
	progress.add_theme_constant_override("separation", 20)
	_bar = UiTheme.bar(0.0, UiTheme.OCHRE, 490, 4)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress.add_child(_bar)
	progress.add_child(UiTheme.text("Raid seed %d" % raid_seed, 17, UiTheme.DIM, "sc", false))
	foot.add_child(progress)
	get_tree().paused = true


func _process(delta: float) -> void:
	if _leaving:
		return
	_elapsed += delta
	var ready: bool = raid == null or raid.nav_ready
	UiTheme.set_bar(_bar, minf(_elapsed / MIN_TIME, 1.0 if ready else 0.9))
	if ready and _elapsed >= MIN_TIME:
		_leaving = true
		var tween := create_tween()
		tween.tween_property(get_child(0), "modulate:a", 0.0, 0.45)
		tween.tween_callback(func() -> void:
			get_tree().paused = false
			finished.emit()
			queue_free())
