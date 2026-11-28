extends Node
## A job that frees prisoners: the pens (A Name in the Pens, frame 7) or the Shambles' cold
## cellar (The Lad on the Stair). Break the locks on the cages, then hold for HOLD seconds while
## the prisoners make for the far gate and a wave comes in from the yard side. When the time is
## up they're through: `done` fires and the officer's yard unbars.
## Shows lock markers, the hold bar and the far gate's edge arrow, and gives the quest
## tracker live lines ("Break the locks on the pens 1 / 3", "Hold until they're through 12 s").

signal done

const HOLD := 20.0
## When the second half of the wave comes in, in seconds after the hold starts.
const SECOND_PULSE := 8.0
## Seconds between one prisoner setting off and the next.
const STAGGER := 0.7

## The jobs, by the objective's template (one cage 'P' per prisoner): the quest they answer and
## the flag that marks them done, which tip explains them, who sits in the cages (pen.gd dresses
## them; none named keeps the salt sheds' three), and every line they put on screen. The
## briefing (scripts/ui/raid_briefing.gd) and the raid map read the words too.
const JOBS := {
	&"pens": {"quest": &"pens", "flag": "pens_freed", "tip": &"pens", "prisoners": [],
		"order": "Free the prisoners in the salt sheds", "map": "The pens",
		"locks": "Break the locks on the pens", "hold": "Hold until they're through",
		"hold_title": "Hold the sheds", "hold_start": "Hold the sheds until they're through.",
		"seconds": "seconds until they're through", "through": "They're through.",
		"who": "Prisoners", "heading": "%d heading for the gate",
		"brief_title": "The pens",
		"brief": "Three cages in the salt sheds. The Varn marched the Quays' prisoners up here when the Quays fell.",
		"job": "[color=#%s]Free the prisoners.[/color] Break the three locks on the pens, then hold the sheds for twenty seconds while they run for the far gate. The yard opens after: clear the rearguard there and the cellar hatch is yours.",
		"rumour": "One of them keeps asking after a brother called Tam. Bring her out.", "source": "The smith"},
	&"conscripts": {"quest": &"conscripts", "flag": "oddo_freed", "tip": &"pens", "prisoners": [],
		"order": "Free the conscripts in Tanners' Row", "map": "The conscript pens",
		"locks": "Break the locks on the pens", "hold": "Hold until they're through",
		"hold_title": "Hold the yard", "hold_start": "Hold the yard until they're through.",
		"seconds": "seconds until they're through", "through": "They're through.",
		"who": "Conscripts", "heading": "%d heading for the gate",
		"brief_title": "The conscript pens",
		"brief": "Three cages under the tannery's drying racks, where the Varn keep the city's men for their levy.",
		"job": "[color=#%s]Free the conscripts.[/color] Break the three locks, then hold the yard for twenty seconds while they run for the far gate. The yard opens after: clear the rearguard there and the cellar hatch is yours.",
		"rumour": "One of them stood the sea wall the night it fell, and won't stop telling the guards so.", "source": "Pell"},
	&"cold_cellar": {"quest": &"lad_on_stair", "flag": "arlan_freed", "tip": &"cellar", "prisoners": [&"arlan"],
		"order": "Free the guardsman in the cold cellars", "map": "The cold cellar",
		"locks": "Break the lock on his cell", "hold": "Hold until he's through",
		"hold_title": "Hold the cellar", "hold_start": "Hold the cellar until he's through.",
		"seconds": "seconds until he's through", "through": "He's through.",
		"who": "The guardsman", "heading": "heading for the gate",
		"brief_title": "The cold cellars",
		"brief": "One cell among the meat hooks under Sorn's killing floor, where the Commission keeps what it wants kept.",
		"job": "[color=#%s]Free the guardsman.[/color] Break the lock on his cell, then hold the cellar for twenty seconds while he makes for the far gate. The yard opens after: clear the rearguard there and the cellar hatch is yours.",
		"rumour": "A palace guardsman, they say, taken on the keep stair. A year in the cold and still breathing. Somebody wants him that way.", "source": "Pell"},
}

