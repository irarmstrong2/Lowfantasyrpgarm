extends CanvasLayer
## The informer, caught (scripts/raid/collaborator_job.gd): three things to do with him, each with
## what it costs beside it. Modelled on the quiet room's choice (advantage_choice.gd), and like it
## pauses the raid while open.

signal chosen(id: StringName)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10


## `options`: [id, what you do, what it costs] for each, in order.
func open(title: String, words: String, options: Array) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.theme = UiTheme.make()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(720, 0)
	panel.add_child(box)
	box.add_child(UiTheme.label(title, 40))
	box.add_child(UiTheme.label(words, 22, UiTheme.DIM))
	for option: Array in options:
		var choice := UiTheme.button("%s  —  %s" % [option[1], option[2]], _choose.bind(StringName(option[0])))
		choice.custom_minimum_size.y = 56
		box.add_child(choice)
	UiTheme.center_later(panel)
	get_tree().paused = true
	(box.get_child(2) as Button).grab_focus()


func _choose(id: StringName) -> void:
	get_tree().paused = false
	chosen.emit(id)
	queue_free()
