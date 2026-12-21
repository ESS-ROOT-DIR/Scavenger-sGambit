extends SceneTree
## Round seventy (Micheal 2026-12-21 09:59 EST):
## "Pip gets dragged along through the dirt and
## topples over and stuff." Ground follow: feet on
## the terrain at Pip's own xz, upright always,
## trot bob and leg swing only while moving,
## catch-up chase, far snap instead of dragging.
const Comp := preload(
	"res://addons/companions/companions.gd")
const Autos := preload(
	"res://addons/player_autos_toolkit/player_autos_toolkit.gd")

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
	# Feet on ground uphill: root sits leg-clearance
	# over the terrain at Pip's xz, never buried.
	var up: Dictionary = Comp.pet_step(
		Vector3(1.0, 0.29, 0.5), Vector3(1.0, 0, 0.5),
		2.0, 0.016, 0.0)
	check("pip feet on uphill ground",
		absf(float(up["pos"].y) - 2.29) < 0.01, up)
	var down: Dictionary = Comp.pet_step(
		Vector3(1.0, 0.29, 0.5), Vector3(1.0, 0, 0.5),
		-1.5, 0.016, 0.0)
	check("pip feet on downhill ground",
		absf(float(down["pos"].y) + 1.21) < 0.01, down)
	# Idle: no bob, no speed, planted.
	check("pip idle planted no bob",
		float(up["speed_frac"]) == 0.0
		and absf(float(up["pos"].y) - 2.29) < 0.001,
		up)
	# Chase: 5m out moves toward target capped, does
	# not teleport, faces travel, bob rides speed.
	var chase: Dictionary = Comp.pet_step(
		Vector3.ZERO, Vector3(5.0, 0, 0), 0.0,
		0.1, 0.175)
	var moved: float = Vector2(chase["pos"].x,
		chase["pos"].z).length()
	check("pip chases capped no teleport",
		moved > 0.2 and moved < 1.2, chase)
	check("pip faces travel",
		absf(float(chase["yaw"]) + PI / 2.0) < 0.01,
		chase)
	check("pip trot bob while moving",
		float(chase["pos"].y) > 0.30
		and float(chase["speed_frac"]) > 0.0, chase)
	# Far: snap beside owner instead of being
	# dragged across the map through the dirt.
	var far: Dictionary = Comp.pet_step(
		Vector3.ZERO, Vector3(30.0, 0, 0), 1.0,
		0.016, 0.0)
	check("pip far snap to owner",
		absf(float(far["pos"].x) - 30.0) < 0.01
		and absf(float(far["pos"].y) - 1.29) < 0.01,
		far)
	# Integration: autos tick on a slope. Player
	# walks uphill, Pip follows on the ground at his
	# own xz, rotation pitch/roll exactly zero.
	var player := Node3D.new()
	root.add_child(player)
	var pip := Node3D.new()
	pip.name = "Pip"
	root.add_child(pip)
	for i in 4:
		var leg := MeshInstance3D.new()
		leg.name = "PipLeg"
		leg.set_meta("phase", float(i % 2) * PI)
		pip.add_child(leg)
	var slope := func(x: float, _z: float) -> float:
		return x * 0.8
	player.position = Vector3(0, 0, 0)
	pip.position = Vector3(1.0, 0.29, 0.5)
	var state := {
		"orbitals": [pip], "pending_hits": [],
		"auto_timers": {}, "orbital_shot": 1.0,
		"orb_recoil": 0.0, "storm_timer": 0.0,
		"shake": 0.0, "companion": true,
		"companion_kind": "pet",
		"fan_unlocked": false, "started": true,
		"run_over": false, "class_id": "shield",
		"cam_yaw": 0.0, "cdr_mult": 1.0,
		"max_health": 100.0,
		"player_health": null,
	}
	var hooks := {
		"effect": func(_n: String) -> float: return 0.0,
		"behavior": func(_r: String) -> Dictionary:
			return {"extra_blades": 0,
				"proc_mult": 1.0},
		"foe_candidates": func(_p: Node3D) -> Array:
			return [],
		"stealthed": func() -> bool: return false,
		"ground_height": slope,
	}
	var worst_burial := 0.0
	var worst_float := 0.0
	var toppled := false
	var leg_swung := false
	for frame in 240:
		player.position.x += 4.0 / 60.0
		player.position.y = slope.call(
			player.position.x, 0.0)
		Autos.tick(player, state, hooks, 1.0 / 60.0)
		var feet: float = pip.global_position.y - 0.29
		var ground: float = slope.call(
			pip.global_position.x,
			pip.global_position.z)
		worst_burial = maxf(worst_burial,
			ground - feet)
		worst_float = maxf(worst_float,
			feet - ground)
		if absf(pip.rotation.x) > 0.001 \
				or absf(pip.rotation.z) > 0.001:
			toppled = true
		for leg in pip.get_children():
			if absf(leg.rotation.x) > 0.05:
				leg_swung = true
	check("pip never buried on slope",
		worst_burial < 0.02, worst_burial)
	check("pip never floats on slope",
		worst_float < 0.08, worst_float)
	check("pip never topples", not toppled,
		pip.rotation)
	check("pip legs swing trotting", leg_swung)
	check("pip keeps up uphill",
		pip.global_position.distance_to(
			player.global_position) < 2.5,
		[pip.global_position, player.global_position])
	# Vulcan steer (10:04 EST): both bombs 3s fuse,
	# bomb weapon cost +1 iron +2 hide each tier.
	var Main = load("res://game/main.gd")
	check("both vulcan bombs fuse 3s",
		Main.BIG_BOMB_FUSE == 3.0, Main.BIG_BOMB_FUSE)
	var bomb_r = load("res://data/recipes/bomb.tres")
	var rocket_r = load(
		"res://data/recipes/cluster_bomb.tres")
	check("iron bomb cost +1 iron +2 hide",
		int(bomb_r.inputs.get("iron_ore", 0)) == 3
		and int(bomb_r.inputs.get("hide", 0)) == 2,
		bomb_r.inputs)
	check("mithril rocket cost +1 iron +2 hide",
		int(rocket_r.inputs.get("iron_ore", 0)) == 3
		and int(rocket_r.inputs.get("hide", 0)) == 2,
		rocket_r.inputs)
	var main_consts: Dictionary = \
		Main.get_script_constant_map()
	check("both bombs full 3s no proximity",
		Main.BIG_BOMB_FUSE == 3.0
		and not main_consts.has("BIG_BOMB_TRIGGER")
		and not main_consts.has("BIG_BOMB_ARM"),
		main_consts.keys())
	# Nightmare rivals random companions, nemesis
	# always random companion (10:13 EST).
	check("nightmare rival random companion",
		Comp.rival_companion_kind(3, false, 12345)
			in Comp.KINDS)
	check("normal rival no companion",
		Comp.rival_companion_kind(0, false, 12345) == "")
	check("nemesis always random companion",
		Comp.rival_companion_kind(0, true, 999)
			in Comp.KINDS
		and Comp.rival_companion_kind(2, true, 7)
			in Comp.KINDS)
	# Nemesis relics (10:14 EST): Normal 1, Hard 2,
	# Hell 3, Nightmare 4, Endless 5.
	check("nemesis relic ladder",
		Main.nemesis_relic_target(0, false) == 1
		and Main.nemesis_relic_target(1, false) == 2
		and Main.nemesis_relic_target(2, false) == 3
		and Main.nemesis_relic_target(3, false) == 4
		and Main.nemesis_relic_target(3, true) == 5
		and Main.nemesis_relic_target(0, true) == 5)
	# Merlin blink (10:15 EST): CD 5 base, L7 cuts.
	var AutoLevels = load("res://game/auto_levels.gd")
	check("merlin blink cd5 l7 cuts",
		float(Main.CLASS_DASH_COOLDOWNS["mage"]) == 5.0
		and absf(AutoLevels.effect("mage", 7,
			"passive_dash_cd") + 0.20) < 0.001
		and AutoLevels.effect("mage", 6,
			"passive_dash_cd") == 0.0)
	# Relic minimap icon purple (10:17 EST).
	var Minimap = load("res://game/minimap.gd")
	check("relic minimap icon purple",
		Minimap.RELIC_PURPLE.b > 0.8
		and Minimap.RELIC_PURPLE.r > 0.4
		and Minimap.RELIC_PURPLE.g < 0.4,
		Minimap.RELIC_PURPLE)
	# Merlin five stacks first weapon a little more
	# damage (10:17 EST): stack pay 15% shaping.
	check("merlin five stacks more damage",
		absf(Main.MERLIN_STACK_BONUS - 0.15) < 0.001
		and 1.0 + Main.MERLIN_STACK_BONUS * 4.0 > 1.4)
	# Vesta dash bubble flash CD +5 base (10:19).
	check("vesta dash cd plus five",
		float(Main.CLASS_DASH_COOLDOWNS["healer"])
			== 15.0)
	print("round70: failures: %d" % failures)
	quit(1 if failures > 0 else 0)
