extends SceneTree
## Verify the real image hooks, actual displayed sizes, and the existing identity gate.
const IDS := ["gaoler","arlan","coss","wick","pells_man","jessen"]
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var stage := Control.new()
	root.add_child(stage)
	for id in IDS:
		var path := "res://assets/ui/portraits/%s.jpg" % id
		var texture: Texture2D = load(path)
		_expect(texture != null and texture.get_size() == Vector2(400,400),id + " has a 400-square imported portrait")
		for size in [60,150,200,250]:
			var portrait := UiTheme.portrait(id,size,size == 60)
			stage.add_child(portrait)
			_expect(portrait is TextureRect,id + " resolves to the image rather than the missing-face panel")
			if portrait is TextureRect:
				_expect(portrait.texture == texture,id + " uses the intended image")
				_expect(portrait.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED,id + " retains the existing crop behavior")
			portrait.queue_free()
		await process_frame
	var dialogue := load("res://scripts/ui/dialogue_window.gd")
	for pair in [["Guard","gaoler"],["Arlan","arlan"],["Coss","coss"],["Wick","wick"]]:
		_expect(dialogue.SPEAKERS[pair[0]].portrait == pair[1],pair[0] + " routes to the intended portrait")
	for id in [&"arlan",&"coss",&"wick",&"jessen"]:
		_expect(StoryData.PEOPLE[id].portrait == String(id),String(id) + " retains the journal identity")
	var story: Node = root.get_node("Story")
	var original_met: Dictionary = story.met.duplicate(true)
	story.met.erase(&"jessen")
	var journal: Node = load("res://scripts/ui/journal.gd").new()
	journal._selected["People"] = &"jessen"
	stage.add_child(journal)
	journal.open("People")
	await process_frame
	var exposed := false
	for image: TextureRect in journal.find_children("*","TextureRect",true,false):
		if image.texture and image.texture.resource_path.ends_with("/jessen.jpg"): exposed = true
	_expect(not exposed,"Jessen stays concealed while known only by reputation")
	journal.close()
	await process_frame
	story.met = original_met
	stage.queue_free()
	await process_frame
	if failures.is_empty(): print("MISSING PORTRAITS ART TEST PASSED")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
