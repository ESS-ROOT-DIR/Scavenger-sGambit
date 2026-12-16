extends SceneTree
## Batch 26 pre-wire pin: UnlockReveal fire-on-unlock truth.
## FAILS loud until schema wires a live caller in main, then
## passes. Positive control: direct trigger fires.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch26.gd

const UnlockReveal := preload("res://addons/anim/unlock_reveal.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var reveal: Node = UnlockReveal.new()
	root.add_child(reveal)
	reveal.trigger("climber", "Climber")
	check("control unlock direct fires", reveal.active()
		and reveal.stats().triggers == 1, reveal.stats())
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("grep control buy_unlock present",
		main_text.contains("func _buy_unlock"))
	check("unlock reveal wired live caller",
		main_text.contains("UnlockReveal")
		or main_text.contains("unlock_reveal"),
		"FAIL LOUD: no live caller, schema wiring pending")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
