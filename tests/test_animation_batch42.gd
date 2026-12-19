extends SceneTree
## Batch 42 pins: Frost Nova crystals spawn/duration/shatter.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch42.gd

const FrostCrystals := preload("res://addons/anim/frost_crystals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var frost: Node3D = FrostCrystals.new()
	root.add_child(frost)
	var spawned: int = frost.erupt(Vector3.ZERO)
	check("eruption crystals spawn around mage", spawned == 14, spawned)
	check("eruption stat", frost.stats["eruptions"] == 1)
	var target := CharacterBody3D.new()
	root.add_child(target)
	var shards: int = frost.attach_feet(target, 3.0)
	check("feet crystals attach hit target", shards == 7, shards)
	check("feet locked count", frost.feet_count() == 1)
	frost.tick(2.9)
	check("still frozen before 3s", frost.feet_count() == 1)
	frost.tick(0.2)
	check("shatter on thaw after 3s", frost.feet_count() == 0
		and frost.stats["shatters"] == 1)
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("nova erupt caller wired", main_text.contains(
		"frost.erupt(_player.global_position)"))
	check("nova feet caller wired", main_text.contains(
		"frost.attach_feet(foe, 3.0 + _effect(\"frost_freeze\"))"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
