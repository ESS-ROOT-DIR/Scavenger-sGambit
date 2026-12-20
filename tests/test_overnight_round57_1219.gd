extends SceneTree
## Round fifty-seven (Micheal 2026-12-20 11:50 EST):
## "there's text on the cast bar. sexy! eyes on!"
## No text on the fishing cast bar; zones, gold blue
## border, perfect line, marker stay. Quality word
## after the press is unchanged (positive control).
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15:
		await process_frame
	var bar: Control = farm.cast_bar
	check("cast bar exists 600x64",
		bar != null and bar.size == Vector2(600, 64),
		bar.size if bar else "missing")
	var labels: Array = []
	if bar:
		for child in bar.get_children():
			if child is Label:
				labels.append(child.text)
	check("no text label on cast bar",
		labels.is_empty(), labels)
	for node_name in ["CastGoldBorder", "CastBlueBorder",
			"CastGoodZone", "CastGreatZone",
			"CastPerfectLine"]:
		check(node_name + " still on bar",
			bar != null
			and bar.get_node_or_null(node_name) != null)
	check("marker still on bar",
		bar != null and farm.cast_marker != null
		and farm.cast_marker.get_parent() == bar)
	var word: Label = farm.cast_word
	check("quality word kept, hidden until press",
		word != null and not word.visible
		and word.get_parent() != bar,
		word.text if word else "missing")
	# 11:52: farm icons up top, only the icon and
	# number for what is actually in hand in plots.
	farm.player.position = Vector3(21, 1, -8)
	farm.hand_seed = "herb"
	farm._refresh_hud()
	await process_frame
	var visible_chips: Array = []
	for kind in farm.hud_seed_chips:
		if farm.hud_seed_chips[kind].visible:
			visible_chips.append(kind)
	check("seed row visible in fence",
		farm.hud_seed_row.visible)
	check("only in-hand seed chip shows",
		visible_chips == ["herb"], visible_chips)
	farm.hand_seed = "gold_wheat"
	farm._refresh_hud()
	await process_frame
	visible_chips.clear()
	for kind in farm.hud_seed_chips:
		if farm.hud_seed_chips[kind].visible:
			visible_chips.append(kind)
	check("switching hand seed swaps chip",
		visible_chips == ["gold_wheat"], visible_chips)
	farm.player.position = Vector3(0, 1, 8)
	farm._refresh_hud()
	await process_frame
	check("seed row hidden outside fence",
		not farm.hud_seed_row.visible)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
