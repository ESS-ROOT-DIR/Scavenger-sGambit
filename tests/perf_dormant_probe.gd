extends SceneTree
## Perf probe: trigger cost per dormant module, headless.
const LevelupBurst := preload("res://addons/anim/levelup_burst.gd")
const UnlockReveal := preload("res://addons/anim/unlock_reveal.gd")
const DraftReveal := preload("res://addons/anim/draft_reveal.gd")
const SummaryTimeline := preload("res://addons/anim/summary_timeline.gd")
const VfxPool := preload("res://addons/anim/vfx_pool.gd")
const ImpactFeedback := preload("res://addons/anim/impact_feedback.gd")

func _bench(name: String, fn: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		fn.call()
	print(name, " us/call ", (Time.get_ticks_usec() - t0) / 1000.0)

func _init() -> void:
	await process_frame
	var levelup: Node = LevelupBurst.new()
	var unlock: Node = UnlockReveal.new()
	var draft: Node = DraftReveal.new()
	var summary: Node = SummaryTimeline.new()
	var pool: Node = VfxPool.new()
	var impact: Node = ImpactFeedback.new()
	for m in [levelup, unlock, draft, summary, pool, impact]:
		root.add_child(m)
	_bench("levelup", func() -> void: levelup.trigger(2))
	_bench("unlock", func() -> void: unlock.trigger("climber", "Climber"))
	_bench("draft", func() -> void: draft.start(3))
	_bench("summary", func() -> void: summary.start(true))
	_bench("pool_burst", func() -> void: pool.burst(Vector3.ZERO, Color.ORANGE, 8, 3.0))
	_bench("pool_ring", func() -> void: pool.ring(Vector3.ZERO, Color.CYAN, 2.0))
	_bench("impact", func() -> void: impact.trigger("kill"))
	quit(0)
