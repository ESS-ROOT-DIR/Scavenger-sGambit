extends SceneTree
## Round fifty-eight (Micheal 2026-12-20 12:04 EST):
## "counts good, can't see any seed type icon,
## though." In-hand seed count showed in the plots
## but its icon did not read on the phone. The chip
## must carry a real texture at a readable size on
## a backing plate, clear of the top edge, above
## the water can. Count stays (positive control).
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
	farm.player.position = Vector3(21, 1, -8)
	farm.hand_seed = "herb"
	farm.meta.seed_stock["herb"] = 12
	farm._refresh_hud()
	await process_frame
	await process_frame
	var chip: Control = farm.hud_seed_chips["herb"]
	var icon: TextureRect = chip.find_child(
		"Icon", true, false)
	var amount: Label = chip.find_child(
		"Amount", true, false)
	check("seed row visible in fence",
		farm.hud_seed_row.visible)
	check("count still shows", amount != null
		and amount.text == "×12",
		amount.text if amount else "missing")
	check("icon texture loaded", icon != null
		and icon.texture != null)
	check("icon texture has pixels", icon != null
		and icon.texture != null
		and icon.texture.get_width() >= 128
		and icon.texture.get_height() >= 128,
		icon.texture.get_size() if icon != null
			and icon.texture != null else "none")
	check("icon readable size on screen",
		icon != null and icon.size.x >= 52.0
		and icon.size.y >= 52.0,
		icon.size if icon else "missing")
	check("icon fully opaque", icon != null
		and icon.modulate.a >= 0.99
		and chip.modulate.a >= 0.99,
		[icon.modulate, chip.modulate] if icon
			else "missing")
	check("chip has backing plate",
		chip is PanelContainer)
	check("chip clear of top edge",
		chip.get_global_rect().position.y >= 6.0,
		chip.get_global_rect())
	check("chip above water can bar",
		chip.get_global_rect().end.y
			<= farm.hud_water.get_global_rect().position.y
				+ 1.0,
		[chip.get_global_rect(),
			farm.hud_water.get_global_rect()])
	# Every seed type carries a loadable texture, so
	# switching hand seed can never blank the icon.
	var all_textured := true
	for kind in farm.hud_seed_chips:
		var other: TextureRect = \
			farm.hud_seed_chips[kind].find_child(
				"Icon", true, false)
		if other == null or other.texture == null:
			all_textured = false
	check("all six seed icons textured", all_textured)
	# Fallback loader: a raw PNG path resolves to a
	# texture even without the import cache, so a
	# stale phone import cannot blank the icon.
	check("icon fallback loader exists",
		farm.has_method("_icon_texture"))
	if farm.has_method("_icon_texture"):
		var tex: Texture2D = farm._icon_texture(
			"res://assets/icons/seed_herb.png")
		check("fallback loader returns texture",
			tex != null and tex.get_width() >= 128)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
