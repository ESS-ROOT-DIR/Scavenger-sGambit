extends SceneTree
## Relic pick active + bag + next act, bounded lag growth, loading timer.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._meta.drafted_relics = []
	main._meta.kept_relics_by_class = {}
	main._start_run("shield")
	check("loading timer on artwork", main._loading_timer_label != null and main._loading_timer_label.text == "5" and main._loading_overlay.visible)
	var timer_label: Label = main._loading_timer_label
	check("loading timer 96px dead center", timer_label.get_theme_font_size("font_size") == 96 and timer_label.anchor_left == 0.5 and timer_label.anchor_right == 0.5 and timer_label.anchor_top == 0.5 and timer_label.anchor_bottom == 0.5 and timer_label.offset_left == -timer_label.offset_right and timer_label.offset_top == -timer_label.offset_bottom and timer_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and timer_label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER, [timer_label.get_theme_font_size("font_size"), timer_label.anchor_left, timer_label.anchor_top, timer_label.offset_left, timer_label.offset_top])
	for i in 45: main._tick_act_transition(0.04)
	check("loading timer counts down", main._loading_timer_label.text in ["4", "3"], main._loading_timer_label.text)
	check("reveal pin held loading", not main._revealed and main._max_health == 100.0)
	for i in 400:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	check("reveal pin class HP", main._revealed and main._max_health == 140.0, main._max_health)
	# Bounded growth: far XP/gems/popups/bursts/rings merge or cap.
	for i in 200:
		main._gain_xp(10, main._player.global_position + Vector3(30, 0, 0))
		main._spawn_gem_drop(main._player.global_position + Vector3(30, 0, 0))
		main._popup(main._player.global_position, "9", Color.RED)
		main._burst(main._player.global_position, Color.RED, 24, 5.0)
		main._ring(main._player.global_position, Color.RED, 3.0)
	check("xp orbs bounded merged", main._xp_orbs.size() <= 64, main._xp_orbs.size())
	var xp_total := 0
	for e in main._xp_orbs: xp_total += int(e["amount"])
	check("xp amount preserved", xp_total == 2000, xp_total)
	check("gem drops bounded merged", main._gem_drops.size() <= 24, main._gem_drops.size())
	var gem_total := 0
	for e in main._gem_drops: gem_total += int(e.get("amount", 1))
	check("gem amount preserved", gem_total == 200, gem_total)
	check("popups bounded", main._popups.size() <= 48, main._popups.size())
	var vfx_stats: Dictionary = main._ensure_vfx_pool().stats()
	check("burst pool bounded", int(vfx_stats["live_burst"]) <= 12, vfx_stats)
	check("rings bounded", int(vfx_stats["live_ring"]) <= 16, vfx_stats)
	for i in 20: main._spawn_summon(main._player.global_position)
	var summons := 0
	for c in main._creatures:
		if bool(c.get_meta("summoned", false)): summons += 1
	check("summons bounded", summons <= 6, summons)
	# Portal relic: auto-granted, recorded, bag title, next act.
	check("relic inactive before", main._owned_relic_titles().is_empty())
	main.act = 0
	main._act_cleared = false
	main._portal_open = true
	main._player.global_position = Vector3(0, main._player.global_position.y, 0)
	main._tick_run_loop(0.016)
	check("relic double options screen", main._panel_id == "relic" and main._relic_options.size() == 2)
	main._relic_reveal.tick(10.0)
	main._choose_relic_option(0)
	check("relic ok granted run only", main._owned_relic_ids().size() == 1 and main._owned_relic_ids()[0] not in main._meta.drafted_relics, main._owned_relic_ids())
	check("relic bag title", main._owned_relic_titles().size() == 1 and main._owned_relic_lines().size() == 1, main._owned_relic_lines())
	check("loading artwork gold timer", main._loading_overlay.visible and main._loading_timer_label.text == "5")
	for i in 400:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	check("relic persists next act", main.act == 1 and main._skill_tree.is_unlocked(main._owned_relic_ids()[0]), [main.act, main._owned_relic_ids()])
	check("loading timer next act", main._loading_timer_label.text in ["1", "2", "3", "4", "5"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
