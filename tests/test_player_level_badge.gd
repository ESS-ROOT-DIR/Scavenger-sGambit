extends SceneTree
## Player level badge (Micheal 2026-12-18): gold circle a
## touch smaller, purple level, and the XP bar centered on
## the circle both ways. Authored unit-frame coordinates:
## plate y38 h118 (bottom 156), HP y66 h32 (bottom 98),
## XP track x128 y122 w336 h10 (center 296, 127).
## Badge 50px at (271, 102), centered in the HP-to-panel band.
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
	# HUD build can land after the first process frame
	# under parallel load; wait for the nodes, capped.
	var plate: Panel = null
	var badge: Panel = null
	var xp_track: Panel = null
	var xp_tick: ColorRect = null
	var label: Label = null
	for i in 240:
		await process_frame
		plate = find_named(main, "unit_frame_plate")
		badge = find_named(main, "level_badge")
		xp_track = find_named(main, "xp_track")
		xp_tick = find_named(main, "xp_center_tick")
		label = main.get_meta("xp_level_label", null)
		if plate != null and badge != null and label != null \
				and xp_track != null and xp_tick != null:
			break
	check("plate badge label xp exist",
		plate != null and badge != null and label != null
		and xp_track != null and xp_tick != null,
		[plate, badge, label, xp_track, xp_tick])
	if plate == null or badge == null or label == null \
			or xp_track == null or xp_tick == null:
		print("FAILURES ", failures)
		quit(1)
		return
	check("badge a touch smaller: 50px circle",
		badge.size == Vector2(50, 50), badge.size)
	check("badge and xp bar share center",
		badge.position + badge.size * 0.5 == Vector2(296, 127)
		and xp_track.position + xp_track.size * 0.5
			== Vector2(296, 127)
		and main._xp_bar.position + main._xp_bar.size * 0.5
			== Vector2(296, 127)
		and xp_tick.position + xp_tick.size * 0.5
			== Vector2(296, 127),
		[badge.position, badge.size, xp_track.position, xp_track.size,
			main._xp_bar.position, main._xp_bar.size,
			xp_tick.position, xp_tick.size])
	check("badge centered between hp bottom and panel border",
		absf(badge.position.y
			- (main._hp_bar.position.y + main._hp_bar.size.y)
			- 4.0) < 0.001
		and absf(plate.position.y + plate.size.y
			- badge.position.y - badge.size.y - 4.0) < 0.001,
		[badge.position.y, badge.position.y + badge.size.y,
			plate.position.y + plate.size.y])
	var style := badge.get_theme_stylebox("panel") as StyleBoxFlat
	check("gold circle border",
		style != null and style.border_color == Color(0.95, 0.75, 0.3)
		and style.corner_radius_top_left == 25
		and style.border_width_left == 4,
		[style.border_color, style.corner_radius_top_left,
			style.border_width_left] if style != null else "no style")
	check("purple level number fills badge",
		label.position == badge.position and label.size == badge.size
		and label.get_theme_color("font_color") == Color(0.72, 0.35, 1.0)
		and label.get_theme_font_size("font_size") == 26,
		[label.position, label.size,
			label.get_theme_color("font_color"),
			label.get_theme_font_size("font_size")])
	# XP fill flanks the badge, never hides behind it.
	main._level = 4
	main._xp = 130
	main._update_phase(false, 0.0)
	var fill: ColorRect = main.get_meta("xp_center_fill", null)
	var fill_r: ColorRect = main.get_meta("xp_center_fill_r", null)
	check("xp segments flank 50px badge at half level",
		fill != null and fill_r != null
		and absf(fill.size.x - 71.5) < 0.5
		and absf(fill.position.x + fill.size.x - 271.0) < 0.001
		and absf(fill_r.position.x - 321.0) < 0.001
		and label.text == "4"
		and fill.position.y + fill.size.y * 0.5 == 127.0
		and fill_r.position.y + fill_r.size.y * 0.5 == 127.0,
		[fill.size, fill.position, fill_r.position, label.text] \
			if fill != null and fill_r != null else "no fill")
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
