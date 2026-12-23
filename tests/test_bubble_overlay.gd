extends SceneTree
## Bubble HP overlay (Micheal 2026-12-18): every shield,
## Hyperion flash included, grows from the right edge of
## the HP bar toward the left as an icy overlay. Player
## unit frame, rival bar, creature bar, same law.
## Run: godot --headless -s tests/test_bubble_overlay.gd
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Player unit frame.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._started = true
	main._revealed = true
	main._run_over = false
	main._max_health = 100.0
	main._health = 72.0
	main._player_health.max_health = 100.0
	main._player_health.health = 72.0
	main._player_health.shield = 0.0
	main._player_health.overheal = 0.0
	main._update_phase(true, 0.0)
	var overlay: Panel = main.get_meta("shield_overlay", null)
	var gloss: ColorRect = main.get_meta("shield_overlay_gloss", null)
	var label: Label = main.get_meta("hp_label", null)
	check("player overlay exists, hidden at zero bubble",
		overlay != null and gloss != null and not overlay.visible
		and label.text == "72 / 100",
		[overlay, label.text] if overlay != null else "none")
	# Hyperion flash bubble: 20% of max, no regen, no cap.
	main._player_health.add_bubble_no_regen(20.0)
	main._update_phase(true, 0.0)
	check("flash bubble grows right to left, right edge pinned",
		overlay.visible
		and absf(overlay.size.x - 66.4) < 0.01
		and absf(overlay.position.x + overlay.size.x - 462.0) < 0.001
		and absf(overlay.position.y - 66.0) < 0.001
		and overlay.size.y == 32.0
		and gloss.visible and label.text == "72 / 100  +20",
		[overlay.position, overlay.size, label.text])
	var style := overlay.get_theme_stylebox("panel") as StyleBoxFlat
	check("overlay is saturated cyan with bright edge",
		style != null and style.bg_color == Color(0.08, 0.66, 1.0, 0.84)
		and style.border_color.a > 0.9
		and style.border_width_left >= 3,
		style.bg_color if style != null else "no style")
	# Bigger bubble: left edge moves left, right edge stays.
	main._player_health.add_bubble_no_regen(30.0)
	main._update_phase(true, 0.0)
	check("growth extends left only",
		absf(overlay.size.x - 166.0) < 0.01
		and absf(overlay.position.x + overlay.size.x - 462.0) < 0.001,
		[overlay.position, overlay.size])
	# Round37 cap: total bubble half max HP, overlay half width.
	main._player_health.max_health = 100.0
	main._player_health.add_bubble_no_regen(200.0)
	main._update_phase(true, 0.0)
	check("bubble cap half width",
		absf(overlay.size.x - 166.0) < 0.001
		and absf(overlay.position.x + overlay.size.x - 462.0) < 0.001,
		[overlay.position, overlay.size, style.bg_color])
	# Tiny bubble still visible; overheal counts as bubble.
	main._player_health.shield = 0.0
	main._player_health.overheal = 1.0
	main._update_phase(true, 0.0)
	check("tiny overheal bubble shows minimum sliver",
		overlay.visible and absf(overlay.size.x - 6.0) < 0.001
		and absf(overlay.position.x + overlay.size.x - 462.0) < 0.001,
		[overlay.position, overlay.size])
	main._player_health.overheal = 0.0
	main._update_phase(true, 0.0)
	check("bubble gone hides overlay and label suffix",
		not overlay.visible and not gloss.visible
		and label.text == "72 / 100", label.text)
	main.queue_free()
	await process_frame

	# Rival overhead bar, camera at -Z: screen right is
	# world -X, so the anchored right edge sits at x -0.48.
	var cam := Camera3D.new()
	root.add_child(cam)
	var rival: Node = load("res://game/rival.gd").new()
	rival.setup("Sol", Color(0.9, 0.8, 0.4), "starfall", 0)
	root.add_child(rival)
	await process_frame
	cam.position = Vector3(0, 2.15, -6)
	cam.look_at(Vector3(0, 2.15, 0))
	cam.current = true
	rival.set_physics_process(false)
	rival.brain.enabled = false
	rival.global_position = Vector3.ZERO
	rival.health_node.max_health = 100.0
	rival.health = 80.0
	rival.health_node.shield = 0.0
	rival.refresh_label()
	var r_shield: MeshInstance3D = rival._hp_shield
	check("rival overlay hidden at zero bubble",
		r_shield != null and not r_shield.visible)
	rival.health_node.add_bubble_no_regen(25.0)
	rival.refresh_label()
	var r_w := (r_shield.mesh as BoxMesh).size.x
	check("rival overlay right-anchored, grows left",
		r_shield.visible and absf(r_w - 0.24) < 0.001
		and absf(r_shield.global_position.x - r_w * 0.5 + 0.48) < 0.001
		and absf(r_shield.global_position.y - 2.15) < 0.001,
		[r_shield.global_position, r_w])
	# Camera flips: anchor follows to the new screen right.
	cam.position = Vector3(0, 2.15, 6)
	cam.look_at(Vector3(0, 2.15, 0))
	rival.refresh_label()
	check("rival overlay anchor follows camera",
		absf(r_shield.global_position.x + r_w * 0.5 - 0.48) < 0.001,
		r_shield.global_position)
	rival.health = 0.0
	rival.refresh_label()
	check("death hides rival overlay", not r_shield.visible)

	# Creature bar, same law.
	var creature: Node = load("res://game/creature.gd").new()
	creature.setup("beast")
	root.add_child(creature)
	await process_frame
	creature.set_physics_process(false)
	creature.global_position = Vector3.ZERO
	creature.health_node.add_bubble_no_regen(
		creature.max_health * 0.5)
	creature.refresh_label()
	var c_shield: MeshInstance3D = creature._hp_shield
	var c_w := (c_shield.mesh as BoxMesh).size.x
	check("creature overlay half bar, right-anchored",
		c_shield.visible and absf(c_w - 0.48) < 0.001
		and absf(c_shield.global_position.x + c_w * 0.5 - 0.48) < 0.001,
		[c_shield.global_position, c_w])
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
