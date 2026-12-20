extends SceneTree
## Batch 50 audit: bubble fit all classes + lineup distinctness.
## Headless state/file only, phone verdict Micheal's.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch50.gd

const ShieldBubble := preload("res://addons/anim/shield_bubble.gd")
const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var bubble: Node = ShieldBubble.new()
	root.add_child(bubble)
	check("mage violet tint", bubble.tint_for("mage")
		== Color(0.62, 0.30, 1.0))
	check("shield gold tint", bubble.tint_for("shield")
		== Color(1.0, 0.72, 0.20))
	var fits := {}
	for class_id in Pantheon.ROSTER:
		fits[str(bubble.fit_for(class_id))] = true
	check("one-size control fails", fits.size() > 1, fits.size())
	check("merlin hat fit", bubble.fit_for("mage").y > 1.4)
	check("atlas crown fit", bubble.fit_for("shield").y > 1.25)
	check("lilith wings fit", bubble.fit_for("phantom").x > 1.5)
	check("hyperion halo fit", bubble.fit_for("starfall").y > 1.3)
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var auto_text := FileAccess.get_file_as_string(
		"res://game/auto_levels.gd")
	check("mage 20hp merlin only", auto_text.contains(
		'return 20.0 if class_id == "mage" else 0.0')
		and main_text.contains("else 15.0"))
	check("shield 10s refill", main_text.contains(
		"shield_refill_delay = 10.0 if _class_id == \"shield\""))
	var bulwark := FileAccess.get_file_as_string(
		"res://data/skills/bulwark.tres")
	check("bulwark 50hp", bulwark.contains("\"shield\": 50.0"))
	check("lineup composite exists distinct", FileAccess.file_exists(
		"res://docs/pantheon_lineup.png"))
	var primaries := {}
	for class_id in Pantheon.ROSTER:
		primaries[str(Pantheon.identity(class_id)["primary"])] = true
	check("skin palettes nine distinct", primaries.size() == 9)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
