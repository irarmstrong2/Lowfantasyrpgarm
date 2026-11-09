extends Node
## The papers must be taken, then the finite counterattack beaten before the yard opens. The
## raid's line in the tracker says where it stands (raid.gd _update_raid_line).
signal done
const HOLD := 15.0
var section: Node3D
var chest: Node3D
var taken := false
var complete := false
var remaining := HOLD

func setup(for_section: Node3D, at: Vector3) -> void:
	section = for_section
	chest = load("res://scenes/raid/cache_chest.tscn").instantiate()
	chest.prompt = "Seize Strand's dispatches"
	section.add_child(chest)
	chest.global_position = at
	chest.used.connect(_take)
	chest.visible = false
	section.cleared.connect(func(_s: Node3D) -> void: chest.visible = true)

func _take(_chest: Node3D) -> void:
	if taken:
		return
	taken = true
	var wave: Array[StringName] = [&"footman", &"crossbowman", &"footman"]
	section.spawn_wave(wave, section.spawns)
	Fx.bark(chest.global_position + Vector3.UP * 2, "The papers! Don't let them leave!")

func _process(delta: float) -> void:
	if not taken or complete:
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0 and section.state == section.State.CLEARED:
		complete = true
		done.emit()
