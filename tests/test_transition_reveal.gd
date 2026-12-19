extends SceneTree
## Transition reveal pin (Micheal 2026-12-18): loading holds at
## base HP 100 behind the loading panel/cover, HUD/minimap/player
## hidden (world itself warms behind the opaque cover since the
## Act 2 lag hunt, so reveal does not compile every material in
## one frame; the player still sees only the cover), no countdown
## numbers, no click beep, act music not
## started, control inert. The tick HP changes to class HP is the
## tick music starts, scene shows, and control hands over.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Fresh launch is already behind the cover at base HP.
	check("launch base HP 100", main._max_health == 100.0 and main._health == 100.0
		and main._player_health.max_health == 100.0,
		[main._max_health, main._health])
	check("launch not revealed", not main._revealed and main._pending_class_hp)
	check("launch loading cover and panel", main._loading_overlay.visible
		and main._panel.visible and main._panel_id == "loading")
	check("launch music not started", not main._act_music_started)
	main._process(0.016)
	# World warms behind the opaque cover (lag hunt); every
	# player-facing match surface stays hidden until reveal.
	check("launch match hidden", main._loading_overlay.visible
		and not main._hud.visible
		and not main._minimap.visible and not main._player.visible
		and not main._hotbar.visible and not main._touch.visible)
	check("launch countdown hidden", not main._countdown_label.visible)

	# Deterministic class: Vulcan, HP con -35 from base.
	main._reset_run(false)
	main._act_music_started = false
	if main._audio: main._audio.stop()
	main._start_run("bomber")
	check("vulcan loading HP still 100", main._max_health == 100.0
		and main._player_health.health == 100.0, main._max_health)
	main._process(0.016)
	check("vulcan loading panel inert visible", main._panel.visible
		and main._panel_id == "loading" and main._loading_overlay.visible
		and main._world.visible and not main._minimap.visible
		and not main._hud.visible and not main._player.visible)
	check("vulcan control inert", main._player.move_input == Vector2.ZERO)
	main._attack_cooldown = 0.0
	main._try_attack()
	check("attack refused before reveal", main._attack_cooldown == 0.0)
	# Mid-build: still covered, HP unmoved, clock unmoved, no music.
	for i in 30: main._tick_act_transition(0.04)
	main.elapsed = 12.0 # after build_act zeroed it; tick must not move it
	for i in 30: main._tick_act_transition(0.04)
	check("mid-build still base HP", main._max_health == 100.0 and not main._revealed)
	check("mid-build clock frozen", main.elapsed == 12.0, main.elapsed)
	check("mid-build no countdown no music", not main._countdown_label.visible
		and not main._act_music_started and main._loading_overlay.visible)
	# Run to zero: reveal tick flips everything together.
	for i in 400:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	check("reveal happened", main._revealed and main._transition_stage == -1)
	check("reveal HP is class HP", main._max_health != 100.0
		and main._health == main._max_health
		and main._player_health.max_health == main._max_health
		and not main._pending_class_hp, main._max_health)
	var hp_label: Label = main.get_meta("hp_label", null)
	check("reveal HP label class HP", hp_label != null
		and hp_label.text.begins_with("%d / %d" % [int(main._max_health), int(main._max_health)]),
		hp_label.text if hp_label else "none")
	check("reveal music started", main._act_music_started)
	check("reveal cover panel countdown gone", not main._loading_overlay.visible
		and not main._panel.visible and not main._countdown_label.visible)
	check("reveal clock at zero", main.elapsed == 0.0, main.elapsed)
	main._process(0.016)
	check("reveal scene shown", main._world.visible and main._hud.visible
		and main._minimap.visible and main._player.visible
		and main._hotbar.visible and main._touch.visible)
	# Control handed over: stick moves, attack fires (positive control).
	main._touch.stick = Vector2(0, -1)
	main._process(0.016)
	check("reveal control moves", main._player.move_input.length() > 0.5,
		main._player.move_input)
	main._touch.stick = Vector2.ZERO
	main._attack_cooldown = 0.0
	main._try_attack()
	check("attack works after reveal", main._attack_cooldown > 0.0)

	# Between acts: same cover, HP does not reset to 100 or full.
	var class_hp: float = main._max_health
	main._player_health.health = class_hp * 0.5
	main._health = main._player_health.health
	main._begin_act_transition(1)
	main._process(0.016)
	check("act2 loading covered HP kept", not main._revealed
		and main._loading_overlay.visible and main._panel.visible
		and main._world.visible and not main._minimap.visible
		and not main._hud.visible and not main._player.visible
		and main._max_health == class_hp, main._max_health)
	for i in 400:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	check("act2 reveal HP unchanged", main._revealed
		and main._max_health == class_hp
		and main._health == class_hp * 0.5, [main._max_health, main._health])
	check("act2 music still started", main._act_music_started)

	# No transition beep: start/transition paths play no click/beep.
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	var start_seg := src.substr(src.find("func _start_run"), 2600)
	check("no click beep on start", not start_seg.contains("play(\"click\")"))
	var tick_seg := src.substr(src.find("func _tick_act_transition"), 2200)
	check("no beep in transition tick", not tick_seg.contains("_beep"))
	print("FAILURES ", failures)
	quit(1 if failures else 0)
