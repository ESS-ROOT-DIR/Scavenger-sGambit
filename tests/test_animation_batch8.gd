extends SceneTree
## Animation batch 8 pins: summary reveal timeline.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch8.gd

const SummaryTimeline := preload("res://addons/anim/summary_timeline.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var timeline: Node = SummaryTimeline.new()
	root.add_child(timeline)
	var order: Array = []
	timeline.step_revealed.connect(func(id: String) -> void: order.append(id))
	var finish_count := [0]
	timeline.finished.connect(func() -> void: finish_count[0] += 1)

	check("not running before start", not timeline.running()
		and not timeline.buttons_ready())
	timeline.start(false)
	check("title reveals first", order == ["title"], order)
	check("buttons not ready early", not timeline.buttons_ready())
	timeline.tick(0.6)
	check("rows reveal in order", order == ["title", "acts", "kills"], order)
	check("alpha eases mid-step", timeline.alpha("kills") > 0.0
		and timeline.alpha("kills") < 1.0, timeline.alpha("kills"))
	check("unrevealed alpha zero", timeline.alpha("buttons") == 0.0)
	check("count-up partial", timeline.count_up("kills", 100) > 0
		and timeline.count_up("kills", 100) < 100,
		timeline.count_up("kills", 100))
	timeline.tick(5.0)
	check("all steps reveal in order", order == SummaryTimeline.ORDER, order)
	check("timeline finishes once", timeline.done() and finish_count[0] == 1,
		finish_count)
	check("buttons ready at end", timeline.buttons_ready())
	check("count-up complete", timeline.count_up("shards", 25) == 25)

	# Skip actually completes.
	var skipper: Node = SummaryTimeline.new()
	root.add_child(skipper)
	var skip_order: Array = []
	skipper.step_revealed.connect(func(id: String) -> void: skip_order.append(id))
	skipper.start(true)
	skipper.tick(0.4)
	skipper.skip()
	check("skip completes all steps", skipper.done()
		and skip_order == SummaryTimeline.ORDER, skip_order)
	check("skip counted", skipper.stats()["skips"] == 1, skipper.stats())
	skipper.skip()
	check("double skip no-op", skipper.stats()["skips"] == 1)

	# Reduced motion actually instant.
	var instant: Node = SummaryTimeline.new()
	root.add_child(instant)
	instant.reduced_motion = true
	instant.start(false)
	check("reduced motion instant done", instant.done()
		and instant.buttons_ready() and instant.alpha("buttons") == 1.0,
		instant.stats())

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
