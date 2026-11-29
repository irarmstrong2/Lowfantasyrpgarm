extends CanvasLayer
## Markers over the hub (frame 14): a gold diamond with "!" where someone has work for you,
## a teal tick where a quest is ready to hand in, and quiet labels on the stations.

const PEOPLE := {&"pell": "pell", &"smith": "smith", &"nell": "nell", &"arlan": "arlan", &"oddo": "oddo", &"ravel": "ravel", &"coss": "coss", &"wick": "wick"}
const LABELS := {&"map": "City map", &"crew": "Crew board", &"stores": "The stores", &"sell": "Pell's stall", &"remember": "Sit and remember"}
const NAMES := {&"pell": "Pell", &"smith": "The smith", &"nell": "Nell", &"arlan": "Arlan", &"oddo": "Oddo", &"ravel": "Master Ravel", &"coss": "Master Coss", &"wick": "Wick"}
## How close to the screen's edge a marker may sit.
const EDGE := 12.0

var stations := {}

var _markers := {}


class Marker extends Control:
	var kind := "plain"

	func _draw() -> void:
		if kind == "plain":
			return
		var centre := Vector2(size.x * 0.5, 18)
		var gem := PackedVector2Array([centre + Vector2(0, -17), centre + Vector2(17, 0), centre + Vector2(0, 17), centre + Vector2(-17, 0)])
		var glow := Color(0.9, 0.67, 0.27, 0.25) if kind == "new" else Color(0.47, 0.75, 0.7, 0.25)
		draw_circle(centre, 24, glow)
		draw_colored_polygon(gem, Color(0.71, 0.52, 0.18) if kind == "new" else Color(0.25, 0.42, 0.4))
		var edge := gem.duplicate()
		edge.append(gem[0])
		draw_polyline(edge, Color(0.94, 0.82, 0.56) if kind == "new" else Color(0.66, 0.83, 0.8), 2.0)
		if kind == "new":
			draw_string(UiTheme.FONT, centre + Vector2(-10, 8), "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 22, Color(0.11, 0.08, 0.04))
		else:
			draw_polyline(PackedVector2Array([centre + Vector2(-7, 0), centre + Vector2(-2, 6), centre + Vector2(8, -6)]), Color(0.91, 0.96, 0.95), 3.0)


func _ready() -> void:
	layer = 4
	Story.changed.connect(_rebuild)
	Campaign.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for marker in _markers.values():
		marker.queue_free()
	_markers.clear()
	for id: StringName in stations:
		var marker := Marker.new()
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.custom_minimum_size = Vector2(240, 90)
		marker.size = marker.custom_minimum_size
		var title := ""
		var subtitle := ""
		if PEOPLE.has(id):
			var business: String = Story.business_with(PEOPLE[id])
			# A crew member who wants a word after a raid (Campaign.talk_for).
			var talk: bool = business == "" and Campaign.talk_for(PEOPLE[id]) != ""
			if talk:
				business = "new"
			marker.kind = business if business != "" else "plain"
			title = NAMES[id]
			subtitle = "Wants a word" if talk else _quest_for(PEOPLE[id], business)
		else:
			title = LABELS.get(id, "")
			if id == &"sell" and Campaign.has_service(&"fence"):
				title = "The fence"
		var plate := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.04, 0.035, 0.03, 0.78)
		style.border_color = Color(0.29, 0.24, 0.19)
		style.set_border_width_all(1)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 2
		style.content_margin_bottom = 4
		plate.add_theme_stylebox_override("panel", style)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		plate.add_child(words)
		var name := UiTheme.text(title, 19, UiTheme.PARCHMENT if marker.kind != "plain" else UiTheme.DIM, "sc", false)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(name)
		if subtitle != "":
			var line := UiTheme.text(subtitle, 15, UiTheme.OCHRE, "italic", false)
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			words.add_child(line)
		marker.add_child(plate)
		var plain: bool = marker.kind == "plain"
		plate.resized.connect(func() -> void:
			plate.position.x = (marker.size.x - plate.size.x) * 0.5
			plate.position.y = marker.size.y - plate.size.y if plain else 40.0)
		add_child(marker)
		_markers[id] = marker


func _quest_for(person: String, business: String) -> String:
	for id: StringName in StoryData.QUESTS:
		if Story.current_step(id).get("when", {}).get("talked", "") == person:
			return StoryData.QUESTS[id].title + (": hand in" if business == "turn_in" else "")
	return ""


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var screen := get_viewport().get_visible_rect().size
	for id: StringName in _markers:
		var marker: Marker = _markers[id]
		var station: Node3D = stations[id]
		var lift := 2.1 if PEOPLE.has(id) else 1.5
		var anchor := station.global_position + Vector3.UP * lift
		var behind := camera.is_position_behind(anchor)
		var at := camera.unproject_position(anchor)
		if behind:
			at = screen - at  # a point behind the camera projects mirrored
		var plain := marker.kind == "plain"
		# Station names only matter while the station is in view; someone with work for you stays
		# on screen, held at the nearest edge, so the work can always be found.
		marker.visible = station.visible and (not plain or (not behind and Rect2(Vector2.ZERO, screen).has_point(at)))
		var top := 0.0 if plain else -30.0
		marker.position = (at - Vector2(marker.size.x * 0.5, marker.size.y)).clamp(
				Vector2(EDGE, top), screen - marker.size - Vector2(EDGE, EDGE))
