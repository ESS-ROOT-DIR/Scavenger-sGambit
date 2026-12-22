extends SceneTree
## Round seventy-three (Micheal 2026-12-21 10:37 EST):
## "his auto firecracker that's always on, has no CD
## and shouldn't block my shots. did we make his
## cracker auto all at level 10? when auto all at
## ten, same 5 sec CD. both vulcans timer bombs at
## 3 seconds."
## Audit answer: yes, Auto-Cracker auto-all at L10,
## player side every 3s; rival side missing. Now:
## auto-all interval 5s both Vulcans, volley on its
## own seam (never writes the manual swing cooldown,
## so it cannot block shots), timer bombs (big bomb
## ability + death bomb) fuse 3s both Vulcans. The
## rival ability bomb still fused 5s; fixed.
const Attacker := preload(
	"res://addons/combat/attacker.gd")
const AutoLevels := preload(
	"res://game/auto_levels.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var Main := load("res://game/main.gd")
	var consts: Dictionary = \
		Main.get_script_constant_map()
	check("auto-all L10 interval 5s",
		float(consts.get("AUTO_CRACKER_CD", -1.0))
			== 5.0,
		consts.get("AUTO_CRACKER_CD", "missing"))
	check("player timer bomb fuse 3s",
		float(consts.get("BIG_BOMB_FUSE", -1.0))
			== 3.0,
		consts.get("BIG_BOMB_FUSE", "missing"))
	var RivalAbilities := load(
		"res://addons/rival_class_abilities/rival_class_abilities.gd")
	var rconsts: Dictionary = \
		RivalAbilities.get_script_constant_map()
	check("rival timer bomb fuse 3s",
		float(rconsts.get("BIG_BOMB_FUSE", -1.0))
			== 3.0,
		rconsts.get("BIG_BOMB_FUSE", "missing"))
	check("auto-cracker L10 only, text 5s",
		AutoLevels.effect("bomber", 9,
			"auto_cracker") == 0.0
		and AutoLevels.effect("bomber", 10,
			"auto_cracker") == 1.0
		and AutoLevels.detail("bomber", 10).find(
			"every 5s") >= 0
		and AutoLevels.boost("bomber", 10).find(
			"Auto-Cracker 5s") >= 0,
		AutoLevels.detail("bomber", 10))
	# Manual seams: all Vulcan weapons CD3 (round 74),
	# bomb attacks 3s. The auto volley rides neither
	# cooldown, so it never blocks a manual shot.
	var atk: Node3D = Attacker.new()
	root.add_child(atk)
	var cracker: Resource = load(
		"res://data/weapons/firecracker.tres")
	var bomb: Resource = load(
		"res://data/weapons/bomb.tres")
	var rocket: Resource = load(
		"res://data/weapons/cluster_bomb.tres")
	check("manual firecracker swing cd 3s",
		is_equal_approx(
			atk.effective_cooldown(cracker), 3.0),
		atk.effective_cooldown(cracker))
	check("firecracker AoE radius one",
		float(cracker.get("splash_radius")) == 1.0,
		cracker.get("splash_radius"))
	check("damage cracker30 bomb20 rocket35",
		cracker.damage == 30 and bomb.damage == 20
		and rocket.damage == 35,
		[cracker.damage, bomb.damage,
			rocket.damage])
	check("bomb attack cds 3s",
		is_equal_approx(
			atk.effective_cooldown(bomb), 3.0)
		and is_equal_approx(
			atk.effective_cooldown(rocket), 3.0),
		[atk.effective_cooldown(bomb),
			atk.effective_cooldown(rocket)])
	# Live targeting reproduce (Micheal 10:42 EST:
	# auto cracker wasn't targeting before push).
	# Boot, bomber L10, enemy rival 10m north:
	# volley must spawn a cracker aimed at them;
	# neutral rival gets none.
	var main: Node3D = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.build_act(0)
	await process_frame
	main._start_run("bomber")
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(0)
	await process_frame
	main._started = true
	main._run_over = false
	main._level = 10
	var rival: Node3D = main._rivals[0]
	var entry: Dictionary = main._rival_entry(
		rival.rival_name)
	entry["disposition"] = "enemy"
	rival.alive = true
	main._player.global_position = Vector3(0, 5, 0)
	rival.global_position = Vector3(0, 5, -10)
	for other in main._rivals:
		if other != rival:
			other.global_position = Vector3(55, 5, 55)
			main._rival_entry(other.rival_name)[
				"disposition"] = "friend"
	main._creatures.clear()
	var before: int = main.get_child_count()
	main._auto_cracker_volley(main._player, "player", true)
	var shots: Array = []
	for i in range(before, main.get_child_count()):
		shots.append(main.get_child(i))
	check("auto cracker targets enemy rival",
		shots.size() == 1
		and shots[0]._velocity.z < -1.0
		and absf(shots[0]._velocity.x) < 1.0,
		[shots.size(),
			shots[0]._velocity if shots.size() > 0
				else "none"])
	# Below L10 always on: rabbits/rats only
	# (round 74), so enemy rivals get no shot.
	var rival2: Node3D = main._rivals[1]
	main._rival_entry(rival2.rival_name)[
		"disposition"] = "enemy"
	rival2.alive = true
	rival2.global_position = Vector3(20, 5, 0)
	before = main.get_child_count()
	main._auto_cracker_volley(main._player, "player",
		false)
	check("auto cracker below L10 prey only",
		main.get_child_count() - before == 0,
		main.get_child_count() - before)
	before = main.get_child_count()
	main._auto_cracker_volley(main._player, "player",
		true)
	check("auto cracker L10 auto-all",
		main.get_child_count() - before == 2,
		main.get_child_count() - before)
	main._rival_entry(rival2.rival_name)[
		"disposition"] = "friend"
	entry["disposition"] = "neutral"
	rival.set_meta("neutral_provoked_until", -1.0)
	before = main.get_child_count()
	main._auto_cracker_volley(main._player, "player", true)
	check("auto cracker spares neutral",
		main.get_child_count() == before,
		main.get_child_count() - before)
	# Act start clean (Micheal 10:43 EST): CDs
	# reset, DoTs/HoTs removed, HP full, swinging
	# stops, all actors.
	main._player_health.health = 10.0
	main._meat_hot_left = 8.0
	main._player._dash_cooldown = 2.0
	main._player_attacker._wait = 3.0
	main._player_attacker.attacking_left = 0.5
	main.set_meta("big_bomb_cd", 999999.0)
	rival.alive = true
	rival.health_node.health = 5.0
	rival.set_meta("kit_cd", 9.0)
	rival.set_meta("bleed_stacks", 4)
	if rival.attacker:
		rival.attacker._wait = 2.0
		rival.attacker.attacking_left = 0.4
	main._clear_act_transients()
	check("act start HP full all actors",
		main._player_health.health
			== main._player_health.max_health
		and rival.health_node.health
			== rival.health_node.max_health,
		[main._player_health.health,
			rival.health_node.health])
	check("act start CDs reset swinging stops",
		main._meat_hot_left == 0.0
		and main._player._dash_cooldown == 0.0
		and main._player_attacker._wait == 0.0
		and not main._player_attacker.is_attacking()
		and float(main.get_meta("big_bomb_cd")) == 0.0
		and float(rival.get_meta("kit_cd")) == 0.0
		and int(rival.get_meta("bleed_stacks")) == 0
		and (rival.attacker == null
			or (rival.attacker._wait == 0.0
				and not rival.attacker.is_attacking())),
		[main._meat_hot_left,
			main._player._dash_cooldown])
	# Wisp (Micheal 10:45 EST): always mends at
	# full HP, shield stacks to 20%, CD 10, no overheal.
	main._player_health.health = \
		main._player_health.max_health
	main._player_health.shield = 0.0
	main._player_health.overheal = 0.0
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	check("wisp always shield cap20 no overheal",
		absf(main._player_health.shield - main._player_health.max_health * 0.20) < 0.01
		and main._player_health.health
			== main._player_health.max_health
		and main._player_health.overheal == 0.0,
		[main._player_health.shield,
			main._player_health.health,
			main._player_health.overheal])
	main.set_meta("sprite_next", 0.0)
	main._tick_sprite_mend("sprite")
	check("wisp shield stays cap20pct",
		absf(main._player_health.shield - main._player_health.max_health * 0.20) < 0.01,
		main._player_health.shield)
	# Vulcan kit (Micheal 10:47 EST): no crit,
	# base damage, blast resistance only.
	var Crit := load("res://game/crit_table.gd")
	check("vulcan no crit player rival",
		Crit.row("player", "bomber")["chance"] == 0.0
		and Crit.row("rival", "bomber")["chance"] == 0.0
		and Crit.row("player", "shield")["chance"] > 0.0,
		[Crit.row("player", "bomber"),
			Crit.row("rival", "bomber")])
	check("vulcan base damage blast resist only",
		AutoLevels.effect("bomber", 10, "damage") == 0.0
		and AutoLevels.effect("bomber", 10,
			"blast_resist") == 0.5,
		AutoLevels.totals("bomber", 10))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
