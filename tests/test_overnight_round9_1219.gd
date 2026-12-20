extends SceneTree
## Overnight round nine (2026-12-19): write-only metas,
## low guards, skyhook modular extraction. Every check
## pairs the thing that must stop with a positive control
## that must still work.
const Meta := preload("res://game/meta.gd")
const ClassWeapons := preload("res://game/class_weapons.gd")
const PlayerScript := preload("res://game/player.gd")

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0:
			break
		main._tick_act_transition(0.04)

func _init() -> void:
	# --- Low guard: shard earn never drains (gold/gems
	# already guarded; shards were the odd one out).
	var meta = Meta.new()
	meta.shards = 100
	meta.earn(-40)
	check("earn negative shards no drain", meta.shards == 100,
		meta.shards)
	meta.earn(25)
	check("control: earn positive shards pays",
		meta.shards == 125, meta.shards)

	# --- Low guard: armor reduction never returns a
	# negative (a heal wearing damage clothes).
	check("reduced negative damage floors zero",
		ClassWeapons.reduced(-10.0, 2) == 0.0
		and ClassWeapons.blast_reduced(-10.0,
			"iron_armor") == 0.0)
	check("control: reduced positive damage still cuts",
		ClassWeapons.reduced(100.0, 4) < 100.0
		and ClassWeapons.reduced(100.0, 4) > 0.0
		and ClassWeapons.blast_reduced(100.0,
			"iron_armor") == 75.0)

	# --- Skyhook toolkit: cone pick, friend/behind/close
	# skipped, anchor standoff toward the player.
	var kit_path := "res://addons/skyhook_toolkit/skyhook_toolkit.gd"
	check("skyhook toolkit exists",
		ResourceLoader.exists(kit_path))
	if ResourceLoader.exists(kit_path):
		var kit = load(kit_path)
		var origin := Vector3.ZERO
		var yaw := atan2(-1.0, 0.0) # facing +x
		var near := Node3D.new()
		near.position = Vector3(6, 0, 0)
		var far := Node3D.new()
		far.position = Vector3(12, 0, 0)
		var behind := Node3D.new()
		behind.position = Vector3(-6, 0, 0)
		var close := Node3D.new()
		close.position = Vector3(2, 0, 0)
		var friend := Node3D.new()
		friend.position = Vector3(4, 0, 0)
		for n in [near, far, behind, close, friend]:
			root.add_child(n)
		await process_frame
		var picked: Node3D = kit.pick_target(origin, yaw,
			[far, behind, close, friend, near],
			func(b: Node3D) -> bool: return b == friend)
		check("skyhook picks nearest foe in cone",
			picked == near, picked)
		var anchor: Vector3 = kit.anchor_for(origin,
			Vector3(10, 0, 0), 1.2, 0.5)
		check("skyhook anchor stands off toward player",
			anchor.distance_to(Vector3(8.8, 0.5, 0)) < 0.01,
			anchor)
		check("skyhook anchor zero-length guard",
			kit.anchor_for(origin, origin, 1.2, 0.5)
				== Vector3(0, 0.5, 0))
		for n in [near, far, behind, close, friend]:
			n.free()

	# --- Grapple stale meta: a plain dash after any
	# grapple is a plain dash (0.18), never 0.6 forever.
	var player = PlayerScript.new()
	root.add_child(player)
	await process_frame
	player.dash_up_walls = false
	player.set_meta("grapple_anchor", Vector3(5, 2, 0))
	player._dash_cooldown = 0.0
	player.press_dash()
	check("plain dash after grapple is plain length",
		absf(player._dash_left - 0.18) < 0.001,
		player._dash_left)
	player.free()

	# --- Main: dead metas gone, low guards, mirror meta.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("climber")
	finish_transition(main)
	main._started = true
	main._revealed = true
	main._transition_stage = -1
	check("dead HUD metas not written",
		not main.has_meta("portrait_node")
		and not main.has_meta("unit_frame_class")
		and not main.has_meta("unit_frame_nodes"))
	# Dead flow metas: exercise the writers, none stamp.
	main._show_nemesis_offer()
	main._ensnare_animation(main._player, true)
	main._class_id = "monk"
	main._tick_monk_landing(0.016)
	main._class_id = "climber"
	var dead_keys := ["nemesis_offer", "nemesis_choice",
		"nemesis_identity", "nemesis_premium",
		"nemesis_reward", "ensnared_until",
		"monk_was_airborne", "skyhook_target"]
	var stamped := []
	for key in dead_keys:
		if main.has_meta(key) or main._player.has_meta(key):
			stamped.append(key)
	for node in main._nodes:
		if is_instance_valid(node) \
				and node.has_meta("act_seed_kind"):
			stamped.append("act_seed_kind")
			break
	check("dead flow metas not written", stamped.is_empty(),
		stamped)
	# Skyhook still pulls Zephyr, dash length grapple.
	main._level = 7
	main._recompute_stats(false)
	var foe: Node3D = main._rivals[0]
	main._player.global_position = Vector3.ZERO
	main._player.facing_yaw = atan2(-1.0, 0.0)
	foe.global_position = Vector3(10, 0, 0)
	main._rival_entry(foe.rival_name)["disposition"] = "enemy"
	main._player._dash_cooldown = 0.0
	var foe_at := foe.global_position
	var sky_ok: bool = main._zephyr_skyhook()
	check("control: skyhook pulls zephyr foe unmoved",
		sky_ok and foe.global_position == foe_at
		and absf(main._player._dash_left - 0.6) < 0.001
		and main._player._dash_dir.x > 0.5,
		[sky_ok, main._player._dash_left])
	# XP low guards.
	var xp_before: int = main._xp
	main._collect_xp(-5)
	check("collect xp negative no drain",
		main._xp == xp_before, main._xp)
	var orbs_before: int = main._xp_orbs.size()
	main._gain_xp(-5, Vector3.ZERO)
	check("gain xp negative spawns no orb",
		main._xp_orbs.size() == orbs_before)
	main._gain_xp(5, Vector3.ZERO)
	check("control: gain xp positive spawns orb",
		main._xp_orbs.size() == orbs_before + 1)
	# Shard earn low guard, rival source included.
	var shards_before: int = main._meta.shards
	main._earn_shards(-5, "node")
	main._earn_shards(-5, "rival:Iris")
	check("earn shards negative pays nothing",
		main._meta.shards == shards_before,
		[shards_before, main._meta.shards])
	# Mirror identity reads the meta, not the name string.
	check("mirror helper exists", main.has_method("_is_mirror"))
	if main.has_method("_is_mirror"):
		var mirror: Node3D = main._rivals[1]
		mirror.become_mirror(main._meta.vessel_data, "shield")
		mirror.rival_name = "Renamed"
		check("mirror meta survives rename",
			main._is_mirror(mirror)
			and not main._is_mirror(main._rivals[2]))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
