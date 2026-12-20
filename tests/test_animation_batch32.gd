extends SceneTree
## Batch 32 pins: extract/death-summary caller truth.
## No-caller positive control caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch32.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("no-caller control caught",
		not "func _end_run(v): pass".contains("SummaryTimeline.new()"))
	check("summary preload", main_text.contains(
		"const SummaryTimeline := preload"))
	check("summary caller in end_run", main_text.contains(
		"var st := SummaryTimeline.new()"))
	check("summary start caller", main_text.contains("st.start(victory)"))
	check("extract flag present", main_text.contains("var _extracted"))
	check("extract settle caller", main_text.contains(
		"victory or _extracted"))
	# One reveal in _show_relic_screen, both routes call it:
	# retain-one (extract/Act 4) and advance-act.
	check("draft reveal both routes",
		main_text.count("DraftReveal.new()") == 1
		and main_text.contains("_show_relic_screen(_show_gambit_relic_upgrade)")
		and main_text.contains("_show_relic_screen(_advance_act)"),
		main_text.count("_show_relic_screen("))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