var raid: Node3D
var section: Node3D
var pens: Array = []
## This raid's job: its JOBS entry, with the quest, prisoners and flag of whoever asked for it.
var job: Dictionary = JOBS.pens
var quest: StringName = &"pens"
var broken := 0
var holding := false
var freed := false
var time_left := HOLD

var _second_sent := false
var _shown_seconds := -1
var _overlay: CanvasLayer
var _bar_box: VBoxContainer
var _bar: Control
var _seconds: Label
var _lock_marks: Array[Control] = []
var _prisoner_mark: Control
var _gate_mark: Control


## A gem marker over something in the world: a lock, the prisoners, the far gate.
class Mark extends Control:
	var kind := "lock"  # lock, broken, prisoners, gate
	var arrow_angle := 0.0  # for the far gate when it's off screen
	var off_screen := false

	func _draw() -> void:
		var centre := Vector2(size.x * 0.5, 18)
		if kind == "gate" and off_screen:
			var tip := centre + Vector2.from_angle(arrow_angle) * 16
			var back := centre - Vector2.from_angle(arrow_angle) * 10
			var side := Vector2.from_angle(arrow_angle + PI * 0.5) * 12
			draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(0.66, 0.83, 0.8))
			return
		var faint := kind == "broken"
		var fill := Color(0.71, 0.52, 0.18) if kind == "lock" else Color(0.25, 0.42, 0.4)
		var edge := Color(0.94, 0.82, 0.56) if kind == "lock" else Color(0.66, 0.83, 0.8)
		if faint:
			fill = Color(0.2, 0.18, 0.15, 0.7)
			edge = Color(0.45, 0.42, 0.37, 0.8)
		else:
			draw_circle(centre, 24, Color(fill.r, fill.g, fill.b, 0.25))
		var gem := PackedVector2Array([centre + Vector2(0, -17), centre + Vector2(17, 0), centre + Vector2(0, 17), centre + Vector2(-17, 0)])
		draw_colored_polygon(gem, fill)
		var outline := gem.duplicate()
		outline.append(gem[0])
		draw_polyline(outline, edge, 2.0)
		var ink := Color(0.11, 0.08, 0.04) if kind == "lock" else Color(0.91, 0.96, 0.95)
		match kind:
			"lock", "broken":
				# A padlock: the shackle open on a broken one.
				draw_rect(Rect2(centre + Vector2(-6, -1), Vector2(12, 9)), ink)
				var lift := -4.0 if faint else 0.0
				draw_arc(centre + Vector2(0, -2 + lift), 4.5, PI, TAU, 10, ink, 2.0)
			"prisoners", "gate":
				draw_polyline(PackedVector2Array([centre + Vector2(-6, -6), centre + Vector2(0, 0), centre + Vector2(-6, 6)]), ink, 2.5)
				draw_polyline(PackedVector2Array([centre + Vector2(1, -6), centre + Vector2(7, 0), centre + Vector2(1, 6)]), ink, 2.5)


## `for_job` is a JOBS entry (the pens if empty); its "prisoners" dress the cages in order.
func setup(for_raid: Node3D, pens_section: Node3D, cages: Array, for_job := {}) -> void:
	raid = for_raid
	section = pens_section
	pens = cages
	job = for_job if not for_job.is_empty() else JOBS.pens
	quest = job.quest
	var named: Array = job.get("prisoners", [])
	for i in pens.size():
		var pen: Node3D = pens[i]
		pen.broken.connect(_on_broken)
		if i < named.size() and StringName(named[i]) != &"":
			pen.dress(StringName(named[i]))
	section.entered.connect(_on_entered)
	_build_overlay()


func _on_entered(_section: Node3D) -> void:
	Story.show_tip(job.tip)
	_update_tracker()


