extends SceneTree
## Atlas L10 Bulwark (Micheal 2026-12-19, hit level ten,
## no bubble seen): Bulwark is his OWN 50 HP bubble
## passive, refills after 10s clean. Heroic Leap gives
## the ally the 20 bubble, not himself. No early self
## bubble before L10; rival Atlas L10 parity; Artemis
## L10 zero and Merlin inherent bubble positive controls.
const AutoLevels := preload("res://game/auto_levels.gd")
const RivalGlue := preload(
	"res://addons/rival_glue_toolkit/rival_glue_toolkit.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)

func _init() -> void:
	# Pure table: L10 is own shield 50, nothing before.
	check("bulwark own shield 50 at level 10 only",
		AutoLevels.effect("shield", 9, "shield") == 0.0
		and AutoLevels.effect("shield", 10, "shield") == 50.0
		and AutoLevels.boost("shield", 10)
			== "Bulwark: 50 HP bubble, refills 10s clean")
	check("artemis level10 no shield merlin control",
		AutoLevels.effect("archer", 10, "shield") == 0.0
		and AutoLevels.base_bubble("mage") == 20.0
		and AutoLevels.base_bubble("shield") == 0.0)
	# Rival parity: Iris L10 stat block carries the 50.
	var iris10 := RivalGlue.stat_block(140.0, 1.0, 1.0,
		AutoLevels.totals("shield", 10),
		AutoLevels.totals("shield", 10), 0.05, {})
	var iris9 := RivalGlue.stat_block(140.0, 1.0, 1.0,
		AutoLevels.totals("shield", 9),
		AutoLevels.totals("shield", 9), 0.05, {})
	check("rival atlas bulwark parity",
		float(iris10["shield"]) == 50.0
		and float(iris9["shield"]) == 0.0,
		[iris9["shield"], iris10["shield"]])

	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.kept_relics_by_class = {}
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	# Level 9: no bubble yet. Level up to 10 the real
	# way, through XP, and the bubble lands at once.
	main._level = 9
	main._xp = 0
	main._recompute_stats(true)
	check("atlas level9 no bubble",
		main._player_health.shield == 0.0
		and main._player_health.shield_max == 0.0,
		[main._player_health.shield,
			main._player_health.shield_max])
	main._collect_xp(main._player_xp_per_level() * 9)
	check("atlas level10 bulwark bubble lands",
		main._level == 10
		and main._player_health.shield == 50.0
		and main._player_health.shield_max == 50.0,
		[main._level, main._player_health.shield,
			main._player_health.shield_max])
	check("bulwark refill delay 10s clean",
		main._player_health.bubble_pool_delay("bulwark") == 10.0,
		main._player_health.bubble_pool_delay("bulwark"))
	# Bubble soaks first, health untouched, then refills
	# only after 10s clean.
	var hp_before: float = main._player_health.health
	main._player_health.take_hit({"damage": 30.0,
		"kind": "blunt", "mode": "melee", "team": "enemy",
		"from": null})
	check("bulwark soaks before health",
		main._player_health.shield < 50.0
		and main._player_health.health == hp_before,
		[main._player_health.shield,
			main._player_health.health, hp_before])
	var soaked: float = main._player_health.shield
	main._player_health._physics_process(9.0)
	check("no refill before 10s clean",
		main._player_health.shield == soaked,
		[soaked, main._player_health.shield])
	main._player_health._physics_process(30.0)
	check("bulwark refills to 50 after clean",
		main._player_health.shield == 50.0,
		main._player_health.shield)
	# Recompute never stacks a second Bulwark.
	main._recompute_stats(false)
	check("recompute never stacks bulwark",
		main._player_health.shield == 50.0
		and main._player_health.shield_max == 50.0,
		[main._player_health.shield,
			main._player_health.shield_max])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
