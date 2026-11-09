extends CanvasLayer
## The district card while a raid is built (frame 15): district art, a line about it, the
## officer, one tip for its enemies, and the raid seed. Holds the raid paused until the
## navmesh is ready, then fades out.

signal finished

const MIN_TIME := 1.8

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
	image.texture = load(data.card)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(image)
	var fade := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.set_color(0, Color(0.03, 0.027, 0.024, 0.95))
	gradient.gradient.set_color(1, Color(0.03, 0.027, 0.024, 0.1))
	gradient.gradient.add_point(0.45, Color(0.03, 0.027, 0.024, 0.75))
	gradient.fill_to = Vector2(0.8, 0)
	fade.texture = gradient
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(fade)

	var words := VBoxContainer.new()
	words.position = Vector2(130, 230)
	words.custom_minimum_size.x = 760
	words.add_theme_constant_override("separation", 14)
	root.add_child(words)
	words.add_child(UiTheme.text(DistrictData.TIER_NAMES[data.tier], 24, UiTheme.DIM, "sc", false))
	words.add_child(UiTheme.text(data.name, 96, UiTheme.PARCHMENT, "sc", false))
	words.add_child(UiTheme.text(data.flavor, 33, UiTheme.PARCHMENT, "italic"))
	if district == &"quays":
		words.add_child(UiTheme.text(data.title, 28, UiTheme.OCHRE, "sc", false))
	words.add_child(UiTheme.text("Held by %s: %s" % [data.officer, data.officer_line.to_lower()], 25, UiTheme.DIM))

	var foot := VBoxContainer.new()
	foot.position = Vector2(130, 760)
	foot.custom_minimum_size.x = 760
	foot.add_theme_constant_override("separation", 14)
	root.add_child(foot)
	var tip := HBoxContainer.new()
	tip.add_theme_constant_override("separation", 14)
	tip.add_child(UiTheme.text("Tip", 22, UiTheme.OCHRE, "sc", false))
	var tip_text := UiTheme.text(data.tip, 22)
	tip_text.custom_minimum_size.x = 700
	tip.add_child(tip_text)
	foot.add_child(tip)
	var progress := HBoxContainer.new()
	progress.add_theme_constant_override("separation", 20)
	_bar = UiTheme.bar(0.0, UiTheme.OCHRE, 560, 4)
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
