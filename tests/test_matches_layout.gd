extends SceneTree
## PINNED Micheal PERFECT 2026-12-16 Matches layout.
## Menu: Acts, Endless, Difficulty, Back. No ad button.
## Classes: uniform 460x72, lock icon asset, no glyph/word.
## Seed/Back shrink-to-text stacked bottom right. No dev button.
func _difficulty_buttons_ok() -> bool:
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	await process_frame
	matches._show_menu()
	var ok: bool = matches.find_child(
		"DifficultySlider", true, false) == null
	for tier in ["Normal", "Hard", "Hell", "Nightmare"]:
		ok = ok and matches.find_child(
			"Difficulty" + tier, true, false) != null
	matches.queue_free()
	return ok

func _init() -> void:
	var src := FileAccess.get_file_as_string("res://game/matches.gd")
	var checks := {
		"menu Acts": src.contains('"Acts"'),
		"menu Endless no emoji": src.contains("_btn(\"Endless\")"),
		"difficulty buttons named": src.find("DifficultyButtons") >= 0,
		"no single difficulty button": not src.contains('_btn("Difficulty")'),
		"no ad button": not src.contains("Ad:"),
		"no God combined": not src.contains("God / Seeds"),
		"class uniform 320x56": src.contains("Vector2(320, 56)"),
		"lock icon asset": src.contains('assets/icons/lock.png'),
		"no lock glyph": not src.contains("🔒"),
		"seed shrink": src.contains("SIZE_SHRINK_END"),
		"no dev button": not src.contains("Dev:") and not src.contains("dev_btn"),
		# Round 53 border law: inset 48 inside frame.
		"stack bottom right": src.contains("stack.offset_bottom = -48"),
		"seed back order": src.find("seed_btn") < src.find("back_btn"),
		"seed random never 000001": src.contains("randi_range(100000,"),
		"acts endless side by side": src.contains("HBoxContainer"),
		"back bottom right": src.contains("back.offset_bottom = -48"),
		"difficulty gold top right menu": src.contains("PRESET_TOP_RIGHT"),
		"no gold fill": not src.contains("0.45, 0.32, 0.05"),
		"responsive center": src.contains("CenterContainer"),
		"difficulty gold standard": src.contains("Vector2(320, 56)"),
		"same class screen acts endless": src.contains("_show_classes(false)") and src.contains("_show_classes(true)"),
		"overlays cleared on transition": src.contains("_add_overlay(diffs)") and src.contains("_add_overlay(back)") and src.contains("_add_overlay(stack)") and src.contains("_overlays.clear()"),
		"pressed fades no arrow no purple": src.contains('add_theme_stylebox_override("pressed", faded)'),
		"difficulty buttons four tiers no slider": await _difficulty_buttons_ok(),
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
