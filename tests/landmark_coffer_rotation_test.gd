extends SceneTree
## Real batched geometry: a gold coffer must not desynchronise later fixture rotations.

class RaidProbe extends Node3D:
	var district := &"bourse"
	var layout: Dictionary

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run with a renderer: this check reads MultiMesh instance transforms")
		quit(1)
		return
	var art: Node3D = load("res://scripts/fx/district_landmark_art.gd").new()
	var checked := 0
	for seed_value in [1, 5, 73, 4242, 9000]:
		var raid := RaidProbe.new()
		root.add_child(raid)
		raid.layout = {"seed": seed_value, "district": &"bourse", "cells": [{
			"pos": Vector2i.ZERO, "kind": "officer", "template": &"bourse_strongroom",
			"links": [] as Array[Vector2i], "enemies": [] as Array[StringName],
		}]}
		RaidGenerator.build(raid.layout, raid)
		for candidate: Dictionary in art._candidates(raid):
			if candidate.mark != "Q": continue
			checked += 1
			if art._replacement_plan(raid, candidate).is_empty():
				printerr("FAIL: coin-stack replacement does not match its generated mesh for seed ", seed_value)
				quit(1)
				return
		raid.free()
		await process_frame
	art.free()
	if checked != 10:
		printerr("FAIL: expected two coin stacks per seed; checked ", checked)
		quit(1)
		return
	print("LANDMARK COFFER ROTATION PASSED: ", checked, " actual generated coin-stack replacements")
	quit()
