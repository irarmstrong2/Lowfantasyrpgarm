class_name UiScreen
extends CanvasLayer
## Base for full-screen menus (journal, briefing, report, Gazette, dossier, pause).
## Pauses the game while any screen is open and closes on Esc or its own toggle key.
## Screens lay themselves out on the game's 1600 x 900 canvas.

signal closed

const SCREEN_BLUR := preload("res://shaders/screen_blur.gdshader")

## Screens open right now; the game unpauses when the last one closes.
static var _open := 0

## A second key that also closes this screen, e.g. &"journal" for J.
var toggle_action: StringName = &""
var pauses := true
## Esc closes the screen unless this is false (dialogue, which must run to its end).
var closes_on_cancel := true

var _closing := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20


func _enter_tree() -> void:
	if pauses:
		_open += 1
		get_tree().paused = true


func _exit_tree() -> void:
	if pauses:
		_open = maxi(_open - 1, 0)
		if _open == 0:
			get_tree().paused = false


static func any_open() -> bool:
	return _open > 0


func close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if _closing:
		return
	var cancel := closes_on_cancel and event.is_action_pressed("ui_cancel")
	var toggle := toggle_action != &"" and InputMap.has_action(toggle_action) and event.is_action_pressed(toggle_action)
	if cancel or toggle:
		get_viewport().set_input_as_handled()
		close()


## A root control covering the 1600 x 900 canvas over the game, blurred and darkened
## (or over a still render, when `backdrop_path` is given).
func make_root(backdrop_path := "", dim := 0.45) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.make()
	add_child(root)
	if backdrop_path != "":
		root.add_child(UiTheme.backdrop(backdrop_path, dim))
	else:
		var shade := ColorRect.new()
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var mat := ShaderMaterial.new()
		mat.shader = SCREEN_BLUR
		mat.set_shader_parameter("dim", dim)
		shade.material = mat
		root.add_child(shade)
	return root


## Places `control` at a position and size on the 1600 x 900 canvas.
static func place(control: Control, at: Vector2, size := Vector2.ZERO) -> Control:
	control.position = at
	if size != Vector2.ZERO:
		control.custom_minimum_size = size
		control.size = size
	return control
