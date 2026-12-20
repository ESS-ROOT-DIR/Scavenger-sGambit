extends SceneTree
## Overnight round eleven (2026-12-19): diagnostic OPEN
## gaps. Glass Cannon shield recap, rival blast parity,
## bomb splash (firecracker none), read-only metas wired
## or deleted, farm all-epics gift loop removed (weekly
## legendary sole grantor), heartwood seed/spice home,
## ad ceiling total pinned. Each fix paired with a
## positive control proving the live path still works.
const Health := preload("res://addons/combat/health.gd")
const Projectile := preload("res://addons/combat/projectile.gd")
const ClassWeapons := preload("res://game/class_weapons.gd")
const AdRewards := preload("res://game/ad_rewards.gd")
const EndlessGifts := preload("res://game/endless_gifts.gd")
const Meta := preload("res://game/meta.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func make_body(pos: Vector3, team: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.2
	shape.shape = capsule
	shape.position.y = 0.6
	body.add_child(shape)
	var health: Node = Health.new()
	health.name = "Health"
	health.max_health = 100.0
	health.health = 100.0
	health.team = team
	body.add_child(health)
	root.add_child(body)
	return body

func hp(body: Node) -> float:
	return float(body.get_node("Health").health)

func _init() -> void:
	await process_frame
	# Glass Cannon recap: ceiling follows max down, current
	# no-regen bubble is not eaten, small shield untouched.
	var h: Node = Health.new()
	h.max_health = 100.0
	h.health = 100.0
	h.add_shield(80.0)
	h.max_health = 50.0
	h.recap_shield()
	check("shield recap ceiling follows max down",
		h.shield_max == 50.0, h.shield_max)
	h.add_bubble_no_regen(70.0)
	h.recap_shield()
	check("control: no-regen bubble past cap not eaten",
		h.shield >= 70.0 and h.shield_max == 50.0,
		[h.shield, h.shield_max])
	var h2: Node = Health.new()
	h2.max_health = 100.0
	h2.health = 100.0
	h2.add_shield(30.0)
	h2.max_health = 50.0
	h2.recap_shield()
	check("control: shield under new max untouched",
		h2.shield_max == 30.0, h2.shield_max)
	h.free()
	h2.free()

	# Rival blast parity numbers exact.
	check("rival Atlas blast frac 0.30 exact",
		is_equal_approx(ClassWeapons.blast_taken_frac(
			"shield", ""), 0.30))
	check("mithril blast 32.5 cloth 93.1 exact",
		is_equal_approx(ClassWeapons.blast_taken_frac(
			"mage", "mithril_armor"), 0.325)
		and is_equal_approx(ClassWeapons.blast_taken_frac(
			"mage", "cloth_armor"), 0.931))
	# Behavior wiring in a live main: rival Atlas blast
	# parity + recap on apply, player recap on recompute,
	# highest_tier stamped on tier-3 scatter nodes only.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	main._started = true
	main._revealed = true
	var iris: Node = null
	var iris_i := -1
	for i in main._rivals.size():
		if main._rival_archetype(i) == "shield":
			iris = main._rivals[i]
			iris_i = i
	iris.health_node.max_health = 400.0
	iris.health_node.health = 400.0
	iris.health_node.shield_max = 390.0
	main._apply_rival_relics(iris_i, 140.0)
	main._player_health.shield_max = 999.0
	main._recompute_stats(false)
	check("rival blast parity and recap wired live",
		is_equal_approx(iris.health_node.blast_frac, 0.30)
		and iris.health_node.shield_max
			<= iris.health_node.max_health
		and main._player_health.shield_max
			<= main._player_health.max_health,
		[iris.health_node.blast_frac,
			iris.health_node.shield_max,
			main._player_health.shield_max])
	main.build_act(1)
	for i in 600:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)
	var tier3_ok := true
	var tier3_seen := 0
	for node in main._nodes:
		if int(node.get_meta("tier", 1)) >= 3:
			tier3_seen += 1
			tier3_ok = tier3_ok \
				and bool(node.get_meta("highest_tier", false))
		elif bool(node.get_meta("highest_tier", false)):
			tier3_ok = false
	check("highest_tier stamped tier3 nodes only",
		tier3_ok and tier3_seen > 0, tier3_seen)
	# Heartwood drop routing behavior: seeded spice roll
	# on a real heartwood node death lands in crop_stock.
	var hw: Node = null
	for node in main._nodes:
		if node.has_meta("heartwood"):
			hw = node
	var spice_seed := -1
	for seed_i in 100000:
		var probe := RandomNumberGenerator.new()
		probe.seed = seed_i
		# _on_node_died rolls premium then last-hit first.
		var drops = load("res://game/resource_drops.gd")
		drops.gold_payout("heartwood", probe)
		probe.randf()
		if drops.roll("heartwood", probe, false) == "spice":
			spice_seed = seed_i
			break
	var spice_before := int(main._meta.crop_stock.get(
		"spice", 0))
	if hw != null and spice_seed >= 0:
		main._rng.seed = spice_seed
		hw.health_node.last_attacker = main._player
		main._on_node_died(hw)
	check("heartwood spice lands in crop_stock live",
		hw != null and spice_seed >= 0
		and int(main._meta.crop_stock.get("spice", 0))
			== spice_before + 1
		and int(main._meta.bait_stock.get("spice", 0)) == 0,
		[spice_seed, main._meta.crop_stock])
	main.free()
	await process_frame

	# Read-only metas behavior: turret immobile, bat not;
	# bat flight heights are the live swoop contract.
	var Creature := load("res://game/creature.gd")
	var turret: Node = Creature.new()
	turret.setup("turret")
	var bat: Node = Creature.new()
	bat.setup("bat")
	check("immobile stamped turret, bat mobile control",
		bool(turret.get_meta("immobile", false))
		and not bool(bat.get_meta("immobile", false)))
	turret.free()
	bat.free()
	check("bat flight height hunt low roost high",
		Creature.bat_flight_height(true) == 0.45
		and Creature.bat_flight_height(false) == 5.0)

	# Bomb splash behavior, real physics query: primary A,
	# foe B inside radius, foe C outside, friend D inside.
	var bomb: Resource = load("res://data/weapons/bomb.tres")
	var cluster: Resource = load(
		"res://data/weapons/cluster_bomb.tres")
	var cracker: Resource = load(
		"res://data/weapons/firecracker.tres")
	check("bomb splash data, firecracker none",
		float(bomb.splash_radius) == 2.5
		and float(cluster.splash_radius) == 3.5
		and float(cracker.splash_radius) == 0.0,
		[bomb.splash_radius, cluster.splash_radius,
			cracker.splash_radius])
	var shooter := Node3D.new()
	root.add_child(shooter)
	var a := make_body(Vector3.ZERO, "rival")
	var b := make_body(Vector3(1.5, 0, 0), "rival")
	var c := make_body(Vector3(6, 0, 0), "rival")
	var d := make_body(Vector3(-1.0, 0, 0), "player")
	await physics_frame
	await physics_frame
	var shot: Node3D = Projectile.new()
	root.add_child(shot)
	shot.setup(bomb.duplicate(), Vector3.RIGHT, shooter,
		"player", 1.0, 0.0)
	shot._damage_body(a, Vector3(0, 0.6, 0))
	check("bomb primary and splash foe hurt",
		hp(a) < 100.0 and hp(b) < 100.0, [hp(a), hp(b)])
	check("splash spares outside foe and same team",
		hp(c) == 100.0 and hp(d) == 100.0, [hp(c), hp(d)])
	shot.free()
	# Positive/negative control: firecracker single target.
	for body in [a, b, c, d]:
		body.get_node("Health").health = 100.0
	var shot2: Node3D = Projectile.new()
	root.add_child(shot2)
	shot2.setup(cracker.duplicate(), Vector3.RIGHT, shooter,
		"player", 1.0, 0.0)
	shot2._damage_body(a, Vector3(0, 0.6, 0))
	check("control: firecracker no splash",
		hp(a) < 100.0 and hp(b) == 100.0, [hp(a), hp(b)])
	shot2.free()
	for body in [a, b, c, d, shooter]:
		body.free()

	# Farm all-epics loop gone; weekly legendary is sole
	# grantor and still due exactly once at max hearts.
	var farm_probe: Node = load(
		"res://game/farm.gd").new()
	check("farm all-epics gift loop removed",
		not farm_probe.has_method("_apply_friend_gifts"))
	farm_probe.free()
	var weekly := {"week": "2026-W51", "name": "Iris",
		"legendary_claimed": false}
	var rivals := {"Iris": {"disposition": "friendly",
		"friendship": 1000, "betrayals": 0}}
	var due := EndlessGifts.legendary_due(weekly, rivals,
		"2026-W51", {})
	weekly["legendary_claimed"] = true
	check("control: weekly legendary due once, then none",
		due != "" and EndlessGifts.legendary_due(weekly,
			rivals, "2026-W51", {}) == "", due)

	# Heartwood seed/spice land in crop_stock, survive save.
	var meta = Meta.new()
	meta.farm_wipe_v = 2 # real saves carry the wipe stamp
	meta.crop_stock = {"spice": 2, "heartwood_seed": 1}
	var meta2 = Meta.new()
	meta2.apply_parsed(meta.to_dict())
	check("control: spice and seed survive save roundtrip",
		int(meta2.crop_stock.get("spice", 0)) == 2
		and int(meta2.crop_stock.get("heartwood_seed", 0)) == 1,
		meta2.crop_stock)

	# Ad ceiling: unique cap groups sum to 14 claims,
	# entitled extras ceiling 140 shards/day.
	var groups := {}
	for id in AdRewards.PLACEMENTS:
		var row: Dictionary = AdRewards.PLACEMENTS[id]
		groups[str(row["cap_group"])] = int(row["daily_cap"])
	var claims := 0
	for g in groups:
		claims += int(groups[g])
	check("ad ceiling 14 claims 140 shard extras",
		claims == 14
		and claims * AdRewards.EXTRA_SHARDS == 140,
		[claims, groups])

	print("overnight round11 pin: %d PASS %d FAIL"
		% [18 - failures, failures])
	quit(1 if failures else 0)
