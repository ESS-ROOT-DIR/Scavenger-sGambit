extends SceneTree
## CC animations (Micheal 2026-12-19): stunned, slowed,
## rooted visible on player and rivals, no word labels.
## Stars orbit, vine coils climb, slow ring drags; expiry
## hides, clean bodies stay clean (positive control).
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func cc(body: Node, part: String) -> bool:
	var root := body.get_node_or_null("CCVisuals")
	if root == null or not root.visible:
		return false
	var node := root.get_node_or_null(part)
	return node != null and node.visible
func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._reset_run(false)
	main._start_run("archer")
	finish_transition(main)
	var r0: Node3D = main._rivals[0]
	var r1: Node3D = main._rivals[1]
	var r2: Node3D = main._rivals[2]
	# Stunned rival: stars. Rooted player: coils.
	# Slowed rival: ring. Clean rival: nothing.
	r0.set_meta("stun_left", 2.0)
	main._player.set_meta("slow_left", 5.0)
	main._player.set_meta("slow_amount", 0.9)
	main._player.set_meta("slow_decay", true)
	r1.set_meta("slow_left", 2.0)
	r1.set_meta("slow_amount", 0.5)
	r1.set_meta("slow_decay", false)
	main._tick_creatures(0.016)
	check("stunned rival stars visible", cc(r0, "StunStars"))
	check("rooted player coils visible",
		cc(main._player, "RootCoils"))
	check("slowed rival ring visible", cc(r1, "SlowRing"))
	check("control: clean rival no CC visual",
		not cc(r2, "StunStars") and not cc(r2, "RootCoils")
		and not cc(r2, "SlowRing"))
	check("root is not slow ring, slow is not coils",
		not cc(main._player, "SlowRing")
		and not cc(r1, "RootCoils"))
	# Animation moves: stars orbit with time.
	var CCVisuals = load("res://addons/cc_visuals/cc_visuals.gd")
	CCVisuals.update(r0, 1.0)
	var rot_a: float = r0.get_node("CCVisuals/StunStars").rotation.y
	CCVisuals.update(r0, 1.5)
	var rot_b: float = r0.get_node("CCVisuals/StunStars").rotation.y
	check("stun stars orbit", rot_b > rot_a, [rot_a, rot_b])
	# Expiry hides everything, same clocks movement reads.
	r0.set_meta("stun_left", 0.0)
	main._player.set_meta("slow_left", 0.0)
	r1.set_meta("slow_left", 0.0)
	main._tick_creatures(0.016)
	check("expiry hides CC visuals",
		not cc(r0, "StunStars")
		and not cc(main._player, "RootCoils")
		and not cc(r1, "SlowRing"))
	# Rope-strength slow also reads as root on a rival.
	r2.set_meta("slow_left", 2.0)
	r2.set_meta("slow_amount", 0.9)
	r2.set_meta("slow_decay", false)
	main._tick_creatures(0.016)
	check("rope root coils on rival", cc(r2, "RootCoils"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
