extends SceneTree
## Round eighty-four (Micheal 2026-12-21):
## Artemis bouncing Act 2, map flatter boring,
## carryover between matches audit.
## Artemis mechanism: rival trap/scatter added
## full 3D normalized velocity away from the foe,
## so a foe downhill launched her upward and a
## foe uphill slammed her down, every kit fire.
const RivalAbilities := preload(
	"res://addons/rival_class_abilities/rival_class_abilities.gd")
const Heightmap := preload(
	"res://addons/heightmap/heightmap.gd")
const NemesisToolkit := preload(
	"res://addons/nemesis_toolkit/nemesis_toolkit.gd")
var failures := 0
func check(n: String, ok: bool,
		d: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + n
		+ ("" if ok else " " + str(d)))
	if not ok: failures += 1
func _rival(main: Node, arch: String) -> Node:
	for r in main._rivals:
		if r.class_id == arch:
			return r
	return null
func _init() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 3
	main.run_seed = 4242
	main._reset_run(false)
	main._transition_stage = -1
	main.build_act(1) # Act 2, as reported
	main._started = true
	main._panel.visible = false
	main._panel_id = ""
	main._revealed = false
	main._reveal_act()
	paused = false
	# Deterministic foes: save-state disposition and
	# creature scatter must not pick the nearest.
	var hooks: Dictionary = \
		main._rival_kit_hooks().duplicate()
	hooks["foe_candidates"] = func(_r: Node) -> Array:
		return [main._player]
	hooks["disposition"] = func(_r: Node) -> String:
		return "enemy"
	# Artemis trap: foe downhill, no launch.
	var archer: Node = _rival(main, "archer")
	archer.set_meta("level", 1)
	archer.global_position = Vector3(40, 10, 40)
	archer.velocity = Vector3.ZERO
	main._player.global_position = Vector3(43, 8, 40)
	main._player.velocity = Vector3.ZERO
	RivalAbilities.fire(archer, "archer",
		hooks)
	check("artemis trap no vertical launch",
		absf(archer.velocity.y) < 0.01
		and Vector2(archer.velocity.x,
			archer.velocity.z).length() > 5.0,
		archer.velocity)
	# Artemis scatter: foe uphill, no slam down.
	archer.set_meta("level", 3)
	archer.global_position = Vector3(40, 8, 40)
	archer.velocity = Vector3.ZERO
	main._player.global_position = Vector3(45, 11, 40)
	RivalAbilities.fire(archer, "archer",
		hooks)
	check("artemis scatter no vertical slam",
		absf(archer.velocity.y) < 0.01
		and Vector2(archer.velocity.x,
			archer.velocity.z).length() > 5.0,
		archer.velocity)
	# Healer knockback twin: foe downhill of her
	# must not be launched upward either.
	var healer: Node = _rival(main, "healer")
	healer.set_meta("level", 3)
	healer.global_position = Vector3(40, 10, 40)
	healer.velocity = Vector3.ZERO
	main._player.global_position = Vector3(43, 8, 40)
	main._player.velocity = Vector3.ZERO
	RivalAbilities.fire(healer, "healer",
		hooks)
	check("healer knockback horizontal only",
		absf(main._player.velocity.y) < 0.01
		and Vector2(main._player.velocity.x,
			main._player.velocity.z).length() > 5.0,
		main._player.velocity)
	# Relief: height spread floors per act, vy
	# flips stay under the round-64 bounce caps.
	var std_floors := [0.90, 1.55, 1.70, 1.30, 1.15]
	var flip_caps := [4, 6, 12, 6, 6]
	for act in 5:
		var profile: Array = \
			NemesisToolkit.terrain_profile(act)
		var biome: String = ["meadow", "forest",
			"desert", "snow", "meadow"][act]
		var t = Heightmap.new(99991, 120.0, biome)
		t.set_shaping(profile[0], profile[1], 4)
		t.set_features(profile[2], profile[3],
			profile[4], profile[5])
		var hs: Array = []
		for ix in range(-55, 56, 2):
			for iz in range(-55, 56, 2):
				hs.append(t.height_at(ix, iz))
		var mean := 0.0
		for h in hs: mean += h
		mean /= hs.size()
		var var_sum := 0.0
		for h in hs:
			var_sum += (h - mean) * (h - mean)
		var std := sqrt(var_sum / hs.size())
		var flips := 0
		for dir_i in 8:
			var ang := TAU * dir_i / 8.0 + 0.4
			var dir := Vector2(cos(ang), sin(ang))
			var prev_h := 0.0
			var prev_vy := 0.0
			for i in 600:
				var p := -dir * 45.0 \
					+ dir * (6.0 * i / 60.0)
				var h: float = t.height_at(p.x, p.y)
				if i > 0:
					var vy := (h - prev_h) * 60.0
					if (prev_vy > 1.0 and vy < -1.0) \
							or (prev_vy < -1.0
							and vy > 1.0):
						flips += 1
					prev_vy = vy
				prev_h = h
		check("act %d relief without bounce" % (act + 1),
			std >= std_floors[act]
			and flips <= flip_caps[act]
			and t.has_walkable_path(2.0),
			[std, flips])
	# Carryover: dirty every run-scoped seam, reset,
	# nothing walks into the next match free.
	main._bag.add(main._items["mithril"], 7)
	main._level = 10
	main._xp = 999
	main._weapon_tiers["iron_sword"] = 3
	main._armor_affix = {"id": "dirty"}
	main._meat_hot_left = 9.0
	main._auto_timers = {"nova": 0.1,
		"volley": 0.1, "bigshot": 0.1}
	main._healer_grace = 5
	main._artemis_rabbit_stacks = 4
	main._player_health.overheal = 40.0
	main._player_health.grant_bubble(30.0, "wisp")
	main._reset_run(false)
	check("reset clears bag level gear",
		main._bag.count("mithril") == 0
		and main._level == main._start_level()
		and main._xp == 0
		and main._weapon_tiers.is_empty()
		and main._armor_affix.is_empty(),
		[main._bag.count("mithril"), main._level,
			main._weapon_tiers])
	check("reset clears timers stacks bubbles",
		main._meat_hot_left == 0.0
		and float(main._auto_timers["nova"]) >= 12.0
		and main._healer_grace == 0
		and main._artemis_rabbit_stacks == 0
		and main._player_health.overheal == 0.0
		and main._player_health.shield == 0.0,
		[main._meat_hot_left, main._auto_timers,
			main._healer_grace,
			main._artemis_rabbit_stacks,
			main._player_health.overheal,
			main._player_health.shield])
	main.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
