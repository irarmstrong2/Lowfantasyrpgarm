extends "res://scripts/raid/rebel_job.gd"
## The informer: a Varn-paid townsman (the stage's "informer", his "trade", what he "sold") by his
## own shop sign in the objective section, guarded by its ambush. Once his guards are down, E on
## him opens the choice (scripts/ui/informer_choice.gd): hang him from his own sign, let him run to
## the Commission with a message, or keep him alive as your informer. What each costs is shown
## there and applied when the raid's over (rebellion.gd CHOICES). The job is done once chosen.

const REBELLION := preload("res://scripts/raid/rebellion.gd")
const CHOICE_SCREEN := "res://scripts/ui/informer_choice.gd"
const CLOTH := Color(0.36, 0.3, 0.24)
const SIGN := Color(0.52, 0.4, 0.22)
## The sign's arm: how high, and where he'd hang from it (section-local, off his spot).
const ARM_HEIGHT := 2.9
const HANG_AT := Vector3(-0.15, 0, -0.1)
const NECK := 1.5
const RUN_SPEED := 2.6

var informer: Node3D
var talk: Node3D
var rope: MeshInstance3D
var tag: Label3D
## Where he hangs from the arm (section-local, his feet).
var _hang_point := Vector3.ZERO
var choice: StringName = &""
var started := false


func _kind() -> StringName:
	return &"collaborator"


func who() -> String:
	return stage.get("informer", "Hobb Tarrant")


func trade() -> String:
	return stage.get("trade", "chandler")


func _build() -> void:
	var spot: Vector3 = spots()[0]
	# His sign: a post with an arm, the board hung off it, and room under the arm for a man.
	var post := StaticBody3D.new()
	post.name = "InformerSign"
	post.add_to_group("nav_source")
	post.position = spot + Vector3(0.9, 0, -0.1)
	section.add_child(post)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 3.0, 0.4)
	shape.shape = box
	shape.position.y = 1.5
	post.add_child(shape)
	WorldThings._mesh(post, Vector3(0.18, ARM_HEIGHT + 0.1, 0.18), Vector3(0, (ARM_HEIGHT + 0.1) * 0.5, 0), WOOD)
	WorldThings._mesh(post, Vector3(1.4, 0.12, 0.12), Vector3(-0.6, ARM_HEIGHT, 0), WOOD)
	WorldThings._mesh(post, Vector3(0.7, 0.5, 0.06), Vector3(-0.45, ARM_HEIGHT - 0.45, 0), SIGN)
	for side: float in [-0.7, -0.2]:
		WorldThings._mesh(post, Vector3(0.03, 0.2, 0.03), Vector3(side, ARM_HEIGHT - 0.12, 0), IRON)
	rope = MeshInstance3D.new()
	var cord := BoxMesh.new()
	cord.size = Vector3(0.05, 0.5, 0.05)
	cord.material = WorldThings._material(ROPE)
	rope.mesh = cord
	rope.position = spot + HANG_AT + Vector3(0, ARM_HEIGHT - 0.25, 0)
	rope.visible = false
	section.add_child(rope)
	_hang_point = spot + HANG_AT + Vector3(0, ARM_HEIGHT - 0.5 - NECK, 0)

	informer = Node3D.new()
	informer.name = "Informer"
	informer.position = spot + Vector3(0, 0, 0.5)
	section.add_child(informer)
	_figure(informer, stage.get("cloth", CLOTH))
	tag = _tag(informer, "%s, %s" % [who(), trade()], 2.05)
	talk = Node3D.new()
	talk.name = "Talk"
	talk.set_script(INTERACTABLE)
	talk.prompt = "Deal with %s" % who()
	talk.position = informer.position
	talk.visible = false
	section.add_child(talk)
	talk.used.connect(_ask)
	section.entered.connect(func(_s: Node3D) -> void: started = true)
	# His guards down, he's yours.
	section.cleared.connect(func(_s: Node3D) -> void:
		if choice == &"":
			talk.visible = true
			raid.hud.show_message("%s's guards are down. He's on his knees by his sign." % who(), 4.0))
	_record({"kind": "collaborator", "district": raid.district, "informer": who(), "trade": trade(), "choice": "",
		"hang_from": stage.get("hang_from", "his own sign"), "place": place()})


func order() -> String:
	return stage.get("order", "Find %s, the informer" % who())


## The three things to do with him, as the choice screen shows them: [id, what, what it costs].
func options() -> Array:
	var out := []
	for id: StringName in REBELLION.CHOICES:
		var data: Dictionary = REBELLION.CHOICES[id]
		var does: String = data.does
		if "%s" in does:
			does = does % stage.get("hang_from", "his own sign")
		out.append([id, does, data.costs])
	return out


func _ask(_talk: Node3D) -> void:
	var screen: CanvasLayer = load(CHOICE_SCREEN).new()
	raid.add_child(screen)
	screen.chosen.connect(choose)
	screen.open("%s, %s" % [who(), trade()], stage.get("sold", "He sold his neighbours' names to the Varn, a coin a name."), options())


## What's done with him: the job is done, and Raid.job says which.
func choose(id: StringName) -> void:
	if choice != &"":
		return
	choice = id
	talk.spent = true
	_record({"choice": String(id)})
	match id:
		&"hang":
			var lift := create_tween()
			lift.tween_property(informer, "position", _hang_point, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			lift.tween_callback(func() -> void: rope.visible = true)
			tag.modulate = Color(0.62, 0.22, 0.16)
			raid.hud.show_message("You hang %s from %s. The street will find him there in the morning." % [who(), stage.get("hang_from", "his own sign")], 5.0)
		&"run":
			var points := _way_on()
			var route: Array[Vector3] = [section.global_position, points[-1] if not points.is_empty() else section.global_position]
			_walk_off(informer, route, RUN_SPEED)
			raid.hud.show_message("%s runs for the Commission with your message, and every word of it is wrong." % who(), 5.0)
		_:
			_walk_off(informer, _way_out(informer.global_position), RUN_SPEED * 0.6)
			raid.hud.show_message("%s goes back to his %s. He's yours now, for as long as he fears you more than them." % [who(), stage.get("shop", "shop")], 5.0)
	_finish()


func line() -> Array:
	if choice == &"" and talk.visible:
		return ["Press %s at %s" % [Settings.key_text("interact"), who()], ""]
	if started:
		return ["Get to %s" % who(), "%d guarding him" % section.living_count()]
	return ["Get to " + place(), ""]


func goal() -> Array:
	if section.state == section.State.DORMANT:
		return [section, DistrictOperation.label(place())]
	if talk.can_interact():
		return [talk, who()]
	return []


func next_thing(_from := Vector3.ZERO) -> Node3D:
	return talk if talk.can_interact() else null


func doing() -> String:
	return "dealing with the informer"


func done_line() -> String:
	match choice:
		&"hang":
			return "%s hangs from %s." % [who(), stage.get("hang_from", "his own sign")]
		&"run":
			return "%s is gone to the Commission." % who()
	return "%s is yours now." % who()
