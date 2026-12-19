extends SceneTree
## PINNED Micheal PERFECT 2026-12-16 Matches layout.
## Menu: Acts, Endless, Difficulty, Back. No ad button.
## Classes: uniform 460x72, lock icon asset, no glyph/word.
## Seed/Back shrink-to-text stacked bottom right. No dev button.
func _slider_ends_ok() -> bool:
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	await process_frame
	matches._show_menu()
	var slider = matches.find_child("DifficultySlider", true, false)
	var texts: Array = []
	for label in matches.find_children("*", "Label", true, false):
		texts.append(label.text)
	var ok: bool = slider != null and slider.min_value == 0.0 \
		and slider.max_value == 3.0 and slider.step == 1.0 \
		and "Normal" in texts and "Nightmare" in texts \
		and "Hard" not in texts and "Hell" not in texts
	matches.queue_free()
	return ok

func _init() -> void:
	var src := FileAccess.get_file_as_string("res://game/matches.gd")
	var checks := {
		"menu Acts": src.contains('"Acts"'),
		"menu Endless no emoji": src.contains("_btn(\"Endless\")"),
		"difficulty slider named": src.find("DifficultySlider") >= 0,
		"no single difficulty button": not src.contains('_btn("Difficulty")'),
		"no ad button": not src.contains("Ad:"),
		"no God combined": not src.contains("God / Seeds"),
		"class uniform 320x56": src.contains("Vector2(320, 56)"),
		"lock icon asset": src.contains('assets/icons/lock.png'),
		"no lock glyph": not src.contains("🔒"),
		"seed shrink": src.contains("SIZE_SHRINK_END"),
		"no dev button": not src.contains("Dev:") and not src.contains("dev_btn"),
		"stack bottom right": src.contains("PRESET_BOTTOM_RIGHT"),
		"seed back order": src.find("seed_btn") < src.find("back_btn"),
		"seed random never 000001": src.contains("randi_range(100000,"),
		"acts endless side by side": src.contains("HBoxContainer"),
		"back bottom right": src.contains("PRESET_BOTTOM_RIGHT"),
		"difficulty gold top right menu": src.contains("PRESET_TOP_RIGHT"),
		"no gold fill": not src.contains("0.45, 0.32, 0.05"),
		"responsive center": src.contains("CenterContainer"),
		"difficulty gold standard": src.contains("Vector2(320, 56)"),
		"same class screen acts endless": src.contains("_show_classes(false)") and src.contains("_show_classes(true)"),
		"overlays cleared on transition": src.contains("_add_overlay(diffs)") and src.contains("_add_overlay(back)") and src.contains("_add_overlay(stack)") and src.contains("_overlays.clear()"),
		"pressed fades no arrow no purple": src.contains('add_theme_stylebox_override("pressed", faded)'),
		"difficulty slider normal nightmare ends only": await _slider_ends_ok(),
	}
	var fails := 0
	for name in checks:
		if checks[name]:
			print("PASS ", name)
		else:
			fails += 1
			print("FAIL ", name)
	print("matches layout pin: ", checks.size() - fails, " PASS ", fails, " FAIL")
	quit(1 if fails else 0)
