extends SceneTree
## Loads every script (scripts/, tests/, ai/tasks/) and the new scenes, and names any that fail
## to compile. A quick first check after editing, since most screens only load when opened.
## Run: godot --headless --path . -s res://tests/scripts_test.gd

var _done := false

func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var bad: Array[String] = []
	var count := 0
	for dir in ["res://scripts", "res://tests", "res://ai/tasks"]:
		for path in _scripts(dir):
			if path.ends_with("scripts_test.gd"):
				continue
			count += 1
			var script := load(path) as GDScript
			if script == null or not script.can_instantiate():
				bad.append(path)
	for path in ["res://scenes/intro.tscn", "res://scenes/prologue/prologue.tscn"]:
		count += 1
		if load(path) == null:
			bad.append(path)
	if bad.is_empty():
		print("SCRIPTS TEST PASSED (%d loaded)" % count)
	for path in bad:
		printerr("FAIL: ", path)
	quit(1 if bad else 0)
	return true


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(sub)))
	return out
