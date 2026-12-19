extends SceneTree
## SG8-24 burst pool + A-pose, SG8-22 string-pin ratchet.
## Behavior only: this pin reads no shipped source text. The
## ratchet counts text-assertion patterns in other pins and
## fails if the total grows past tests/string_pin_budget.txt;
## converting a text pin to behavior lowers the budget in the
## same landing, never raises it to green a red.
## Run: godot --headless -s tests/test_burst_apose_string_ratchet.gd
const VfxPool := preload("res://addons/anim/vfx_pool.gd")
const LimbAnim := preload("res://addons/anim/limb_anim.gd")
var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

## Count text-assertion patterns in one pin's source. Needles
## are built in pieces so this file does not count itself.
static func string_pin_count(text: String) -> int:
	var needle := "." + "contains" + "("
	var count := text.count(needle)
	var re := RegEx.new()
	re.compile("\\bin\\s+\\w+_text\\b")
	count += re.search_all(text).size()
	return count

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	# Burst tiers: spark exact, big moment bigger, ceiling exact.
	check("burst spark exact big tiered ceiling",
		VfxPool.burst_amount(10) == 10
		and VfxPool.burst_amount(24) == 24
		and VfxPool.burst_amount(36) == 30
		and VfxPool.burst_amount(64) == 44
		and VfxPool.burst_amount(80) == 48
		and VfxPool.burst_amount(1000) == 48
		and VfxPool.burst_amount(1) == 4)
	var monotonic := true
	var prev := 0
	for amount in range(1, 201):
		var spawned: int = VfxPool.burst_amount(amount)
		if spawned < prev:
			monotonic = false
		prev = spawned
	check("burst amount monotonic bounded budget",
		monotonic and prev == VfxPool.AMOUNT_MAX
		and int(VfxPool.CAPS["burst"]) * VfxPool.AMOUNT_MAX == 576)
	# Priority cap: sparks never kill a live explosion.
	var pool: Node = VfxPool.new()
	root.add_child(pool)
	for i in int(VfxPool.CAPS["burst"]):
		pool.burst(Vector3(i, 0, 0), Color.RED, 80, 8.0)
	var dropped: Variant = pool.burst(Vector3.ZERO, Color.BLUE, 10, 4.0)
	var st: Dictionary = pool.stats()
	check("spark dropped at full big pool",
		dropped == null and int(st["dropped"]) == 1
		and int(st["live_burst"]) == int(VfxPool.CAPS["burst"])
		and int(st["live_amount"]) == 576, st)
	var big: Variant = pool.burst(Vector3.ZERO, Color.GOLD, 80, 9.0)
	st = pool.stats()
	check("big burst recycles at cap",
		big != null and int(st["recycled"]) == 1
		and int(st["live_burst"]) == int(VfxPool.CAPS["burst"]), st)
	# Small live bursts are the victims, not the big ones.
	var pool2: Node = VfxPool.new()
	root.add_child(pool2)
	for i in int(VfxPool.CAPS["burst"]):
		pool2.burst(Vector3(i, 0, 0), Color.RED, 10, 4.0)
	pool2.burst(Vector3.ZERO, Color.GOLD, 80, 9.0)
	st = pool2.stats()
	check("big burst evicts spark not explosion",
		int(st["live_amount"]) == 11 * 10 + 48
		and int(st["dropped"]) == 0, st)
	# clear_live retires everything hidden, nodes reused after.
	var before_children: int = pool2.get_child_count()
	pool2.clear_live()
	st = pool2.stats()
	var reused: Variant = pool2.burst(Vector3.ZERO, Color.GREEN, 20, 5.0)
	check("clear live hides and reuses",
		int(st["live"]) == 0 and int(st["cleared"]) > 0
		and reused != null
		and pool2.get_child_count() == before_children,
		[st, before_children, pool2.get_child_count()])
	# Ring cap and XZ growth through the same pool.
	var pool3: Node = VfxPool.new()
	root.add_child(pool3)
	var ring_node: Variant = null
	for i in 40:
		ring_node = pool3.ring(Vector3.ZERO, Color.CYAN, 5.0)
	st = pool3.stats()
	pool3.tick(0.2)
	check("ring capped grows XZ thin",
		int(st["live_ring"]) == int(VfxPool.CAPS["ring"])
		and ring_node.scale.x > 1.0 and ring_node.scale.y < 0.5,
		[st, ring_node.scale])
	# Main wiring is behavior, not a preload grep: a burst in
	# the real scene creates the pool and lands in its stats,
	# stealth suppression creates nothing new, cleanup clears.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._burst(Vector3.ZERO, Color.RED, 80, 8.0)
	main._ring(Vector3.ZERO, Color.RED, 5.0)
	st = main._ensure_vfx_pool().stats()
	check("main burst ring land in vfx pool",
		int(st["live_burst"]) == 1 and int(st["live_amount"]) == 48
		and int(st["live_ring"]) == 1, st)
	main._suppress_relic_vfx = true
	main._burst(Vector3.ZERO, Color.RED, 80, 8.0)
	main._ring(Vector3.ZERO, Color.RED, 5.0)
	main._suppress_relic_vfx = false
	st = main._ensure_vfx_pool().stats()
	check("stealth suppresses burst and ring",
		int(st["live_burst"]) == 1 and int(st["live_ring"]) == 1, st)
	main._cleanup_between_acts_transients_only()
	st = main._ensure_vfx_pool().stats()
	check("act cleanup clears vfx pool live",
		int(st["live"]) == 0, st)
	# A-pose: creator rest_rot_z survives pose() idle and
	# moving, reset_pose restores it exactly.
	var anim: Node = LimbAnim.new()
	root.add_child(anim)
	var rig := Node3D.new()
	root.add_child(rig)
	var arms := {}
	for side in ["L", "R"]:
		var arm := Node3D.new()
		arm.name = "Arm" + side
		arm.position = Vector3(-0.4 if side == "L" else 0.4, 1.4, 0)
		arm.set_meta("rest", arm.position)
		arm.set_meta("rest_rot_z", -0.19 if side == "L" else 0.19)
		rig.add_child(arm)
		arms[side] = arm
	for leg_name in ["LegL", "LegR"]:
		var leg := Node3D.new()
		leg.name = leg_name
		leg.set_meta("rest", Vector3.ZERO)
		rig.add_child(leg)
	anim.rig = rig
	anim.pose(0.0, 0.0, "punch", 1.0, false, false)
	check("idle arms keep A pose rest plus breath",
		absf(arms["L"].rotation.z - (-0.25)) < 0.001
		and absf(arms["R"].rotation.z - 0.25) < 0.001,
		[arms["L"].rotation.z, arms["R"].rotation.z])
	anim.pose(5.0, 0.0, "punch", 1.0, false, false)
	check("moving arms keep A pose rest not vertical",
		absf(arms["L"].rotation.z - (-0.19)) < 0.001
		and absf(arms["R"].rotation.z - 0.19) < 0.001,
		[arms["L"].rotation.z, arms["R"].rotation.z])
	arms["L"].rotation.z = 0.0
	arms["R"].rotation.z = 0.0
	anim.reset_pose()
	check("reset pose restores A pose rest",
		absf(arms["L"].rotation.z - (-0.19)) < 0.001
		and absf(arms["R"].rotation.z - 0.19) < 0.001,
		[arms["L"].rotation.z, arms["R"].rotation.z])
	# String-pin ratchet: counter positive control first, so a
	# blind counter cannot pass as zero.
	var sample := "x" + "." + "contains" + "(y) and z in main" \
		+ "_text and w not in farm" + "_text"
	check("ratchet counter positive control",
		string_pin_count(sample) == 3, string_pin_count(sample))
	var total := 0
	var files := 0
	var dir := DirAccess.open("res://tests")
	for file_name in dir.get_files():
		if file_name.begins_with("test_") \
				and file_name.ends_with(".gd"):
			files += 1
			total += string_pin_count(FileAccess.get_file_as_string(
				"res://tests/" + file_name))
	var budget := int(FileAccess.get_file_as_string(
		"res://tests/string_pin_budget.txt").strip_edges())
	check("string pin total within budget",
		files > 400 and total > 0 and total <= budget,
		[files, total, budget])
	check("string pin budget is a ratchet not a ceiling raise",
		budget > 0 and budget <= 788, budget)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
