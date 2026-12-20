extends SceneTree
## Round fifty-nine (Micheal 2026-12-20 12:56 EST,
## Godot Spike): "that was it, perfect! same love
## for baits next?" Seed chip pinned perfect,
## untouched. Bait gets the same: sexy painted
## icon per bait type, no name, icon + amount
## only for the selected bait, gold-trim plate,
## raw-PNG fallback, pier context only.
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
	# Stand on the pier: bait context pops.
	var pier: Dictionary = farm.layout.get("pier", {})
	var landing: Vector2 = pier.get("landing", Vector2.ZERO)
	var dir: Vector2 = pier.get("dir", Vector2(-1, 0))
	var spot: Vector2 = landing + dir * 2.0
	farm.player.position = Vector3(spot.x, 1, spot.y)
	farm.meta.selected_bait = "glow_grub"
	farm.pond.bait_stock.stock["glow_grub"] = 7
	farm.pond.bait_stock.stock["worm"] = 3
	farm._refresh_hud()
	await process_frame
	await process_frame
	check("bait row exists", farm.get("hud_bait_row") != null)
	if farm.get("hud_bait_row") == null:
		print("failures: ", failures)
		quit(1)
		return
	check("bait row visible on pier",
		farm.hud_bait_row.visible)
	var chip: Control = farm.hud_bait_chips["glow_grub"]
	var icon: TextureRect = chip.find_child(
		"Icon", true, false)
	var amount: Label = chip.find_child(
		"Amount", true, false)
	check("selected bait chip visible", chip.visible)
	check("amount shows, no name",
		amount != null and amount.text == "×7",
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
	check("chip has gold-trim backing plate",
		chip is PanelContainer)
	check("chip clear of top edge",
		chip.get_global_rect().position.y >= 6.0,
		chip.get_global_rect())
	# Only the selected bait shows, never every type.
	var shown := 0
	for kind in farm.hud_bait_chips:
		if farm.hud_bait_chips[kind].visible:
			shown += 1
	check("only selected bait chip shows", shown == 1,
		shown)
	# Every bait type carries a loadable texture, so
	# switching selected bait can never blank it.
	var all_textured := true
	for kind in farm.hud_bait_chips:
		var other: TextureRect = \
			farm.hud_bait_chips[kind].find_child(
				"Icon", true, false)
		if other == null or other.texture == null:
			all_textured = false
	check("all four bait icons textured", all_textured)
	check("four bait types", farm.hud_bait_chips.size() == 4,
		farm.hud_bait_chips.keys())
	# Raw-PNG fallback resolves a bait icon even
	# without the import cache (round58 law).
	var tex: Texture2D = farm._icon_texture(
		"res://assets/icons/bait_koi_lure.png")
	check("fallback loader returns bait texture",
		tex != null and tex.get_width() >= 128)
	# Off the pier the bait row hides again.
	farm.player.position = Vector3(0, 1, 20)
	farm._refresh_hud()
	await process_frame
	check("bait row hidden off pier",
		not farm.hud_bait_row.visible)
	# Seed chip untouched positive control: still
	# textured on its plate in the fence.
	farm.player.position = Vector3(21, 1, -8)
	farm.hand_seed = "herb"
	farm.meta.seed_stock["herb"] = 12
	farm._refresh_hud()
	await process_frame
	var seed_icon: TextureRect = \
		farm.hud_seed_chips["herb"].find_child(
			"Icon", true, false)
	check("seed chip still perfect",
		farm.hud_seed_row.visible
		and seed_icon != null
		and seed_icon.texture != null)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
