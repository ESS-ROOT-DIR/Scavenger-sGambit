extends SceneTree
## Wukong (Micheal 2026-12-18): swing 0.15, always
## retaliates in melee range, flying serpent kick launch /
## pass-through / landing movement halved with doubled AoE
## and corridor width, FoF jump AoE doubled, melee slow
## 30% movement + attack speed stacking with kick, both
## cooldowns +1s (dash 2, FoF 2).
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func place(main: Node, body: Node3D, off: Vector3) -> void:
	body.global_position = main._player.global_position + off
	body.health_node.max_health = 200.0
	body.health_node.health = 200.0
	body.set_meta("monk_kick_slow_left", 0.0)
	body.set_meta("monk_melee_slow_left", 0.0)
	body.set_meta("stun_left", 0.0)
	# rivals[0] can be the friendly ally on team player;
	# melee correctly skips same team, so pin enemy here.
	body.health_node.team = "rival"
	if body.get("rival_name") != null and main._meta.rival_state.has(body.rival_name):
		main._meta.rival_state[body.rival_name]["disposition"] = "enemy"
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("monk")
	finish_transition(main)
	main._level = 5
	main._recompute_stats(false)
	main._apply_mobility()
	var foe: Node3D = main._rivals[0]
	var foe2: Node3D = main._rivals[1]
	for c in main._creatures:
		c.global_position = main._player.global_position + Vector3(50, 0, 50)

	# Swing 0.15: data, player clock, attacker override.
	for id in ["leather_gloves", "iron_knuckles", "mithril_knuckles"]:
		var w: Resource = load("res://data/weapons/%s.tres" % id)
		check("swing 0.15 " + id, float(w.cooldown) == 0.15, w.cooldown)
	check("swing 0.15 fists in monk hand",
		main._swing_cooldown(main._best_weapon()) == 0.15
		and main._player_attacker.effective_cooldown() == 0.15,
		[main._swing_cooldown(main._best_weapon()),
			main._player_attacker.effective_cooldown()])
	check("dash CD +1 = 2", float(main.CLASS_DASH_COOLDOWNS["monk"]) == 2.0)

	# FoF jump AoE doubled 1.8 -> 3.6, CD +1 = 2.
	place(main, foe, Vector3(3.0, 0, 0))
	place(main, foe2, Vector3(4.0, 0, 0))
	main.set_meta("monk_stomp_cooldown", 0.0)
	main._monk_uppercut()
	check("FoF hits at 3.0m (doubled AoE)",
		foe.health_node.health < 200.0, foe.health_node.health)
	check("FoF misses at 4.0m", foe2.health_node.health == 200.0)
	check("FoF CD +1 = 2",
		float(main.get_meta("monk_stomp_cooldown")) == 2.0)

	# Serpent kick launch: doubled AoE, half movement.
	place(main, foe, Vector3(4.5, 0, 0))
	place(main, foe2, Vector3(5.5, 0, 0))
	main._player._dash_cooldown = 0.0
	main._on_dash()
	check("kick launch hits+slows at 4.5m",
		foe.health_node.health < 200.0
		and float(foe.get_meta("monk_kick_slow_left")) > 0.0,
		[foe.health_node.health, foe.get_meta("monk_kick_slow_left")])
	check("kick launch misses at 5.5m",
		foe2.health_node.health == 200.0
		and float(foe2.get_meta("monk_kick_slow_left")) == 0.0)

	# Fly-through corridor: same width as AoE diameter,
	# slow only, no damage, swept segment.
	place(main, foe, Vector3(0, 0, 4.9))
	place(main, foe2, Vector3(0, 0, 5.5))
	var p: Vector3 = main._player.global_position
	main._monk_kick_corridor(p + Vector3(-6, 0, 0), p + Vector3(6, 0, 0))
	check("kick pass-through slows inside corridor width",
		float(foe.get_meta("monk_kick_slow_left")) > 0.0
		and foe.health_node.health == 200.0)
	check("kick pass-through misses outside corridor",
		float(foe2.get_meta("monk_kick_slow_left")) == 0.0)

	# Landing: doubled AoE damage + slow.
	place(main, foe, Vector3(4.5, 0, 0))
	main.set_meta("monk_kick_from", main._player.global_position)
	main.set_meta("monk_dash_landing", 0.01)
	main._tick_monk_landing(0.02)
	check("kick landing hits+slows at 4.5m",
		foe.health_node.health < 200.0
		and float(foe.get_meta("monk_kick_slow_left")) > 0.0)

	# Melee slow trigger: weapon swing yes, chain AoE no.
	place(main, foe, Vector3(1.5, 0, 0))
	var gloves: Resource = load("res://data/weapons/leather_gloves.tres")
	main._on_body_damaged(5.0, {"from": main._player,
		"mode": "melee", "weapon": gloves}, foe)
	check("melee damage applies 30% slow",
		float(foe.get_meta("monk_melee_slow_left")) > 0.0)
	foe.set_meta("monk_melee_slow_left", 0.0)
	main._on_body_damaged(5.0, {"from": main._player,
		"mode": "melee", "chain": true}, foe)
	check("chain AoE does not apply melee slow",
		float(foe.get_meta("monk_melee_slow_left")) == 0.0)

	# Stacking: movement 0.5 x 0.7, attack cooldown /0.7.
	foe.set_meta("monk_kick_slow_left", 2.0)
	foe.set_meta("monk_melee_slow_left", 2.0)
	foe.velocity = Vector3(10, 0, 0)
	foe.attacker.attacking_left = 0.0
	main._tick_creatures(0.01)
	# Motor target-speed fold (round 27) plus slow cap:
	# slow_mult is the movement truth, velocity caps
	# in motor physics, never per-frame multiply.
	check("slows stack movement x0.35",
		absf(foe.slow_mult - 0.35) < 0.01, foe.slow_mult)
	check("melee slow attack speed -30%",
		absf(foe.attacker.cooldown_mult - 1.0 / 0.7) < 0.001,
		foe.attacker.cooldown_mult)
	foe.set_meta("monk_melee_slow_left", 0.001)
	main._tick_creatures(0.01)
	main._tick_creatures(0.01)
	check("attack slow expires clean",
		foe.attacker.cooldown_mult == 1.0, foe.attacker.cooldown_mult)

	# Always retaliates in melee range: behind him, mid
	# swing-cooldown, still answers. Far control: no answer.
	place(main, foe, Vector3(0, 0, 1.5))
	main._cam_yaw = 0.0
	main._player_attacker._wait = 5.0
	if foe.brain: foe.brain.enabled = false
	for i in 10:
		await physics_frame
	place(main, foe, Vector3(0, 0, 1.5))
	foe.velocity = Vector3.ZERO
	main._player.set_physics_process(false)
	foe.set_physics_process(false)
	main._on_body_damaged(5.0, {"from": foe, "mode": "melee"},
		main._player)
	for i in 30:
		await physics_frame
	check("retaliates behind, in range, mid-cooldown",
		foe.health_node.health < 200.0, foe.health_node.health)
	check("retaliation swing applies melee slow",
		float(foe.get_meta("monk_melee_slow_left")) > 0.0)
	place(main, foe2, Vector3(0, 0, 10.0))
	if foe2.brain: foe2.brain.enabled = false
	foe2.set_physics_process(false)
	for i in 10:
		await physics_frame
	place(main, foe2, Vector3(0, 0, 10.0))
	main._on_body_damaged(5.0, {"from": foe2, "mode": "melee"},
		main._player)
	for i in 30:
		await physics_frame
	check("no retaliation out of melee range",
		foe2.health_node.health == 200.0, foe2.health_node.health)

	# Wukong dash/jump icons distinct, neither skill medallion.
	var touch: Control = load("res://game/touch_controls.gd").new()
	touch.skill_class = "monk"
	touch.dash_class_unlocked = true
	touch.jump_class_unlocked = true
	var dash_icon: Texture2D = touch.icon_for("dash")
	var jump_icon: Texture2D = touch.icon_for("jump")
	check("wukong dash/jump icons distinct",
		dash_icon != jump_icon
		and dash_icon.resource_path.ends_with("dash_monk.png")
		and jump_icon.resource_path.ends_with("jump_monk.png"),
		[dash_icon.resource_path, jump_icon.resource_path])
	for icon in [dash_icon, jump_icon]:
		var img: Image = icon.get_image()
		check("icon 512 transparent corner " + icon.resource_path.get_file(),
			img.get_width() == 512 and img.get_pixel(0, 0).a == 0.0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
