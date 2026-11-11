extends CanvasLayer
## The raid map (Tab, frame 13): what you've seen of the district. Sections you've walked
## are drawn with their doorways; sections glimpsed through a doorway are dashed; the rest
## stay dark. It doesn't pause the raid.

const CELL_PX := 150.0
const MAP_AREA := Rect2(470, 110, 660, 720)

var raid: Node3D

var _visited := {}
var _wait := 0.0
var _root: Control
var _view: Control


class MapView extends Control:
	var map: CanvasLayer

	func _draw() -> void:
		map.draw_map(self)


func _ready() -> void:
	layer = 12
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	var title := VBoxContainer.new()
	title.position = Vector2(60, 46)
	title.add_child(UiTheme.text(DistrictData.get_district(raid.district).name if raid.get("district") else "The customs house", 44, UiTheme.PARCHMENT, "sc", false))
	title.add_child(UiTheme.text("What you've seen of it, and what the informants told you" if _informed() else "What you've seen of it", 22, UiTheme.DIM, "italic", false))
	_root.add_child(title)
	_view = MapView.new()
	_view.map = self
	_view.position = MAP_AREA.position
	_view.size = MAP_AREA.size
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_view)
	var legend := UiTheme.panel(24)
	legend.position = Vector2(1170, 180)
	legend.custom_minimum_size.x = 380
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	legend.add_child(rows)
	for entry: Array in [["you", "You"], ["combat", "Ambush, cleared"], ["objective", raid.objective_label() if raid.has_method("objective_label") else "The stores"], ["officer", "Officer's yard"], ["quiet", "Quiet corner"], ["cache", "Strongbox"], ["glimpsed", "Glimpsed, not entered"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(26, 26)
		icon.set_meta("icon", entry[0])
		icon.draw.connect(func() -> void: _legend_icon(icon, entry[0]))
		row.add_child(icon)
		row.add_child(UiTheme.text(entry[1], 21, UiTheme.PARCHMENT, "body", false))
		rows.add_child(row)
	_root.add_child(legend)
	var hint := UiTheme.key_hint(Settings.key_text("raid_map"), "close", 19)
	hint.position = Vector2(60, 830)
	_root.add_child(hint)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.25
	var player: Node3D = raid.player
	_visited[_cell_at(player.global_position)] = true
	if _root.visible:
		_view.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("raid_map") and event.is_action_pressed("raid_map"):
		get_viewport().set_input_as_handled()
		_root.visible = not _root.visible
		_view.queue_redraw()
		var hud: Node = raid.get("hud")
		if hud and hud.get("frame"):
			hud.frame.visible = not _root.visible


func _cell_at(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / RaidGenerator.CELL), roundi(at.z / RaidGenerator.CELL))


func draw_map(view: Control) -> void:
	var cells: Array = raid.layout.cells
	var sections := {}
	for section in raid.sections:
		sections[_cell_at(section.global_position)] = section
	var lo := Vector2i(999, 999)
	var hi := Vector2i(-999, -999)
	for cell: Dictionary in cells:
		lo = Vector2i(mini(lo.x, cell.pos.x), mini(lo.y, cell.pos.y))
		hi = Vector2i(maxi(hi.x, cell.pos.x), maxi(hi.y, cell.pos.y))
	var span := Vector2(hi - lo + Vector2i.ONE) * CELL_PX
	var scale := minf(1.0, minf(view.size.x / span.x, view.size.y / span.y))
	var px := CELL_PX * scale
	var origin := (view.size - span * scale) * 0.5 - Vector2(lo) * px
	var glimpsed := glimpsed_cells()
	for cell: Dictionary in cells:
		var seen: bool = _visited.has(cell.pos)
		if not seen and not glimpsed.has(cell.pos):
			continue
		var rect := Rect2(origin + Vector2(cell.pos) * px + Vector2(4, 4), Vector2(px - 8, px - 8))
		if seen:
			view.draw_rect(rect, Color(0.165, 0.137, 0.11))
			view.draw_rect(rect, Color(0.54, 0.48, 0.39), false, 2.5)
			for link: Vector2i in cell.links:
				var door := 0.3 * px
				var centre := rect.get_center() + Vector2(link) * (px - 8) * 0.5
				var gap := Rect2(centre - Vector2(door, door) * 0.5, Vector2(door, door))
				if link.x != 0:
					gap = Rect2(centre - Vector2(6, door * 0.5), Vector2(12, door))
				else:
					gap = Rect2(centre - Vector2(door * 0.5, 6), Vector2(door, 12))
				view.draw_rect(gap, Color(0.165, 0.137, 0.11))
		else:
			_dashed(view, rect, Color(0.48, 0.44, 0.38))
		var section = sections.get(cell.pos)
		var cleared: bool = section != null and section.state == section.State.CLEARED
		_icon(view, cell.kind, rect.get_center(), px / 150.0, not seen, cleared)
	var player: Node3D = raid.player
	var here := origin + Vector2(player.global_position.x, player.global_position.z) / RaidGenerator.CELL * px + Vector2(px, px) * 0.5
	view.draw_circle(here, 10, Color(0.89, 0.84, 0.71))
	view.draw_arc(here, 10, 0, TAU, 24, Color(0, 0, 0), 3.0)


## Sections seen through a doorway but not entered (pos -> true). With the informants working
## in the Old Baths (the Shambles' service), the quiet rooms and strongboxes are known from the start.
func glimpsed_cells() -> Dictionary:
	var glimpsed := {}
	for cell: Dictionary in raid.layout.cells:
		if _visited.has(cell.pos):
			for link: Vector2i in cell.links:
				if not _visited.has(cell.pos + link):
					glimpsed[cell.pos + link] = true
		elif _informed() and cell.kind in ["quiet", "cache"]:
			glimpsed[cell.pos] = true
	return glimpsed


func _informed() -> bool:
	# Or an informer you kept alive instead of hanging (scripts/raid/collaborator_job.gd).
	return Campaign.has_service(&"informants") or not Campaign.informers().is_empty()


func _icon(view: Control, kind: String, at: Vector2, k: float, faint: bool, cleared: bool) -> void:
	var a := 0.55 if faint else 1.0
	match kind:
		"objective":
			var flame := PackedVector2Array()
			for i in 17:
				var t := i / 16.0 * TAU
				flame.append(at + Vector2(sin(t) * 16, -cos(t) * 24 + (8 if cos(t) < 0 else 0)) * k)
			view.draw_colored_polygon(flame, Color(0.81, 0.62, 0.31, a))
		"officer":
			view.draw_colored_polygon(PackedVector2Array([at + Vector2(-20, -12) * k, at + Vector2(0, -24) * k, at + Vector2(20, -12) * k,
				at + Vector2(20, 4) * k, at + Vector2(0, 24) * k, at + Vector2(-20, 4) * k]), Color(0.64, 0.13, 0.06, a))
		"quiet":
			view.draw_rect(Rect2(at + Vector2(-6, -8) * k, Vector2(12, 28) * k), Color(0.89, 0.84, 0.71, a))
			view.draw_circle(at + Vector2(0, -15) * k, 5 * k, Color(0.81, 0.62, 0.31, a))
		"cache":
			view.draw_rect(Rect2(at + Vector2(-20, -10) * k, Vector2(40, 26) * k), Color(0.54, 0.42, 0.23, a))
			view.draw_rect(Rect2(at + Vector2(-20, -10) * k, Vector2(40, 9) * k), Color(0.72, 0.58, 0.35, a))
		"combat":
			var colour := Color(0.58, 0.54, 0.47, a) if cleared or faint else Color(0.75, 0.22, 0.13, a)
			view.draw_line(at + Vector2(-14, -14) * k, at + Vector2(14, 14) * k, colour, 5 * k)
			view.draw_line(at + Vector2(-14, 14) * k, at + Vector2(14, -14) * k, colour, 5 * k)
		"start":
			view.draw_polyline(PackedVector2Array([at + Vector2(-10, 18) * k, at + Vector2(-10, -18) * k, at + Vector2(14, -10) * k, at + Vector2(-10, -2) * k]), Color(0.58, 0.54, 0.47, a), 4 * k)


func _legend_icon(icon: Control, kind: String) -> void:
	var at := icon.size * 0.5
	match kind:
		"you":
			icon.draw_circle(at, 8, Color(0.89, 0.84, 0.71))
		"glimpsed":
			_dashed(icon, Rect2(Vector2(4, 4), Vector2(18, 18)), Color(0.58, 0.54, 0.47))
		_:
			_icon(icon, kind, at, 0.5, false, true)


func _dashed(view: Control, rect: Rect2, colour: Color) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var length := a.distance_to(b)
		var d := 0.0
		while d < length:
			view.draw_line(a.lerp(b, d / length), a.lerp(b, minf(d + 10.0, length) / length), colour, 2.5)
			d += 18.0
