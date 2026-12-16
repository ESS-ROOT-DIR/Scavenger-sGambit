extends SceneTree
## Batch 21 isolation pins: dormant modules fire when triggered,
## silent when not. DraftReveal, SummaryTimeline, VfxPool,
## ImpactFeedback last.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch21.gd

const DraftReveal := preload("res://addons/anim/draft_reveal.gd")
const SummaryTimeline := preload("res://addons/anim/summary_timeline.gd")
const VfxPool := preload("res://addons/anim/vfx_pool.gd")
const ImpactFeedback := preload("res://addons/anim/impact_feedback.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	# DraftReveal silent, then fires.
	var draft: Node = DraftReveal.new()
	root.add_child(draft)
	var revealed: Array = []
	draft.card_revealed.connect(func(i: int) -> void: revealed.append(i))
	check("draft silent untriggered", revealed.is_empty()
		and not draft.all_revealed())
	draft.start(3)
	for i in 180:
		await process_frame
	check("draft fires all cards", draft.all_revealed()
		and revealed.size() == 3, revealed)

	# SummaryTimeline silent, then fires and finishes.
	var summary: Node = SummaryTimeline.new()
	root.add_child(summary)
	var steps: Array = []
	summary.step_revealed.connect(func(id: String) -> void: steps.append(id))
	check("summary silent untriggered", steps.is_empty()
		and not summary.running())
	summary.start(false)
	check("summary runs when triggered", summary.running())
	summary.skip()
	check("summary skip finishes with steps", summary.done()
		and not steps.is_empty(), steps)

	# VfxPool silent, then spawns visible nodes.
	var pool: Node = VfxPool.new()
	root.add_child(pool)
	check("pool silent untriggered", pool.get_child_count() == 0,
		pool.stats())
	var burst: Node3D = pool.burst(Vector3.ZERO, Color.ORANGE, 12, 4.0)
	var ring: Node3D = pool.ring(Vector3.ZERO, Color.CYAN, 2.0)
	check("pool burst visible", burst != null and burst.visible)
	check("pool ring visible", ring != null and ring.visible)

	# ImpactFeedback last: silent, then hit-stop + trauma.
	var impact: Node = ImpactFeedback.new()
	root.add_child(impact)
	check("impact silent untriggered", impact.time_scale() == 1.0
		and impact.trauma() == 0.0 and not impact.frozen())
	check("impact fires on kill", impact.trigger("kill"))
	check("impact hit-stop or trauma after fire",
		impact.frozen() or impact.trauma() > 0.0, impact.stats())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