func _on_broken(_pen: Node3D) -> void:
	broken += 1
	_update_tracker()
	if broken < pens.size():
		raid.hud.show_message("The lock gives.  (%d of %d)" % [broken, pens.size()], 2.5)
		return
	_start_hold()


func _start_hold() -> void:
	holding = true
	time_left = HOLD
	raid.hud.show_message(job.hold_start, 3.0)
	_bar_box.visible = true
	Music.combat(true)
	section.spawn_wave(_wave_part(0), _wave_points())
	var route := _route()
	for i in pens.size():
		var pen: Node3D = pens[i]
		get_tree().create_timer(STAGGER * i, false).timeout.connect(pen.run.bind(route))
	_update_tracker()


## Half the wave now, the rest at SECOND_PULSE.
func _wave_part(part: int) -> Array[StringName]:
	var half := ceili(section.wave.size() / 2.0)
	var ids: Array[StringName] = []
	ids.assign(section.wave.slice(0, half) if part == 0 else section.wave.slice(half))
	return ids


## Where the wave comes in: the opening toward the officer's yard (the way on).
func _wave_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if section.links.size() < 2:
		points.assign(section.spawns)
		return points
	var way_on: Vector2i = section.links[1]
	var out := Vector3(way_on.x, 0, way_on.y)
	var across := Vector3(-out.z, 0, out.x)
	for offset: float in [-1.6, 1.6, 0.0]:
		points.append(section.global_position + out * 9.5 + across * offset)
	return points


## The prisoners' way out: through the middle of the sheds to the opening they came in by.
func _route() -> Array[Vector3]:
	var centre: Vector3 = section.global_position
	var way_in: Vector2i = section.links[0] if not section.links.is_empty() else Vector2i(0, 1)
	var out := Vector3(way_in.x, 0, way_in.y)
	var route: Array[Vector3] = [centre + Vector3(0, 0, -1.5), centre + out * 11.5, centre + out * 16.0]
	return route


func _far_gate() -> Vector3:
	var way_in: Vector2i = section.links[0] if not section.links.is_empty() else Vector2i(0, 1)
	return section.global_position + Vector3(way_in.x, 0, way_in.y) * 12.0


func _process(delta: float) -> void:
	if holding and not freed:
		if not raid.player.is_alive():
			return
		time_left = maxf(time_left - delta, 0.0)
		if not _second_sent and HOLD - time_left >= SECOND_PULSE:
			_second_sent = true
			section.spawn_wave(_wave_part(1), _wave_points())
		UiTheme.set_bar(_bar, time_left / HOLD)
		if ceili(time_left) != _shown_seconds:
			_shown_seconds = ceili(time_left)
			_seconds.text = str(_shown_seconds)
			_update_tracker()
		if time_left <= 0.0:
			_finish()
	_place_marks()


func _finish() -> void:
	freed = true
	holding = false
	_bar_box.visible = false
	if Raid.active:
		Story.set_flag(job.flag)
	Story.set_live_step(quest, "")
	done.emit()


func _update_tracker() -> void:
	if freed:
		return
	if holding:
		Story.set_live_step(quest, job.hold, "%d s" % ceili(time_left))
	else:
		# One lock needs no count.
		Story.set_live_step(quest, job.locks, "%d / %d" % [broken, pens.size()] if pens.size() > 1 else "")


# --- On screen -----------------------------------------------------------------

