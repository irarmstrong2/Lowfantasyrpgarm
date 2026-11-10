extends CanvasLayer
## The faint "From behind ×1.5" over the nearest enemy whose back is to Nell (cycle 4 frame 3):
## a blow there counts for more. It's a lesson, so it fades for good once she's landed a handful
## of them (counted in the campaign's flags, so it stays learned). Only for a crew member whose
## blows from behind do more (Player.behind_mult); Brenner never sees it.
## It also tells anyone what's live right now, and those never fade: "Riposte ×2" over the
## nearest enemy while a riposte is ready (after a parry or a catch), and "Open ×1.5" over the
## nearest staggered one.

const HANDFUL := 5
const SHOWN := 0.72
const RANGE := 7.0
## Just over the head, where frame 3 draws it.
const HEIGHT := 2.3

var player: Node3D

var _box: PanelContainer
var _words: Label
var _over: Node3D
var _alpha := 0.0


func _ready() -> void:
	_box = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(10.0 / 255.0, 9.0 / 255.0, 8.0 / 255.0, 0.5)
	style.border_color = Color(90.0 / 255.0, 76.0 / 255.0, 60.0 / 255.0, 0.6)
	style.set_border_width_all(1)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	_box.add_theme_stylebox_override("panel", style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words = UiTheme.text("", 17, Color("cfc4a6"), "sc", false)
	_box.add_child(_words)
	_box.visible = false
	add_child(_box)
	if player and player.has_signal("struck_from_behind"):
		player.struck_from_behind.connect(_on_struck)


func _process(delta: float) -> void:
	var target: Node3D = null
	if is_instance_valid(player) and player.is_alive() and float(player.get("_riposte_left")) > 0.0:
		target = _nearest(func(_enemy: Node3D) -> bool: return true)
		if target:
			_words.text = "Riposte ×%s" % String.num(player.riposte_mult, 2)
	if target == null and is_instance_valid(player) and player.is_alive() and player.get("opening_mult") != null:
		target = _nearest(func(enemy: Node3D) -> bool: return enemy.has_method("is_open") and enemy.is_open())
		if target:
			_words.text = "Open ×%s" % String.num(player.opening_mult, 2)
	if target == null and _wanted():
		target = _target()
		if target:
			_words.text = "From behind ×%s" % String.num(player.behind_mult, 2)
	if target:
		_over = target
	_alpha = move_toward(_alpha, SHOWN if target else 0.0, delta * 3.0)
	_box.visible = _alpha > 0.01 and is_instance_valid(_over)
	if not _box.visible:
		return
	_box.modulate.a = _alpha
	var camera := get_viewport().get_camera_3d()
	var anchor := _over.global_position + Vector3.UP * HEIGHT
	if camera == null or camera.is_position_behind(anchor):
		_box.visible = false
		return
	_box.position = camera.unproject_position(anchor) - Vector2(_box.size.x * 0.5, _box.size.y)
	# Over his health bars when they're up, not across them.
	var bars := _over.get_node_or_null("Overhead/Bars") as Control
	if bars and bars.is_visible_in_tree():
		_box.position.y -= bars.size.y + 4.0


## Strikes from behind landed so far, across the campaign.
static func landed() -> int:
	return int(Campaign.flags.get("behind_strikes", 0))


func _wanted() -> bool:
	return is_instance_valid(player) and player.is_alive() and player.get("behind_mult") != null \
		and player.behind_mult > 1.0 and landed() < HANDFUL


## The nearest living enemy within RANGE with its back to her.
func _target() -> Node3D:
	var best: Node3D = null
	var best_distance := RANGE
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_alive():
			continue
		var distance := enemy.global_position.distance_to(player.global_position)
		if distance < best_distance and player.is_behind(enemy):
			best = enemy
			best_distance = distance
	return best


## The nearest living enemy within RANGE that `test` accepts.
func _nearest(test: Callable) -> Node3D:
	var best: Node3D = null
	var best_distance := RANGE
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_alive() or not test.call(enemy):
			continue
		var distance := enemy.global_position.distance_to(player.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func _on_struck(_target_hit: Node3D) -> void:
	Campaign.flags["behind_strikes"] = landed() + 1
