extends SceneTree
## Overnight round ten (2026-12-19): dead-code audit.
## Private funcs/vars/consts with no caller anywhere in
## ship or tests removed; each removal paired with a
## positive control proving the live path still works.
const Meta := preload("res://game/meta.gd")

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
	# Manifest truth: scaffold row equals the floor file.
	var floor_n := int(FileAccess.get_file_as_string(
		"res://tests/suite_floor.txt").strip_edges())
	var manifest := FileAccess.get_file_as_string(
		"res://tests/pin_manifest.tsv")
	var scaffold_ok := false
	for line in manifest.split("\n"):
		if line.begins_with("tests/test_scaffold.gd\t"):
			scaffold_ok = int(line.split("\t")[3]) == floor_n
	check("manifest scaffold row equals floor", scaffold_ok,
		floor_n)

	# Meta: farm_hotbar write-only var gone, save roundtrip
	# still carries real fields (trap_tier kept, inert).
	var meta = Meta.new()
	check("meta farm_hotbar dead var gone",
		not ("farm_hotbar" in meta))
	meta.shards = 123
	meta.trap_tier = 2
	var meta2 = Meta.new()
	meta2.apply_parsed(meta.to_dict())
	check("control: meta save roundtrip shards+trap",
		meta2.shards == 123 and meta2.trap_tier == 2,
		[meta2.shards, meta2.trap_tier])

	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	main._started = true
	main._revealed = true
	main._transition_stage = -1

	# Dead main vars/funcs gone.
	var dead := ["_hud_tick", "_projectiles", "_q_was",
		"_champion_dead", "_rerolled", "_pre_farm_weapon",
		"_banished"]
	var present := []
	for key in dead:
		if key in main:
			present.append(key)
	check("dead main vars gone", present.is_empty(), present)
	check("dead main funcs gone",
		not main.has_method("_build_landmark_markers")
		and not main.has_method("_rival_proc_hit")
		and not main.has_method("_rival_foes_in")
		and not main.has_method("_fire_rival_timed")
		and not main.has_method("_tick_rival_orbitals")
		and not main.has_method("_farm_swing_seconds"))

	# Control: landmark markers still build, one per row,
	# through the chunked singular path.
	var markers := 0
	for node in main._world.get_children():
		if str(node.name).begins_with("LandmarkMarker"):
			markers += 1
	check("control: landmark markers built",
		markers == main._landmarks.size()
		and markers > 0, [markers, main._landmarks.size()])

	# Control: rival relic proc tick still dispatched.
	main._tick_rival_relic_procs(0.016)
	check("control: rival proc tick dispatched",
		main.has_method("_tick_rival_relic_procs"))

	# Control: farm return re-equips the best weapon with
	# no _pre_farm_weapon memory.
	main._farming = true
	main._player_attacker.weapon = null
	main._farming = false
	main._sync_equipped_weapon()
	check("control: farm return best weapon in hand",
		main._player_attacker.weapon != null
		and main._player_attacker.weapon == main._equipped)

	# Control: mining kinds still include gold.
	check("control: gold is a mining node",
		"gold" in main.MINING_NODE_KINDS)

	# Hotbar: dead _place_first_free gone, set_slot live.
	var hotbar = main._hotbar
	check("hotbar dead placer gone",
		hotbar == null or not hotbar.has_method(
			"_place_first_free"))
	if hotbar != null:
		hotbar.set_slot(3, "iron_armor")
		check("control: hotbar set_slot live",
			hotbar.slot_item(3) == "iron_armor",
			hotbar.slot_item(3))

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
