extends SceneTree
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
## Rival tick dispatch pin (modular extraction,
## 2026-12-19): the per-frame rival update moved from
## main.gd into the rival_tick_toolkit addon, no behavior
## change. Fake rivals + hooks in, exact leveling deltas,
## clamp, respawn law, Brain bias/drive caches, predator
## hunt, class speed/kite kits, timers, and kit dispatch
## out, missing-hook safety, isolation, main dispatch
## only. Live wiring stays pinned through main in the
## portal, veil, rabbit, mobility, and scaffold pins.
const Kit := preload(
	"res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")

var failures := 0

class FakeHealth:
	extends RefCounted
	var max_health := 100.0
	var health := 100.0
	var invulnerable := false

class FakeBrain:
	extends RefCounted
	var u_farm := 0.0
	var u_fight := 0.0
	var sight := 0.0
	var engage_range := 0.0
	var u_portal := 0.0
	var portal_pos := Vector3.ONE
	var aggression := 0.0
	var kite_scale := 1.0
	var weight_calls: Array = []
	func portal_weight(left: float, mult: float,
			start: float) -> float:
		weight_calls.append([left, mult, start])
		return left * mult + start

class FakeAttacker:
	extends RefCounted
	var damage_scale := 1.0
	var base_cooldown_mult := 1.0

class FakeAbilities:
	extends RefCounted
	var crit_chance := 0.0

class FakeRival:
	extends CharacterBody3D
	var alive := true
	var max_health := 100.0
	var speed_scale := 1.0
	var brain := FakeBrain.new()
	var health_node := FakeHealth.new()
	var attacker := FakeAttacker.new()
	var abilities := FakeAbilities.new()
	var respawned_at: Array = []
	var refreshed := 0
	func respawn(at: Vector3) -> void:
		respawned_at.append(at)
		alive = true
	func refresh_label() -> void:
		refreshed += 1
	func refresh_weapon_visual() -> void:
		refreshed += 10

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

