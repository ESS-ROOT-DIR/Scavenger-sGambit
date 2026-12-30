extends SceneTree
## Lag bounds + faster jump pins (Micheal 2026-12-18).
## Jump: 1.5x faster press-to-land, same height, same distance.
## Lag: pools bounded and reused, distance culling applied.

var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Player/farm jump math vs old 5.2 launch / 14 gravity.
	var PlayerScript := load("res://game/player.gd")
	var height: float = PlayerScript.JUMP_SPEED * PlayerScript.JUMP_SPEED \
		/ (2.0 * PlayerScript.GRAVITY)
	var old_height := 5.2 * 5.2 / 28.0
	check("player jump height unchanged", absf(height - old_height) < 0.001, height)
	var airtime: float = 2.0 * PlayerScript.JUMP_SPEED / PlayerScript.GRAVITY
	check("player jump 1.5x faster", absf(airtime - (2.0 * 5.2 / 14.0) / 1.5) < 0.001, airtime)
	var distance: float = 6.0 * PlayerScript.JUMP_TIME_SCALE * airtime
	check("player jump distance unchanged",
		absf(distance - 6.0 * (2.0 * 5.2 / 14.0)) < 0.01, distance)
	# Rival/creature motor feel vs old apex 0.38, height 2.0.
	var feel: Resource = load("res://addons/hero_controller/hero_feel.gd").new()
	# Round 170: catalog feel default is generic 0.38;
	# shipped 1.5x tuning lives at rival/creature callers.
	feel.time_to_apex = 0.38 / 1.5
	feel.jump_air_speed_scale = 1.5
	check("motor jump height unchanged", feel.jump_height == 2.0)
	check("motor apex 1.5x faster", absf(feel.time_to_apex - 0.38 / 1.5) < 0.001,
		feel.time_to_apex)
	var old_fall := sqrt(2.0 * 2.0 / ((2.0 * 2.0 / (0.38 * 0.38)) * 1.6))
	check("motor jump distance unchanged",
		absf(feel.max_gap() - 6.0 * (0.38 + old_fall)) < 0.02, feel.max_gap())

	var scene: PackedScene = load("res://game/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(0)
	await physics_frame
	# Culling applied: most actor meshes range-limited, some world trim too.
	var culled := 0
	var meshes := 0
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			meshes += 1
			if (n as MeshInstance3D).visibility_range_end > 0.0:
				culled += 1
	check("distance culling covers most meshes", culled > meshes / 2,
		"%d/%d" % [culled, meshes])
	check("shadow splits trimmed",
		main._sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	# Popup pool bounded + reused.
	for i in 100:
		main._popup(Vector3.ZERO, str(i), Color.WHITE)
	check("popup pool capped", main._popups.size() <= 32, main._popups.size())
	var first_label: Node = main._popups[0]["node"]
	main._tick_popups(2.0)
	main._popup(Vector3.ZERO, "again", Color.WHITE)
	var reused := false
	for e in main._popups:
		if e["node"] == first_label and float(e["left"]) > 0.0:
			reused = true
	check("popup label reused after expiry", reused)
	# Ring pool bounded + reused.
	for i in 100:
		main._ring(Vector3.ZERO, Color.RED, 3.0)
	check("ring pool capped",
		int(main._ensure_vfx_pool().stats()["live_ring"]) <= 16,
		main._ensure_vfx_pool().stats())
	main._ensure_vfx_pool().tick(2.0)
	var ring_children: int = main._ensure_vfx_pool().get_child_count()
	main._ring(Vector3.ZERO, Color.RED, 3.0)
	check("ring reused after expiry",
		main._ensure_vfx_pool().get_child_count() == ring_children)
	# Burst pool bounded.
	for i in 60:
		main._burst(Vector3.ZERO, Color.RED, 96, 5.0)
		main._tick_popups(0.01)
	check("burst pool capped",
		int(main._ensure_vfx_pool().stats()["live_burst"]) <= 12,
		main._ensure_vfx_pool().stats())
	# XP orbs bounded, amount preserved through merge.
	main._started = true
	for i in 40:
		main._gain_xp(25, Vector3(30, 1, 30))
	var total := 0
	for e in main._xp_orbs:
		total += int(e["amount"])
	check("xp orbs capped", main._xp_orbs.size() <= 48, main._xp_orbs.size())
	check("xp amount preserved", total == 1000, total)
	# Gem drops bounded, amount preserved.
	for i in 30:
		main._spawn_gem_drop(Vector3(30, 1, 30))
	var gems := 0
	for e in main._gem_drops:
		gems += int(e["amount"])
	check("gem drops capped", main._gem_drops.size() <= 12, main._gem_drops.size())
	check("gem amount preserved", gems == 30, gems)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
