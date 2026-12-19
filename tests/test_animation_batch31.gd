extends SceneTree
## Batch 31 pins: heal/draft-reveal caller truth.
## No-caller positive control caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch31.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("no-caller control caught",
		not "func _show_draft(): pass".contains("DraftReveal.new()"))
	check("draft reveal preload", main_text.contains(
		"const DraftReveal := preload"))
	check("draft reveal caller", main_text.contains(
		"_relic_reveal = DraftReveal.new()") and main_text.contains(
		"_relic_reveal.start(_relic_options.size())"))
	check("bandage heal caller", main_text.contains("HealRules.bandage_heal"))
	check("meat tick heal caller", main_text.contains("HealRules.meat_tick"))
	check("heal gcd caller", main_text.contains("HealRules.GCD_SECONDS"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
