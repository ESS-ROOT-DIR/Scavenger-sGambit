extends SceneTree
## Batch 23 pins: repeated-trigger cleanup, all 6 dormant modules.
## 10 rapid retriggers, no orphan growth. Leaked-node control.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch23.gd

const LevelupBurst := preload("res://addons/anim/levelup_burst.gd")
const UnlockReveal := preload("res://addons/anim/unlock_reveal.gd")
const DraftReveal := preload("res://addons/anim/draft_reveal.gd")
const SummaryTimeline := preload("res://addons/anim/summary_timeline.gd")
const VfxPool := preload("res://addons/anim/vfx_pool.gd")
const ImpactFeedback := preload("res://addons/anim/impact_feedback.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _count_nodes() -> int:
	return _count_from(root)

func _count_from(node: Node) -> int:
	var n := 1
	for child in node.get_children():
		n += _count_from(child)
	return n

func _init() -> void:
	await process_frame
	# Positive control: leaked node fails the count.
	var before := _count_nodes()
	var leak := Node3D.new()
	root.add_child(leak)
	check("leaked node actually fails count", _count_nodes() > before,
		_count_nodes() - before)
	leak.queue_free()
	await process_frame

	var levelup: Node = LevelupBurst.new()
	var unlock: Node = UnlockReveal.new()
	var draft: Node = DraftReveal.new()
	var summary: Node = SummaryTimeline.new()
	var pool: Node = VfxPool.new()
	var impact: Node = ImpactFeedback.new()
	for m in [levelup, unlock, draft, summary, pool, impact]:
		root.add_child(m)
	await process_frame
	var base := _count_nodes()
	for i in 10:
		levelup.trigger(i + 1)
		unlock.trigger("climber", "Climber")
		draft.start(3)
		summary.start(false)
		pool.burst(Vector3.ZERO, Color.ORANGE, 8, 3.0)
		pool.ring(Vector3.ZERO, Color.CYAN, 2.0)
		impact.trigger("kill")
	# Let effects end.
	for i in 600:
		await process_frame
	var after := _count_nodes()
	# Pool retains capped nodes by design (burst 12 + ring 8).
	# Orphan rule: bounded by caps, live zero, second storm flat.
	check("growth bounded by pool caps", after <= base + 20,
		"base %d after %d" % [base, after])
	check("pool live zero after expiry", pool.stats().live == 0,
		pool.stats())
	for i in 10:
		pool.burst(Vector3.ZERO, Color.ORANGE, 8, 3.0)
		pool.ring(Vector3.ZERO, Color.CYAN, 2.0)
	for i in 120:
		await process_frame
	check("second storm no further growth", _count_nodes() <= after,
		"%d -> %d" % [after, _count_nodes()])
	check("impact time scale restored exactly",
		impact.time_scale() == 1.0, impact.time_scale())
	check("impact trauma restored", impact.trauma() < 0.01,
		impact.trauma())
	check("impact shake restored", impact.shake_offset().length() < 0.01,
		impact.shake_offset())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