func rival_at(x: float, z: float = 0.0) -> FakeRival:
	var r := FakeRival.new()
	get_root().add_child(r)
	r.position = Vector3(x, 0.0, z)
	return r

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var log: Array = []
	var world := {"arch": "shield", "bias_calls": 0,
		"drive_calls": 0, "rabbits": 0}
	var rival := rival_at(10.0)
	var hooks := {
		"rivals": [rival],
		"spawns": [Vector2.ZERO, Vector2(20.0, 5.0)],
		"rival_archetype": func(_i: int) -> String:
			return str(world["arch"]),
		"auto_effects_at": func(_a: String,
				_l: int) -> Dictionary:
			return {"max_health": 5.0, "damage": 0.1,
				"crit_chance": 0.02},
		"auto_effect": func(_a: String, _l: int,
				k: String) -> float:
			return 0.05 if k == "move_speed" else 0.0,
		"apply_rival_mobility": func(_r: Node3D,
				arch: String, level: int) -> void:
			log.append(["mobility", arch, level]),
		"ground": func(at: Vector2) -> Vector3:
			return Vector3(at.x, 0.1, at.y),
		"set_rival_stealth": func(_r: Node3D,
				on: bool) -> void:
			log.append(["stealth", on]),
		"enable_body": func(_r: Node3D) -> void:
			log.append(["enable"]),
		"brain_bias": func(_owned: Array) -> Dictionary:
			world["bias_calls"] = int(world["bias_calls"]) + 1
			return {"u_farm": 2.0, "u_fight": 0.5,
				"sight": 1.2, "aggression": 0.1},
		"run_mult": func(_p: String, key: String) -> float:
			return {"farm": 1.1, "fight": 0.9,
				"sight": 1.0}[key],
		"act_length": func(_a: int) -> float:
			return 270.0,
		"portal_drive": func(_i: int) -> Dictionary:
			world["drive_calls"] = int(world["drive_calls"]) + 1
			return {"label": "eager", "mult": 1.35,
				"start": 60.0},
		"rabbit_stack_count": func(_at: Vector3) -> int:
			return int(world["rabbits"]),
		"rabbit_mult": func(stacks: int, _level: int = 1) -> float:
			return 1.0 + 0.1 * float(stacks),
		"rival_class_ability": func(_r: Node3D,
				arch: String) -> void:
			log.append(["kit", arch]),
		"tick_team_synergy": func(delta: float) -> void:
			log.append(["synergy", delta]),
		"npc_xp_per_level": 15.0,
		"artemis_speed_mult": 1.155,
	}
	var state := {"elapsed": 30.0, "act": 1, "phase": "day",
		"run_serial": 7, "health": 100.0,
		"max_health": 100.0, "rival_relics": [["glass"]]}
	rival.set_meta("xp", 14.0)
	rival.set_meta("level", 1)
	rival.health_node.health = 90.0
	rival.set_meta("kit_cd", 5.0)
	Kit.tick(1.0, state, hooks)
	check("level delta lands exact",
		int(rival.get_meta("level", 0)) == 2
		and near(float(rival.get_meta("xp", 0.0)), 1.0)
		and near(rival.max_health, 115.0)
		and near(rival.health_node.max_health, 115.0)
		and near(rival.health_node.health, 105.0)
		and near(rival.attacker.damage_scale, 1.1)
		and near(rival.abilities.crit_chance, 0.02)
		and near(float(rival.get_meta(
			"auto_move_speed", 0.0)), 0.05)
		and log[0] == ["mobility", "shield", 2],
		[rival.get_meta("level"), rival.get_meta("xp"),
			rival.max_health, rival.health_node.health,
			rival.attacker.damage_scale,
			rival.abilities.crit_chance,
			rival.get_meta("auto_move_speed"), log])
	check("brain bias drive exact",
		near(rival.brain.u_farm, 55.0 * 1.1 * 1.6 * 2.0)
		and near(rival.brain.u_fight, 25.0 * 0.9 * 0.5)
		and near(rival.brain.sight, 30.0)
		and near(rival.brain.engage_range, 30.0)
		and str(rival.get_meta("portal_drive", "")) == "eager"
		and rival.brain.weight_calls == [[240.0, 1.35, 60.0]]
		and near(rival.brain.u_portal, 240.0 * 1.35 + 60.0)
		and rival.brain.portal_pos == Vector3.ZERO
		and near(rival.brain.aggression, 0.85)
		and near(rival.speed_scale, 0.90 * 1.05)
		and rival.refreshed == 11
		and log[-1] == ["synergy", 1.0], log)
	Kit.tick(0.016, state, hooks)
	check("bias drive caches hold exact",
		int(world["bias_calls"]) == 1
		and int(world["drive_calls"]) == 1, world)
	# Predator: wounded player triples fight, full aggression.
	state["health"] = 30.0
	Kit.tick(0.016, state, hooks)
	check("predator hunt exact",
		near(rival.brain.u_fight, 25.0 * 0.9 * 0.5 * 3.0)
		and near(rival.brain.aggression, 1.0))
	state["health"] = 100.0
	# Map-bound clamp.
	rival.position = Vector3(100.0, 0.0, 0.0)
	Kit.tick(0.016, state, hooks)
	check("map clamp exact",
		near(rival.global_position.x, 57.0)
		and near(rival.global_position.z, 0.0),
		rival.global_position)
	rival.position = Vector3(10.0, 0.0, 0.0)
	# Archer rabbit bond speed and cadence.
	world["arch"] = "archer"
	world["rabbits"] = 2
	rival.set_meta("relic_move_speed", 0.1)
	Kit.tick(0.016, state, hooks)
	check("archer rabbit bond exact",
		near(rival.speed_scale, 1.155 * 1.2 * 1.1 * 1.05)
		and near(rival.attacker.base_cooldown_mult, 1.25 / 1.2)
		and near(rival.brain.kite_scale, 1.6),
		rival.speed_scale)
	rival.set_meta("relic_move_speed", 0.0)
	# Class speed/kite table.
	var table := {"climber": [1.26, 0.7],
		"bomber": [0.70, 1.4], "phantom": [1.15, 0.8],
		"starfall": [1.15, 1.5], "mage": [1.0, 1.5]}
	var table_ok := true
	for arch in table:
		world["arch"] = arch
		Kit.tick(0.016, state, hooks)
		table_ok = table_ok and near(rival.speed_scale,
			float(table[arch][0]) * 1.05) \
			and near(rival.brain.kite_scale,
				float(table[arch][1]))
	check("class speed kite table exact", table_ok)
	# Phase invulnerable and stealth timers expire.
	rival.health_node.invulnerable = true
	GameClock.tick(0.01)
	rival.set_meta("phase_until", GameClock.now())
	rival.set_meta("stealthed", true)
	rival.set_meta("stealth_left", 0.1)
	log.clear()
	Kit.tick(0.2, state, hooks)
	check("phase stealth timers exact",
		not rival.health_node.invulnerable
		and float(rival.get_meta("phase_until", -1.0)) == 0.0
		and ["stealth", false] in log, log)
	# Kit dispatch only when a slot cooldown lands
	# (split dash/jump clocks, round eighty-seven).
	rival.set_meta("kit_cd", 5.0)
	rival.set_meta("kit_dash_cd", 5.0)
	rival.set_meta("kit_jump_cd", 5.0)
	log.clear()
	Kit.tick(0.016, state, hooks)
	var kit_held := not (["kit", "mage"] in log)
	rival.set_meta("kit_cd", 0.1)
	rival.set_meta("kit_dash_cd", 0.1)
	Kit.tick(0.2, state, hooks)
	check("kit cooldown dispatch exact",
		kit_held and ["kit", "mage"] in log, log)
	# Respawn law: timer, spawn ground, stealth off, enable.
	rival.alive = false
	rival.set_meta("respawn_left", 0.1)
	log.clear()
	Kit.tick(0.2, state, hooks)
	check("respawn exact",
		rival.respawned_at == [Vector3(20.0, 0.1, 5.0)]
		and rival.alive and ["stealth", false] in log
		and ["enable"] in log, log)
	# Champion and nemesis bodies never respawn.
	rival.alive = false
	rival.set_meta("apex_champion", true)
	rival.set_meta("respawn_left", 0.1)
	Kit.tick(1.0, state, hooks)
	var apex_held := rival.respawned_at.size() == 1 \
		and near(float(rival.get_meta(
			"respawn_left", 0.0)), 0.1)
	rival.set_meta("apex_champion", false)
	rival.set_meta("nemesis_ally", true)
	Kit.tick(1.0, state, hooks)
	check("champion ally never respawn exact",
		apex_held and rival.respawned_at.size() == 1
		and not rival.alive)
	rival.set_meta("nemesis_ally", false)
	rival.alive = true
	# Missing hooks render inert; empty tick is a no-op.
	var bare := rival_at(3.0)
	bare.set_meta("kit_cd", 0.0)
	Kit.tick(0.016, {}, {"rivals": [bare]})
	Kit.tick(0.016, {}, {})
	check("missing hooks inert exact",
		near(bare.speed_scale, 1.0)
		and near(bare.brain.u_farm, 55.0 * 1.6)
		and bare.refreshed == 11, bare.brain.u_farm)
	# Isolation and main dispatch only.
	var kit_src := FileAccess.get_file_as_string(
		"res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	check("toolkit isolated main dispatch only",
		kit_src.find("res://game") == -1
		and kit_src.find("AutoLevels") == -1
		and kit_src.find("RelicSynergy") == -1
		and kit_src.find("RunConfig") == -1
		and main_src.find("RivalTickToolkit.tick") != -1
		and main_src.find("brain_bias_cache") == -1
		and main_src.find("portal_drive_cache") == -1)
	print("failures: ", failures)
	quit(1 if failures else 0)
