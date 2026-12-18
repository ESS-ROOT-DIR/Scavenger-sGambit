extends SceneTree
## Player level badge (Micheal 2026-12-18): bigger gold
## circle, purple level, centered on the XP track, top
## touching the HP bar bottom, bottom touching the panel
## bottom border. Authored unit-frame coordinates:
## plate y38 h118 (bottom 156), HP y66 h32 (bottom 98),
## XP track x128 w336 (center 296). Badge 58px at (267, 98).
## Run: godot --headless -s tests/test_player_level_badge.gd
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func find_named(node: Node, want: String) -> Node:
	if node.name == want:
		return node
	for child in node.get_children():
		var found := find_named(child, want)
		if found != null:
			return found
	return null

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var plate: Panel = find_named(main, "unit_frame_plate")
	var badge: Panel = find_named(main, "level_badge")
	var label: Label = main.get_meta("xp_level_label", null)
	check("plate badge label exist",
		plate != null and badge != null and label != null)
	if plate == null or badge == null or label == null:
		print("FAILURES ", failures)
		quit(1)
		return
	check("badge bigger: 58px circle",
		badge.size == Vector2(58, 58), badge.size)
	check("badge centered on xp track",
		absf(badge.position.x + badge.size.x * 0.5 - 296.0) < 0.001,
		badge.position)
	check("badge top touches hp bottom",
		absf(badge.position.y
			- (main._hp_bar.position.y + main._hp_bar.size.y)) < 0.001,
		[badge.position.y, main._hp_bar.position.y + main._hp_bar.size.y])
	check("badge bottom touches panel bottom border",
		absf(badge.position.y + badge.size.y
			- (plate.position.y + plate.size.y)) < 0.001,
		[badge.position.y + badge.size.y,
			plate.position.y + plate.size.y])
	var style := badge.get_theme_stylebox("panel") as StyleBoxFlat
	check("gold circle border",
		style != null and style.border_color == Color(0.95, 0.75, 0.3)
		and style.corner_radius_top_left == 29
		and style.border_width_left == 5,
		[style.border_color, style.corner_radius_top_left,
			style.border_width_left] if style != null else "no style")
	check("purple level number fills badge",
		label.position == badge.position and label.size == badge.size
		and label.get_theme_color("font_color") == Color(0.72, 0.35, 1.0)
		and label.get_theme_font_size("font_size") == 30,
		[label.position, label.size,
			label.get_theme_color("font_color"),
			label.get_theme_font_size("font_size")])
	# XP fill flanks the bigger badge, never hides behind it.
	main._level = 4
	main._xp = 130
	main._update_phase(false, 0.0)
	var fill: ColorRect = main.get_meta("xp_center_fill", null)
	var fill_r: ColorRect = main.get_meta("xp_center_fill_r", null)
	check("xp segments flank 58px badge at half level",
		fill != null and fill_r != null
		and absf(fill.size.x - 69.5) < 0.5
		and absf(fill.position.x + fill.size.x - 267.0) < 0.001
		and absf(fill_r.position.x - 325.0) < 0.001
		and label.text == "4",
		[fill.size, fill.position, fill_r.position, label.text] \
			if fill != null and fill_r != null else "no fill")
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
