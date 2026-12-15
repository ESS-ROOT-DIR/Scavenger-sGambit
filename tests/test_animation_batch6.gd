extends SceneTree
## Animation batch 6 pins: VFX pool reuse/cap/expiry, ring XZ rule.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch6.gd

const VfxPool := preload("res://addons/anim/vfx_pool.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var pool: Node = VfxPool.new()
	root.add_child(pool)
	await process_frame

	# Ring XZ rule.
	var s0: Vector3 = VfxPool.ring_scale(5.0, 0.0)
	var s1: Vector3 = VfxPool.ring_scale(5.0, 1.0)
	check("ring grows in XZ", s1.x > s0.x and s1.z > s0.z, [s0, s1])
	check("ring thickness stays thin", s0.y == s1.y and s1.y < 0.5, [s0.y, s1.y])
	check("ring reaches radius", absf(s1.x - 5.0) < 0.001, s1.x)

	# Burst expiry frees, next burst reuses the same node.
	var first: Node3D = pool.burst(Vector3.ZERO, Color.RED, 20, 5.0)
	check("first burst is a miss", pool.stats()["misses"] == 1, pool.stats())
	pool.tick(1.0)
	check("burst expires", pool.stats()["expired"] == 1 and pool.stats()["live"] == 0,
		pool.stats())
	var second: Node3D = pool.burst(Vector3.ONE, Color.BLUE, 20, 5.0)
	check("reuse actually happens", second == first and pool.stats()["hits"] == 1,
		pool.stats())
	check("reused burst reconfigures", second.amount == 20
		and second.process_material.color == Color.BLUE)

	# Ring lifecycle and fade.
	var ring_node: Node3D = pool.ring(Vector3.ZERO, Color.GOLD, 4.0)
	pool.tick(0.2)
	check("ring expands XZ only", ring_node.scale.x > 1.0 and ring_node.scale.y < 0.5,
		ring_node.scale)
	pool.tick(0.3)
	check("ring expires hidden", not ring_node.visible and pool.stats()["live"] == 1,
		pool.stats())

	# Cap recycles oldest instead of allocating past cap.
	var pool2: Node = VfxPool.new()
	root.add_child(pool2)
	await process_frame
	var nodes: Array = []
	for i in 20:
		nodes.append(pool2.burst(Vector3(i, 0, 0), Color.RED, 10, 4.0))
	var st: Dictionary = pool2.stats()
	check("burst cap holds", st["live"] <= VfxPool.CAPS["burst"], st)
	check("cap recycles oldest", st["recycled"] == 20 - VfxPool.CAPS["burst"], st)
	check("allocations capped", st["misses"] == VfxPool.CAPS["burst"], st)
	var unique := {}
	for node in nodes:
		unique[node.get_instance_id()] = true
	check("recycled nodes are reused instances",
		unique.size() == VfxPool.CAPS["burst"], unique.size())

	# Explicit release returns to free list.
	var pool3: Node = VfxPool.new()
	root.add_child(pool3)
	await process_frame
	var held: Node3D = pool3.ring(Vector3.ZERO, Color.CYAN, 3.0)
	pool3.release(held)
	check("release frees ring", pool3.stats()["free_ring"] == 1
		and pool3.stats()["released"] == 1, pool3.stats())
	var again: Node3D = pool3.ring(Vector3.ONE, Color.CYAN, 3.0)
	check("released ring reused", again == held)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
