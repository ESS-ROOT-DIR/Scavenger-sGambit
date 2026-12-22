extends SceneTree
## Round ninety-six (Micheal 2026-12-22 06:34 EST):
## "Spinning spectral blade relic, instant farms herbs
## if equipped. Vulcan, 60 seconds internal cooldown,
## back attack only. When Vulcan gets hit from the
## back, 0 damage taken, damage is reflected as a fire
## damage DoT on attacker and stuns attacker for 3
## seconds."
##
## Level audit: the reflect rides L9 Living Fuse, the
## late tanky tier beside +40 HP and regen. L8 and
## below take the back hit normally. Bram parity.
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func start(main: Node, class_id: String) -> void:
	main._reset_run(false)
	main._start_run(class_id)
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
	main._bag.counts.clear()
	main._bag.items.clear()
	main._nodes.clear()
	main._farm_cooldown = 0.0
	main._touch.attack_held = false

func place(main: Node, kind: String, item_id: String,
		health: float) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var node: Node3D = main._make_node(kind,
		main._player.global_position.x + 1.0,
		main._player.global_position.z, rng)
	node.global_position = main._player.global_position \
		+ Vector3(1, 0, 0)
	node.item = main._items[item_id]
	node.health_node.max_health = health
	node.health_node.health = health
	main._nodes.append(node)
	return node

func attacker(main: Node, offset: Vector3) -> Node3D:
	var body := Node3D.new()
	body.set_meta("rival_name", "Tester")
	main.add_child(body)
	body.global_position = main._player.global_position \
		+ offset
	var health: Node = load(
		"res://addons/combat/health.gd").new()
	health.name = "Health"
	health.max_health = 500.0
	health.health = 500.0
	health.team = "rival:tester"
	body.add_child(health)
	return body

func hit(main: Node, from: Node3D) -> float:
	return main._player_health.take_hit({
		"damage": 30.0, "kind": "slash", "mode": "melee",
		"team": "rival:tester", "from": from})

func fire_total(body: Node3D) -> float:
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		return 0.0
	var total := 0.0
	for entry in se._entries.get("fire", []):
		total += float(entry.get("dps", 0.0)) \
			* float(entry.get("left", 0.0))
	return total

func _init() -> void:
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Isolate from the saved collection: earned relics
	# stay on the character, so a saved Orbiting Blade
	# Storm would make the no-blades control a lie.
	main._meta.drafted_relics = []
	main._meta.class_relics = {}
	main._meta.kept_relic = {}
	main._meta.kept_relics_by_class = {}

	# Blades: no relic, Vulcan herbs are a normal swing.
	start(main, "bomber")
	var plain := place(main, "herb", "herb", 18.0)
	check("no blades herb not instant",
		not main._class_instant_farms(plain))
	# Equipped: whole herb node in one farm swing.
	var relic: Resource = null
	for r in main._relics:
		if r.id == "orbiting_blades":
			relic = r
	main._grant_relic(relic)
	main._auto_farm()
	check("blades instant farm herbs whole node",
		main._bag.count("herb") == 2 and plain.depleted(),
		[main._bag.count("herb"),
			plain.health_node.health])
	check("blades herb only never tree",
		not main._class_instant_farms(
			place(main, "tree", "wood", 36.0)))
	check("relic text promises herbs",
		"herb" in str(relic.description).to_lower(),
		relic.description)

	# Vulcan reflect: L8 gate, front control, L9 back.
	start(main, "bomber")
	main._player.facing_yaw = 0.0 # facing -z
	main._level = 8
	main._recompute_stats(true)
	var foe := attacker(main, Vector3(0, 0, 2))
	var hp0: float = main._player_health.health
	hit(main, foe)
	check("L8 back hit lands no reflect",
		main._player_health.health < hp0
		and fire_total(foe) == 0.0
		and float(foe.get_meta("stun_left", 0.0)) == 0.0,
		[hp0, main._player_health.health])
	main._level = 9
	main._recompute_stats(true)
	var front := attacker(main, Vector3(0, 0, -2))
	hp0 = main._player_health.health
	hit(main, front)
	check("L9 front hit lands ICD unspent",
		main._player_health.health < hp0
		and fire_total(front) == 0.0
		and float(front.get_meta(
			"stun_left", 0.0)) == 0.0,
		[hp0, main._player_health.health])
	hp0 = main._player_health.health
	var bubble0: float = main._player_health.shield
	var dealt := hit(main, foe)
	check("L9 back hit zero damage bubble untouched",
		dealt == 0.0
		and main._player_health.health == hp0
		and main._player_health.shield == bubble0,
		[dealt, hp0, main._player_health.health])
	check("reflected fire DoT carries the hit",
		absf(fire_total(foe) - 30.0) < 0.01,
		fire_total(foe))
	check("attacker stunned 3s",
		absf(float(foe.get_meta("stun_left", 0.0))
			- 3.0) < 0.01,
		foe.get_meta("stun_left", 0.0))
	# ICD 60: the next back hit inside the window lands.
	hp0 = main._player_health.health
	hit(main, foe)
	check("second back hit inside 60s ICD lands",
		main._player_health.health < hp0,
		[hp0, main._player_health.health])

	# Bram parity at L9, player as the back attacker.
	# Bram fields from Hard up, never on Normal.
	main._meta.victories_by_difficulty = {"0": 1}
	main._meta.difficulty = 1
	start(main, "bomber")
	var bram: Node3D = null
	var bram_i := -1
	for i in main._rivals.size():
		if main._rival_archetype(i) == "bomber":
			bram = main._rivals[i]
			bram_i = i
	check("bram present", bram != null)
	if bram != null:
		bram.set_meta("level", 9)
		main._apply_rival_relics(bram_i, 110.0)
		bram.alive = true
		bram.health_node.health = \
			bram.health_node.max_health
		bram.facing = Vector3(0, 0, -1)
		main._player.global_position = \
			bram.global_position + Vector3(0, 0, 2)
		var bhp: float = bram.health_node.health
		bram.health_node.take_hit({
			"damage": 30.0, "kind": "slash",
			"mode": "melee", "team": "player",
			"from": main._player})
		check("bram L9 back reflect parity",
			bram.health_node.health == bhp
			and absf(fire_total(main._player)
				- 30.0) < 0.01
			and absf(float(main._player.get_meta(
				"stun_left", 0.0)) - 3.0) < 0.01,
			[bhp, bram.health_node.health,
				fire_total(main._player),
				main._player.get_meta(
					"stun_left", 0.0)])
		# Rival blades parity: Bram's swing takes the
		# whole herb node into his own bag.
		main._rival_relics[bram_i] = ["orbiting_blades"]
		var rherb := place(main, "herb", "herb", 18.0)
		var herbs0: int = bram.bag.count("herb")
		main._on_node_damaged(1.0, {"mode": "melee",
			"from": bram}, rherb)
		check("bram blades instant farm herbs",
			rherb.depleted()
			and bram.bag.count("herb") == herbs0 + 2,
			[rherb.health_node.health,
				bram.bag.count("herb"), herbs0])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
