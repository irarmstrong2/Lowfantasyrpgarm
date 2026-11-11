class_name ItemView
extends SubViewportContainer
## One item turning under a lamp (the inspect view, frame 2): drag to turn it, the wheel to
## zoom, and it turns slowly by itself when left alone. Also the icon baker: icon(entry)
## returns a texture at once and fills it in when the model has been rendered (headless runs
## have no renderer, so their icons stay blank).

const LAMP := Color(1.0, 0.86, 0.66)

var spin := true
var interactive := true

var _viewport: SubViewport
var _pivot: Node3D
var _camera: Camera3D
var _dragging := false
var _yaw := 0.6
var _pitch := -0.35
var _distance := 2.2

static var _icons := {}
static var _queue: Array = []
static var _baking := false


## `crew`: whose it is, when he wears it (see ItemModel.build).
func _init(entry = null, pixels := Vector2i(560, 560), crew := "") -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.size = pixels
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	var stage := _stage(_viewport)
	_pivot = stage.pivot
	_camera = stage.camera
	if entry != null:
		show_item(entry, crew)


func show_item(entry, crew := "") -> void:
	for child in _pivot.get_children():
		child.queue_free()
	_pivot.add_child(ItemModel.build(entry, crew))
	_apply()


func _process(delta: float) -> void:
	if spin and not _dragging:
		_yaw += delta * 0.45
		_apply()


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(_distance - 0.15, 1.2)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(_distance + 0.15, 3.4)
		_apply()
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_yaw += event.relative.x * 0.012
		_pitch = clampf(_pitch + event.relative.y * 0.008, -1.2, 1.0)
		_apply()
		accept_event()


func _apply() -> void:
	_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	_camera.position = Vector3(0, 0, _distance)


## A lit stage in its own world: the camera looks at the origin, where the item sits.
static func _stage(viewport: SubViewport) -> Dictionary:
	var world := Node3D.new()
	viewport.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.32, 0.27, 0.24)
	environment.environment.ambient_light_energy = 0.9
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(environment)
	var key := DirectionalLight3D.new()
	key.light_color = LAMP
	key.light_energy = 1.6
	key.rotation = Vector3(-0.8, -0.6, 0)
	world.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.65, 0.75)
	rim.light_energy = 0.6
	rim.rotation = Vector3(-0.3, 2.6, 0)
	world.add_child(rim)
	var pivot := Node3D.new()
	world.add_child(pivot)
	var camera := Camera3D.new()
	camera.fov = 32.0
	camera.position = Vector3(0, 0, 2.2)
	world.add_child(camera)
	camera.current = true
	return {"pivot": pivot, "camera": camera}


# --- Icons ----------------------------------------------------------------------------

## A square render of the item, for tiles and toasts. Returned at once; the picture arrives
## a frame or two later. Cached per item, tier and size, and per crew member when his own
## look changes it (`crew`: whose it is, when he wears it).
static func icon(entry, pixels := 128, crew := "") -> Texture2D:
	var id: StringName = entry.id if entry is Dictionary else StringName(entry)
	if ItemData.crew_look(entry, crew) == "":
		crew = ""
	var key := "%s/%d/%d/%s" % [id, ItemData.tier_of(entry), pixels, crew]
	if _icons.has(key):
		return _icons[key]
	var blank := Image.create(pixels, pixels, false, Image.FORMAT_RGBA8)
	var texture := ImageTexture.create_from_image(blank)
	_icons[key] = texture
	if DisplayServer.get_name() != "headless":
		_queue.append({"entry": entry, "texture": texture, "pixels": pixels, "crew": crew})
		if not _baking:
			_baking = true
			Callable(ItemView, "_bake").call_deferred()
	return texture


static func _bake() -> void:
	_baking = true
	var tree := Engine.get_main_loop() as SceneTree
	while not _queue.is_empty():
		var job: Dictionary = _queue.pop_front()
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.transparent_bg = true
		viewport.size = Vector2i(job.pixels, job.pixels)
		viewport.msaa_3d = Viewport.MSAA_4X
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		var stage := _stage(viewport)
		var model := ItemModel.build(job.entry, job.crew)
		model.rotation = Vector3(-0.35, 0.6, 0)
		stage.pivot.add_child(model)
		stage.camera.position = Vector3(0, 0, 2.0)
		tree.root.add_child(viewport)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		if image and not image.is_empty():
			job.texture.set_image(image)
		viewport.queue_free()
	_baking = false