func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 4
	add_child(_overlay)
	for pen: Node3D in pens:
		_lock_marks.append(_mark("lock", "Lock"))
	_prisoner_mark = _mark("prisoners", job.who, _heading(pens.size()))
	_gate_mark = _mark("gate", "The far gate")

	# The hold bar across the top (frame 7b).
	_bar_box = VBoxContainer.new()
	_bar_box.add_theme_constant_override("separation", 8)
	_bar_box.position = Vector2(530, 30)
	_bar_box.custom_minimum_size.x = 540
	_bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_box.visible = false
	_overlay.add_child(_bar_box)
	var title := _outlined(UiTheme.text(job.hold_title, 28, UiTheme.PARCHMENT, "sc", false))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar_box.add_child(title)
	_bar = UiTheme.bar(1.0, Color(0.31, 0.55, 0.51), 540, 14)
	_bar_box.add_child(_bar)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 8)
	_seconds = _outlined(UiTheme.text(str(int(HOLD)), 24, UiTheme.PARCHMENT, "sc", false))
	line.add_child(_seconds)
	line.add_child(_outlined(UiTheme.text(job.seconds, 20, UiTheme.DIM, "sc", false)))
	_bar_box.add_child(line)


func _mark(kind: String, title: String, subtitle := "") -> Control:
	var mark := Mark.new()
	mark.kind = kind
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.size = Vector2(260, 90)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.position = Vector2(0, 38)
	words.custom_minimum_size.x = 260
	var name := _outlined(UiTheme.text(title, 18, UiTheme.PARCHMENT, "sc", false))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(name)
	if subtitle != "":
		var line := _outlined(UiTheme.text(subtitle, 15, UiTheme.TEAL, "italic", false))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(line)
	mark.add_child(words)
	mark.visible = false
	_overlay.add_child(mark)
	return mark


func _place_marks() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var near: bool = raid.player.global_position.distance_to(section.global_position) < 20.0
	for i in pens.size():
		var pen: Node3D = pens[i]
		var mark: Mark = _lock_marks[i]
		var kind := "broken" if pen.open else "lock"
		if mark.kind != kind:
			mark.kind = kind
			(mark.get_child(0).get_child(0) as Label).text = "Broken" if pen.open else "Lock"
			mark.modulate.a = 0.6 if pen.open else 1.0
			mark.queue_redraw()
		_put(mark, camera, pen.lock_position() + Vector3.UP * 1.6, near and not holding and not freed)

	var running: Array = pens.filter(func(pen: Node3D) -> bool: return pen.running and pen.prisoner.visible)
	if holding and not running.is_empty():
		var middle := Vector3.ZERO
		for pen: Node3D in running:
			middle += pen.prisoner.global_position
		middle /= running.size()
		(_prisoner_mark.get_child(0).get_child(1) as Label).text = _heading(running.size())
		_put(_prisoner_mark, camera, middle + Vector3.UP * 2.2, true)
	else:
		_prisoner_mark.visible = false

	_gate_mark.visible = holding
	if holding:
		var screen := camera.unproject_position(_far_gate() + Vector3.UP * 1.5)
		# Clear of the banner and tracker above and the vitals and key hints below.
		var view := Rect2(Vector2(60, 150), Vector2(1600 - 120, 520))
		var behind := camera.is_position_behind(_far_gate())
		var off := behind or not view.has_point(screen)
		if off != _gate_mark.off_screen:
			_gate_mark.off_screen = off
			_gate_mark.queue_redraw()
		if off:
			var from := Vector2(800, 450)
			var clamped := Vector2(clampf(screen.x, view.position.x, view.end.x), clampf(screen.y, view.position.y, view.end.y))
			_gate_mark.arrow_angle = (screen - from).angle()
			_gate_mark.queue_redraw()
			_gate_mark.position = clamped - Vector2(_gate_mark.size.x * 0.5, 18)
		else:
			_gate_mark.position = screen - Vector2(_gate_mark.size.x * 0.5, 18)


## "3 heading for the gate"; a lone prisoner's line has no count.
func _heading(count: int) -> String:
	var line: String = job.heading
	return line % count if "%d" in line else line


func _put(mark: Control, camera: Camera3D, at: Vector3, show: bool) -> void:
	mark.visible = show and not camera.is_position_behind(at)
	if mark.visible:
		mark.position = camera.unproject_position(at) - Vector2(mark.size.x * 0.5, 18)


func _outlined(label: Label) -> Label:
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return label
