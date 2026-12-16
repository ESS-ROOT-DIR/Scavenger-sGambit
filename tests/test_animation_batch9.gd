extends SceneTree
## Animation batch 9 pins: shrine draft card reveal.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch9.gd

const DraftReveal := preload("res://addons/anim/draft_reveal.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var reveal: Node = DraftReveal.new()
	root.add_child(reveal)
	var order: Array = []
	reveal.card_revealed.connect(func(i: int) -> void: order.append(i))
	var dismissed_count := [0]
	reveal.dismissed.connect(func() -> void: dismissed_count[0] += 1)

	reveal.start(3)
	check("first card reveals first", order == [0], order)
	check("pick refused during stagger", not reveal.pick(1))
	reveal.tick(0.2)
	check("cards stagger in order", order == [0, 1], order)
	check("later card still fading", reveal.alpha(2) == 0.0
		and reveal.alpha(0) > 0.0, [reveal.alpha(0), reveal.alpha(2)])
	reveal.tick(1.0)
	check("all cards revealed", reveal.all_revealed() and order == [0, 1, 2], order)
	check("cards full alpha", reveal.alpha(2) == 1.0)

	# Hover lift.
	reveal.set_hover(1)
	check("hover lifts card", reveal.lift(1) > reveal.lift(0),
		[reveal.lift(0), reveal.lift(1)])
	check("hover scales card", reveal.card_scale(1) > reveal.card_scale(0))

	# Pick pulses then dismisses.
	check("pick accepted after reveal", reveal.pick(1))
	check("second pick refused", not reveal.pick(0))
	reveal.tick(0.16)
	check("picked card pulses bigger", reveal.card_scale(1) > 1.08,
		reveal.card_scale(1))
	check("not dismissed during pulse", dismissed_count[0] == 0)
	reveal.tick(0.5)
	check("dismissed after pulse", reveal.done() and dismissed_count[0] == 1,
		reveal.stats())
	check("cards fade out", reveal.alpha(0) < 0.05, reveal.alpha(0))

	# Reduced motion instant reveal and dismiss.
	var instant: Node = DraftReveal.new()
	root.add_child(instant)
	instant.reduced_motion = true
	instant.start(3)
	check("reduced motion instant reveal", instant.all_revealed()
		and instant.alpha(2) == 1.0, instant.stats())
	check("reduced motion pick instant dismiss",
		instant.pick(2) and instant.done(), instant.stats())

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
