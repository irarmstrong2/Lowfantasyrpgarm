extends CanvasLayer
## Quiet-room choice: three Advantages, take one. Pauses the raid while open.

signal chosen(id: StringName)

var _player: Node


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10


func open(options: Array[StringName], player: Node) -> void:
	_player = player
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
	box.custom_minimum_size = Vector2(620, 0)
	panel.add_child(box)
	box.add_child(UiTheme.label("A moment's quiet", 40))
	box.add_child(UiTheme.label("Somebody left things behind. Take one.", 22, UiTheme.DIM))
	for id in options:
		var data: Dictionary = Raid.ADVANTAGES[id]
		var choice := UiTheme.button("%s  —  %s" % [data.name, data.text], _choose.bind(id))
		choice.custom_minimum_size.y = 56
		box.add_child(choice)
	UiTheme.center_later(panel)
	get_tree().paused = true
	(box.get_child(2) as Button).grab_focus()


func _choose(id: StringName) -> void:
	Raid.take(id, _player)
	get_tree().paused = false
	chosen.emit(id)
	queue_free()
