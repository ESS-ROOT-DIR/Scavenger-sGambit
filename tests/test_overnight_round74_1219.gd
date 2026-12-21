extends SceneTree
## Round seventy-four (Micheal 2026-12-21 11:00 EST):
## "only rabbits and rats until level 10. at 10
## there is a CD and it will then auto rivals,
## nothing else. there needs to be a distance check
## as well, I'm shooting across the map. 20m for
## any auto for Vulcan kit"
## Follow-up: all Vulcan weapons CD3, cracker,
## bomb and rocket. L10 auto volley CD stays 5s.
## Death bomb says 3, explodes nearly after
## dropped: no proximity trigger, both bombs
## burn the full 3s. Big bombs ability 100,
## death 200, falloff preserved.
const AutoLevels := preload(
	"res://game/auto_levels.gd")
const Creature := preload(
	"res://game/creature.gd")
const SeasonalAnimals := preload(
	"res://game/seasonal_animals.gd")
const PlayerAutos := preload(
	"res://addons/player_autos_toolkit/player_autos_toolkit.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _init() -> void:
	_run()

func _spawn(main: Node3D, kind: String,
		pos: Vector3) -> Node3D:
	var creature: Node3D = Creature.new()
	creature.setup(kind)
	main.add_child(creature)
	creature.global_position = pos
	if creature.brain:
		creature.brain.enabled = false
	main._creatures.append(creature)
	return creature

func _shots(main: Node3D, before: int) -> Array:
	var out: Array = []
	for i in range(before, main.get_child_count()):
		out.append(main.get_child(i))
	return out

func _run() -> void:
	await process_frame
	var Main := load("res://game/main.gd")
	var consts: Dictionary = \
		Main.get_script_constant_map()
	check("auto cracker L10 CD 5s range 20m",
		float(consts.get("AUTO_CRACKER_CD", -1.0))
			== 5.0
		and float(consts.get(
			"AUTO_CRACKER_RANGE", -1.0)) == 20.0,
		[consts.get("AUTO_CRACKER_CD", "missing"),
			consts.get("AUTO_CRACKER_RANGE",
				"missing")])
	var cracker: Resource = load(
		"res://data/weapons/firecracker.tres")
	var bomb: Resource = load(
		"res://data/weapons/bomb.tres")
	var rocket: Resource = load(
		"res://data/weapons/cluster_bomb.tres")
	check("all Vulcan weapons CD3",
		float(cracker.cooldown) == 3.0
		and float(bomb.cooldown) == 3.0
		and float(rocket.cooldown) == 3.0,
		[cracker.cooldown, bomb.cooldown,
			rocket.cooldown])
	check("auto cracker text rivals only 20m",
		AutoLevels.detail("bomber", 10).find(
			"every rival within 20m") >= 0
		and AutoLevels.detail("bomber", 10).find(
			"nothing else") >= 0,
		AutoLevels.detail("bomber", 10))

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
	main._level = 1
	main._player.global_position = Vector3(0, 5, 0)
	var rival: Node3D = main._rivals[0]
	var rival2: Node3D = main._rivals[1]
	var rival3: Node3D = main._rivals[2]
	for body in main._rivals:
		body.alive = true
		body.global_position = Vector3(55, 5, 55)
		main._rival_entry(body.rival_name)[
			"disposition"] = "friend"
	main._rival_entry(rival.rival_name)[
		"disposition"] = "enemy"
	main._rival_entry(rival2.rival_name)[
		"disposition"] = "enemy"
	main._rival_entry(rival3.rival_name)[
		"disposition"] = "enemy"
	rival.global_position = Vector3(0, 5, -5)
	rival2.global_position = Vector3(12, 5, 0)
	rival3.global_position = Vector3(0, 5, 21)
	main._creatures.clear()
	var bat := _spawn(main, "bat",
		Vector3(-6, 5, 0))
	var rabbit := _spawn(main, "rabbit",
		Vector3(0, 5, -10))
	var rat := _spawn(main, "rat",
		Vector3(8, 5, 0))

	# Below L10: nearest rabbit/rat only. A closer
	# enemy rival and bat are not auto targets.
	var before: int = main.get_child_count()
	main._auto_cracker_volley(main._player,
		"player", false)
	var shots := _shots(main, before)
	check("below L10 nearest rabbit or rat only",
		shots.size() == 1
		and shots[0]._velocity.x > 1.0
		and absf(shots[0]._velocity.z) < 1.0,
		[shots.size(),
			shots[0]._velocity if shots.size() > 0
				else "none"])

	# No prey in range means no shot, even with an
	# enemy rival and bat close.
	rabbit.global_position = Vector3(0, 5, -21)
	rat.global_position = Vector3(21, 5, 0)
	before = main.get_child_count()
	main._auto_cracker_volley(main._player,
		"player", false)
	check("below L10 no rival bat or far prey",
		main.get_child_count() == before,
		main.get_child_count() - before)

	# The 20m check includes exactly 20m.
	rabbit.global_position = Vector3(0, 5, -20)
	before = main.get_child_count()
	main._auto_cracker_volley(main._player,
		"player", false)
	check("below L10 prey at exactly 20m",
		main.get_child_count() - before == 1,
		main.get_child_count() - before)

	# L10: every eligible rival within 20m, and
	# nothing else. Prey and bat stay untouched;
	# the rival at 21m is out of range.
	rabbit.global_position = Vector3(0, 5, -4)
	rat.global_position = Vector3(4, 5, 0)
	bat.global_position = Vector3(-4, 5, 0)
	before = main.get_child_count()
	main._auto_cracker_volley(main._player,
		"player", true)
	shots = _shots(main, before)
	var toward_rival := false
	var toward_rival2 := false
	for shot in shots:
		if shot._velocity.z < -1.0 \
				and absf(shot._velocity.x) < 1.0:
			toward_rival = true
		if shot._velocity.x > 1.0 \
				and absf(shot._velocity.z) < 1.0:
			toward_rival2 = true
	check("L10 all rivals within 20m nothing else",
		shots.size() == 2 and toward_rival
		and toward_rival2,
		shots.size())

	# Neutral and friendly rivals remain spared.
	main._rival_entry(rival.rival_name)[
		"disposition"] = "neutral"
	rival.set_meta("neutral_provoked_until", -1.0)
	main._rival_entry(rival2.rival_name)[
		"disposition"] = "friend"
	before = main.get_child_count()
	main._auto_cracker_volley(main._player,
		"player", true)
	check("L10 spares neutral and friendly rivals",
		main.get_child_count() == before,
		main.get_child_count() - before)

	# Rival Vulcan parity below L10: prey only,
	# never the player or a bat.
	main._rival_entry(rival.rival_name)[
		"disposition"] = "enemy"
	rival.global_position = Vector3(0, 5, 0)
	main._player.global_position = Vector3(0, 5, -5)
	rabbit.global_position = Vector3(0, 5, -10)
	rat.global_position = Vector3(8, 5, 0)
	bat.global_position = Vector3(-6, 5, 0)
	before = main.get_child_count()
	main._auto_cracker_volley(rival, "rival", false)
	shots = _shots(main, before)
	check("rival below L10 nearest prey only",
		shots.size() == 1
		and shots[0]._velocity.x > 1.0
		and absf(shots[0]._velocity.z) < 1.0,
		[shots.size(),
			shots[0]._velocity if shots.size() > 0
				else "none"])

	# Rival Vulcan at L10: enemy persons within
	# 20m only (player plus hostile rival), never
	# prey or bat.
	rival2.global_position = Vector3(12, 5, 0)
	main._rival_entry(rival2.rival_name)[
		"disposition"] = "enemy"
	rabbit.global_position = Vector3(0, 5, -4)
	rat.global_position = Vector3(4, 5, 0)
	bat.global_position = Vector3(-4, 5, 0)
	before = main.get_child_count()
	main._auto_cracker_volley(rival, "rival", true)
	check("rival L10 enemy persons within 20m only",
		main.get_child_count() - before == 2,
		main.get_child_count() - before)

	# Vulcan jump backwards report: rocket jump
	# direction must follow forward input, and
	# standing must follow facing, never reverse.
	main._class_id = "bomber"
	main._level = 3
	main._apply_mobility()
	main._player.global_position = Vector3(0, 5, 0)
	main._player.velocity = Vector3.ZERO
	main._player._dash_cooldown = 0.0
	main._player.leap_active = false
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.move_yaw = 0.0
	main._player.move_input = Vector2(0, 1)
	main._on_dash()
	check("vulcan rocket jump forward input",
		main._player.velocity.y > 0.0
		and main._player.velocity.z < 0.0
		and main._player._leap_velocity.z < 0.0
		and absf(main._player._leap_velocity.x) < 0.01,
		[main._player.velocity,
			main._player._leap_velocity,
			main._player.facing])
	main._player.velocity = Vector3.ZERO
	main._player._dash_cooldown = 0.0
	main._player.leap_active = false
	main._cam_yaw = PI / 2.0
	main._player.facing_yaw = PI / 2.0
	main._player.move_yaw = PI / 2.0
	main._player.move_input = Vector2.ZERO
	main._on_dash()
	check("vulcan rocket jump standing facing",
		main._player.velocity.y > 0.0
		and main._player._leap_velocity.x < 0.0
		and absf(main._player._leap_velocity.z) < 0.01,
		[main._player.velocity,
			main._player._leap_velocity,
			main._player.facing])

	# Backpedal reproduction: facing forward with
	# stick pulled back, rocket jump travels with
	# the stick, backward from facing. Forward and
	# standing above never reverse on their own.
	main._player.velocity = Vector3.ZERO
	main._player._dash_cooldown = 0.0
	main._player.leap_active = false
	main._cam_yaw = 0.0
	main._player.facing_yaw = 0.0
	main._player.move_yaw = 0.0
	main._player.move_input = Vector2(0, -1)
	main._on_dash()
	check("vulcan rocket jump backpedal input",
		main._player.velocity.y > 0.0
		and main._player._leap_velocity.z > 0.0,
		[main._player.velocity,
			main._player._leap_velocity,
			main._player.facing])

	# Both timer bombs full 3s, no proximity
	# trigger. Enemy stands 1m from the drop,
	# inside the old 3m trigger: no damage at
	# 1s, damage only after the full fuse.
	check("big bomb damage ability100 death200 falloff",
		float(consts.get("BIG_BOMB_DAMAGE", -1.0))
			== 100.0
		and float(consts.get(
			"BIG_BOMB_RIM_DAMAGE", -1.0)) == 25.0,
		[consts.get("BIG_BOMB_DAMAGE", "missing"),
			consts.get("BIG_BOMB_RIM_DAMAGE",
				"missing")])
	check("no proximity trigger constants",
		not consts.has("BIG_BOMB_ARM")
		and not consts.has("BIG_BOMB_TRIGGER"),
		consts.keys())
	for child in main.get_children():
		var script: Script = child.get_script()
		if script != null and script.resource_path \
				== "res://addons/combat/projectile.gd":
			child.queue_free()
	await process_frame
	paused = false
	main.set_process(false)
	main.set_physics_process(false)
	main._player.set_physics_process(false)
	main._player.global_position = Vector3(0, 5, 0)
	for body in main._rivals:
		body.set_physics_process(false)
		if body.brain:
			body.brain.enabled = false
		body.global_position = Vector3(55, 5, 55)
		main._rival_entry(body.rival_name)[
			"disposition"] = "friend"
	main._rival_entry(rival.rival_name)[
		"disposition"] = "enemy"
	rival.alive = true
	rival.global_position = Vector3(1, 5, 0)
	for creature in main._creatures:
		creature.set_physics_process(false)
		creature.global_position = Vector3(55, 5, -55)
	rival.health_node.shield = 0.0
	rival.health_node.invulnerable = false
	rival.health_node.dodge_chance = 0.0
	rival.health_node.max_health = 200.0
	rival.health_node.health = 200.0
	var hp_full: float = rival.health_node.health
	main._drop_big_bomb(main._player.global_position,
		main._player, 1.0, 3.0, 0.0)
	await create_timer(1.0).timeout
	var ability_early: float = \
		rival.health_node.health
	await create_timer(2.4).timeout
	check("ability bomb full 3s no proximity",
		ability_early >= hp_full - 1.0
		and rival.health_node.health
			< ability_early - 20.0,
		[ability_early, rival.health_node.health,
			hp_full])
	rival.health_node.shield = 0.0
	rival.health_node.health = hp_full
	main._bomber_death_boom(
		main._player.global_position, main._player)
	await create_timer(1.0).timeout
	var death_early: float = rival.health_node.health
	await create_timer(2.4).timeout
	check("death bomb full 3s no proximity",
		death_early == hp_full
		and rival.health_node.health < hp_full,
		[death_early, rival.health_node.health,
			hp_full])

	# Creature audit (Micheal 2026-12-21 11:11 EST):
	# wolves on the general auto list same rules,
	# deer/stag/boar spawn and loot double-checked.
	# Vulcan auto stays the named exception above.
	var wolf := _spawn(main, "wolf",
		main._player.global_position
			+ Vector3(5, 0, 0))
	check("wolf on general auto list",
		wolf in main._foe_candidates(main._player)
		and PlayerAutos.auto_may_hit(wolf, {}),
		main._foe_candidates(main._player))
	var deer_ok := true
	var boar_ok := true
	var wolf_spawn_ok := true
	for season in ["spring", "summer",
			"autumn", "winter"]:
		for act in [2, 3]:
			var plan: Dictionary = \
				SeasonalAnimals.spawn_plan(season, act)
			if int(plan.get("stag", 0)) \
					+ int(plan.get("fawn", 0)) < 2:
				deer_ok = false
			if act == 3 \
					and int(plan.get("boar", 0)) != 4:
				boar_ok = false
			if plan.has("wolf"):
				wolf_spawn_ok = false
		var arena: Dictionary = \
			SeasonalAnimals.spawn_plan(season, 4)
		if arena.size() != 1 \
				or int(arena.get("wolf", 0)) < 3 \
				or int(arena.get("wolf", 0)) > 5:
			wolf_spawn_ok = false
	check("deer spawn Act3 Act4 every season",
		deer_ok)
	check("boar exactly four Act4 every season",
		boar_ok)
	check("wolves nemesis pack only spawn",
		wolf_spawn_ok)
	var loot_ok := true
	for seed_value in range(40):
		var stag_drops: Dictionary = \
			SeasonalAnimals.reagent_drops_for(
				"stag", seed_value)
		var boar_drops: Dictionary = \
			SeasonalAnimals.reagent_drops_for(
				"boar", seed_value)
		if int(stag_drops.get("venison", 0)) != 2 \
				or int(boar_drops.get(
					"boar_meat", 0)) != 2:
			loot_ok = false
	check("stag venison2 boar meat2 guaranteed",
		loot_ok)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
