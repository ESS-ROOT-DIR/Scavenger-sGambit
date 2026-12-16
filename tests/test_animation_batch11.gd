extends SceneTree
## Animation batch 11 pins: archetype unlock reveal.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch11.gd

const UnlockReveal := preload("res://addons/anim/unlock_reveal.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var reveal: Node = UnlockReveal.new()
	root.add_child(reveal)
	var finish_count := [0]
	reveal.finished.connect(func() -> void: finish_count[0] += 1)

	check("dark before trigger", reveal.reveal_progress() == 0.0)
	reveal.trigger("starfall", "Starfall Arcanist")
	check("silhouette holds dark", reveal.reveal_progress() == 0.0
		and reveal.tint(Color.GOLD).r < 0.1, reveal.tint(Color.GOLD))
	reveal.tick(0.95)
	var mid: float = reveal.reveal_progress()
	check("reveal progresses mid", mid > 0.2 and mid < 0.8, mid)
	check("rim glow peaks mid", reveal.rim_glow() > 0.7, reveal.rim_glow())
	var shard_wide: float = reveal.shard_offset(0).length()
	reveal.tick(0.8)
	check("reveal reaches full color", reveal.reveal_progress() == 1.0
		and reveal.tint(Color.GOLD) == Color.GOLD)
	check("banner settles to 1", reveal.banner_scale() == 1.0
		and reveal.banner_alpha() == 1.0)
	check("shards spiral inward", reveal.shard_offset(0).length() < shard_wide,
		[shard_wide, reveal.shard_offset(0).length()])
	reveal.tick(1.0)
	check("finishes once", reveal.done() and finish_count[0] == 1,
		reveal.stats())

	# Reduced motion instant.
	var instant: Node = UnlockReveal.new()
	root.add_child(instant)
	instant.reduced_motion = true
	instant.trigger("monk", "Monk")
	check("reduced motion instant full color",
		instant.reveal_progress() == 1.0 and instant.done()
		and instant.banner_scale() == 1.0, instant.stats())
	check("reduced motion no shards", instant.shard_count() == 0)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
