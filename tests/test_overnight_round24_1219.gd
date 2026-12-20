extends SceneTree
## Overnight round twenty-four: transition freeze.
## The player freezes behind the loading cover exactly
## like rivals and creatures: bleed/poison cannot tick
## or kill, HoT/regen/shield regen cannot advance,
## dash buffer cannot fire, and old-act bash/grapple
## timers cannot land in the new act. Positive controls
## prove the same systems still work live and resume
## at reveal. Countdown stays real time.
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")
const StatusEffects := preload(
	"res://addons/status_effects/status_effects.gd")

var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func build_transition(main: Node) -> void:
	# Drive the chunked build to empty while the real
	# countdown still holds the cover.
	for i in 500:
		if main._transition_queue.is_empty():
			break
		main._tick_act_transition(0.001)

func status_of(body: Node) -> Node:
	var se: Node = body.get_node_or_null("StatusEffects")
	if se == null:
		se = StatusEffects.new()
		se.name = "StatusEffects"
		body.add_child(se)
	return se

func clear_status(se: Node) -> void:
	se.stacks.clear()
	se._entries.clear()
	se._dps.clear()
	se._left.clear()

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var main: Node = load(
		"res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 10:
		await physics_frame
	main._level = 5

	# Positive controls live: status ticks, HoT heals.
	var se := status_of(main._player)
	main._player_health.health = 80.0
	main._health = 80.0
	se.apply_stack("bleed", 10.0, 5.0, null, 5, false)
	await create_timer(0.25).timeout
	check("control bleed ticks live",
		main._player_health.health < 80.0,
		main._player_health.health)
	clear_status(se)
	main._player_health.health = 50.0
	main._health = 50.0
	main._meat_hot_left = 2.0
	await create_timer(0.25).timeout
	check("control meat HoT heals live",
		main._player_health.health > 50.0,
		main._player_health.health)

	# Stage every frozen system, then cross the portal.
	main._player_health.health = 50.0
	main._health = 50.0
	main._meat_hot_left = 2.0
	main._player_health.shield_max = 20.0
	main._player_health.shield = 0.0
	main._player_health._since_damage = 99.0
	se.apply_stack("bleed", 20.0, 5.0, null, 5, false)
	se.apply_stack("poison", 20.0, 5.0, null, 5, false)
	main._player._dash_cooldown = 0.05
	main.set_meta("dash_buffer_until",
		GameClock.now() + 10.0)
	main._player.jump_buffer_left = 0.15
	main._player.leap_active = true
	main._player.grappling = true
	main._player.pose_flag = "shield_slam"
	main._class_id = "bomber"
	main.set_meta("rocket_speed_until",
		GameClock.now() + 5.0)
	main._player.rocket_speed_left = 5.0
	main._class_id = "shield"
	# Atlas bash timer armed just before the boundary.
	main._player._dash_cooldown = 0.0
	main._on_dash()
	var dash_cd_at_boundary: float = \
		main._player._dash_cooldown
	main._begin_act_transition(1)
	check("transition clears dash buffer",
		float(main.get_meta("dash_buffer_until", 0.0)) == 0.0)
	check("transition clears jump leap grapple pose",
		main._player.jump_buffer_left == 0.0
		and not main._player.leap_active
		and not main._player.grappling
		and main._player.pose_flag == "",
		[main._player.jump_buffer_left,
			main._player.leap_active,
			main._player.grappling,
			main._player.pose_flag])
	check("transition clears rocket window",
		float(main.get_meta("rocket_speed_until", 0.0)) == 0.0
		and main._player.rocket_speed_left == 0.0)
	check("player frozen like rivals behind cover",
		main._player.process_mode
			== Node.PROCESS_MODE_DISABLED
		and main._player.collision_layer == 0
		and main._player.collision_mask == 0,
		[main._player.process_mode,
			main._player.collision_layer,
			main._player.collision_mask])
	build_transition(main)
	# Fresh rival beside the player: an old-act bash
	# timer landing now would damage and stun it.
	var foe: Node3D = main._rivals[0]
	var entry: Dictionary = main._meta.rival_state.get(
		foe.rival_name, {})
	entry["disposition"] = "enemy"
	main._meta.rival_state[foe.rival_name] = entry
	foe.global_position = main._player.global_position \
		+ Vector3(2, 0, 0)
	foe.health_node.health = foe.health_node.max_health
	foe.remove_meta("stun_left")
	var foe_hp: float = foe.health_node.health
	var hot_left: float = main._meat_hot_left
	var bleed_left: float = float(
		se._entries["bleed"][0]["left"])
	await create_timer(0.5).timeout
	check("bleed poison HoT frozen behind cover",
		main._player_health.health == 50.0
		and main._meat_hot_left == hot_left
		and is_equal_approx(float(
			se._entries["bleed"][0]["left"]), bleed_left),
		[main._player_health.health, main._meat_hot_left,
			se._entries["bleed"][0]["left"], bleed_left])
	check("shield regen frozen behind cover",
		main._player_health.shield == 0.0,
		main._player_health.shield)
	check("dash buffer never fired behind cover",
		main._player._dash_cooldown == dash_cd_at_boundary
		and main._player._dash_left == 0.0,
		[main._player._dash_cooldown,
			dash_cd_at_boundary,
			main._player._dash_left])
	check("old-act bash timer never lands",
		foe.health_node.health == foe_hp
		and float(foe.get_meta("stun_left", 0.0)) == 0.0,
		[foe.health_node.health, foe_hp,
			foe.get_meta("stun_left", 0.0)])
	check("countdown still real time behind cover",
		main._transition_stage >= 0
		and main._transition_left > 3.5
		and main._transition_left < 5.0
		and main._loading_overlay.visible,
		[main._transition_stage, main._transition_left])

	# Reveal restores the body and every frozen system.
	finish_transition(main)
	check("reveal restores player body",
		main._revealed
		and main._player.process_mode
			== Node.PROCESS_MODE_PAUSABLE
		and main._player.collision_layer == 2
		and main._player.collision_mask == 1
		and main._player.is_physics_processing(),
		[main._revealed, main._player.process_mode,
			main._player.collision_layer,
			main._player.collision_mask])
	await create_timer(0.25).timeout
	check("control status and HoT resume at reveal",
		main._player_health.health < 50.0
		and main._meat_hot_left < hot_left,
		[main._player_health.health, main._meat_hot_left])
	clear_status(se)
	main._meat_hot_left = 0.0
	main._player_health.health = 50.0
	main._health = 50.0
	main._touch.stick = Vector2(0, -1)
	main._process(0.016)
	check("control movement resumes at reveal",
		main._player.move_input.length() > 0.5,
		main._player.move_input)
	main._touch.stick = Vector2.ZERO

	# Skyhook: live pull teleports (control); a pull
	# armed before the boundary must not teleport the
	# player to the old act anchor after reveal.
	main._reset_run(false)
	main._start_run("climber")
	finish_transition(main)
	for i in 10:
		await physics_frame
	main._level = 7
	foe = main._rivals[0]
	entry = main._meta.rival_state.get(foe.rival_name, {})
	entry["disposition"] = "enemy"
	main._meta.rival_state[foe.rival_name] = entry
	foe.alive = true
	if foe.brain:
		foe.brain.enabled = false
	foe.set_physics_process(false)
	foe.velocity = Vector3.ZERO
	foe.global_position = main._player.global_position \
		+ main._player.facing * 8.0
	main._player._dash_cooldown = 0.0
	check("control skyhook arms live",
		main._zephyr_skyhook())
	await create_timer(0.75).timeout
	check("control skyhook pull lands live",
		main._player.global_position.distance_to(
			foe.global_position) < 3.0,
		[main._player.global_position,
			foe.global_position])
	foe.global_position = main._player.global_position \
		+ main._player.facing * 8.0
	main._player._dash_cooldown = 0.0
	check("skyhook re-arms before boundary",
		main._zephyr_skyhook())
	main._begin_act_transition(1)
	build_transition(main)
	var spawn_pos: Vector3 = main._player.global_position
	await create_timer(0.75).timeout
	check("old-act skyhook never teleports",
		main._player.global_position.distance_to(
			spawn_pos) < 0.5
		and not main._player.grappling,
		[main._player.global_position, spawn_pos])
	finish_transition(main)
	check("skyhook transition reveals clean",
		main._revealed
		and main._player.process_mode
			== Node.PROCESS_MODE_PAUSABLE)

	# Adjacent named gaps: aim, rocket, hearth,
	# rival blink, save-clean unknowns.
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 10:
		await physics_frame
	var friend: Node3D = main._rivals[0]
	var enemy: Node3D = main._rivals[1]
	for rival in [friend, enemy]:
		var e: Dictionary = main._meta.rival_state.get(
			rival.rival_name, {})
		e["disposition"] = "friend" if rival == friend \
			else "enemy"
		main._meta.rival_state[rival.rival_name] = e
		rival.alive = true
		rival.set_physics_process(false)
		rival.velocity = Vector3.ZERO
	friend.global_position = main._player.global_position \
		+ Vector3(1, 0, 0)
	enemy.global_position = main._player.global_position \
		+ Vector3(2, 0, 1.5)
	main._player.facing_yaw = -PI / 2.0
	main._player_aim(main._best_weapon(), Vector3(1, 0, 0))
	check("aim snap spares friendly teammate",
		main._player.facing_yaw < -1.9,
		main._player.facing_yaw)
	var beast: Node3D = null
	for creature in main._creatures:
		if creature.kind == "beast":
			beast = creature
			break
	if beast == null and not main._creatures.is_empty():
		beast = main._creatures[0]
		beast.kind = "beast"
	beast.alive = true
	beast.set_meta("charmed", true)
	check("charmed beast not a player foe",
		beast not in main._foe_candidates(main._player))
	beast.set_meta("charmed", false)
	check("control uncharmed beast is a player foe",
		beast in main._foe_candidates(main._player))

	main._reset_run(false)
	main._start_run("bomber")
	finish_transition(main)
	for i in 10:
		await physics_frame
	main._level = 3
	main._player._dash_cooldown = 0.0
	main._player.move_input = Vector2.ZERO
	main._on_dash()
	# Direct physics step: main _process multiplying
	# velocity after the fact must not fake the speed.
	main._player._physics_process(1.0 / 60.0)
	var rocket_speed := Vector2(
		main._player.velocity.x,
		main._player.velocity.z).length()
	check("rocket dash speed is real in physics",
		rocket_speed > 16.0 * main._player.dash_speed_mult,
		[rocket_speed, main._player.dash_speed_mult])

	main._reset_run(false)
	main._start_run("healer")
	finish_transition(main)
	for i in 10:
		await physics_frame
	main._level = 3
	main._player_health.health = 10.0
	main._health = 10.0
	main._player._dash_cooldown = 0.0
	main._on_dash()
	check("hearth heal reads heal_mult",
		main._player_health.health > 10.0
			+ main._max_health * 0.20 * 1.4,
		[main._player_health.health, main._max_health])

	# Rival Hyperion blink cannot cross a structure.
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	for i in 10:
		await physics_frame
	var sol: Node3D = main._rivals[0]
	var se2: Dictionary = main._meta.rival_state.get(
		sol.rival_name, {})
	se2["disposition"] = "enemy"
	main._meta.rival_state[sol.rival_name] = se2
	sol.alive = true
	sol.set_meta("level", 3)
	sol.global_position = Vector3(0, 1, 0)
	main._player.global_position = Vector3(-2, 1, 0)
	main._structure_anchors = [Vector2(4, 0)]
	main._rival_kit_hooks_cache.clear()
	var RivalKit := preload(
		"res://addons/rival_class_abilities/rival_class_abilities.gd")
	RivalKit.fire(sol, "starfall", main._rival_kit_hooks())
	check("rival Hyperion blink stops at structure",
		Vector2(sol.global_position.x, sol.global_position.z).length() < 0.5,
		sol.global_position)
	main._structure_anchors = []
	main._rival_kit_hooks_cache.clear()
	RivalKit.fire(sol, "starfall", main._rival_kit_hooks())
	check("control rival blink travels when clear",
		sol.global_position.x > 6.0, sol.global_position)

	var MetaScript := preload("res://game/meta.gd")
	var meta2 = MetaScript.new()
	var now_unix := int(Time.get_unix_time_from_system())
	meta2.apply_parsed({
		"farm_wipe_v": 2,
		"starter_first_seen_unix": now_unix + 86400 * 30,
		"crop_stock": {"berry": 2, "swift_mint": 3,
			"spice": 1, "ironwood_seed": 1,
			"heartwood_seed": 1, "junk_crop": 99},
		"seed_stock": {"herb": 4, "junk_seed": 99},
		"seed_affix_tier": {"herb": 2, "junk_seed": 9},
		"owned_cartridges": ["pellet_maze", "pond_hopper",
			"junk_cart", "pellet_maze"],
	}, 12345)
	check("starter first seen future clamps to now",
		meta2.starter_first_seen_unix <= now_unix
		and meta2.starter_first_seen_unix > now_unix - 60,
		[meta2.starter_first_seen_unix, now_unix])
	check("unknown stock ids clean, known survive",
		int(meta2.crop_stock.get("berry", 0)) == 2
		and int(meta2.crop_stock.get("swift_mint", 0)) == 3
		and int(meta2.crop_stock.get("spice", 0)) == 1
		and int(meta2.crop_stock.get("ironwood_seed", 0)) == 1
		and int(meta2.crop_stock.get("heartwood_seed", 0)) == 1
		and not meta2.crop_stock.has("junk_crop")
		and int(meta2.seed_stock.get("herb", 0)) == 4
		and not meta2.seed_stock.has("junk_seed")
		and not meta2.seed_affix_tier.has("junk_seed")
		and meta2.owned_cartridges == ["pellet_maze", "pond_hopper"],
		[meta2.crop_stock, meta2.seed_stock,
			meta2.seed_affix_tier, meta2.owned_cartridges])

	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
