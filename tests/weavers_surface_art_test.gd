extends "res://tests/candle_surface_art_test.gd"
## Reuse the real-raid preservation checks with the dye works' actual vat markers.

func _initialize() -> void:
	subject = &"weavers_steps"
	work_template = &"dye_works"
	work_markers = "k"
	wear_kind = 6
	review_name = "WEAVERS"
	super._initialize()
