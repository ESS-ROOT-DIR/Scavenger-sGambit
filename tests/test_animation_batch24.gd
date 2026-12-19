extends SceneTree
## Batch 24 wiring pins. Positive control per module: direct
## call passes. VfxPool wiring is proven in the real scene
## (SG8-22/24); the remaining modules still use text checks
## and count against tests/string_pin_budget.txt.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch24.gd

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

func _init() -> void:
	await process_frame
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	# Positive control: grep finds a known wired caller.
	check("grep positive control set_class", main_text.contains("set_class"))

	var levelup: Node = LevelupBurst.new()
	root.add_child(levelup)
	levelup.trigger(2)
	check("control levelup direct fires", levelup.active())
	check("wired levelup in main", main_text.contains("LevelupBurst")
		or main_text.contains("levelup_burst"), "not called in real scene")

	var unlock: Node = UnlockReveal.new()
	root.add_child(unlock)
	unlock.trigger("climber", "Climber")
	check("control unlock direct fires", unlock.active())
	check("wired unlock in main", main_text.contains("UnlockReveal")
		or main_text.contains("unlock_reveal"), "not called in real scene")

	var draft: Node = DraftReveal.new()
	root.add_child(draft)
	draft.start(3)
	check("control draft direct fires", draft.reveal_total() > 0.0)
	check("wired draft in main", main_text.contains("DraftReveal")
		or main_text.contains("draft_reveal"), "not called in real scene")

	var summary: Node = SummaryTimeline.new()
	root.add_child(summary)
	summary.start(true)
	check("control summary direct fires", summary.running())
	check("wired summary in main", main_text.contains("SummaryTimeline")
		or main_text.contains("summary_timeline"), "not called in real scene")

	var pool: Node = VfxPool.new()
	root.add_child(pool)
	check("control pool direct fires",
		pool.burst(Vector3.ZERO, Color.ORANGE, 8, 3.0) != null)
	# Wiring is behavior, not a preload grep (SG8-22): the old
	# text check passed while main never instantiated the pool.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._burst(Vector3.ZERO, Color.ORANGE, 80, 8.0)
	check("wired pool in main",
		main._vfx_pool != null
		and int(main._vfx_pool.stats()["live_amount"]) == 48,
		main._vfx_pool.stats() if main._vfx_pool else "no pool")

	var impact: Node = ImpactFeedback.new()
	root.add_child(impact)
	check("control impact direct fires", impact.trigger("kill"))
	check("wired impact in main", main_text.contains("ImpactFeedback")
		or main_text.contains("impact_feedback"), "not called in real scene")

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
