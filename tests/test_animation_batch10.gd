extends SceneTree
## Animation batch 10 pins: level-up burst.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch10.gd

const LevelupBurst := preload("res://addons/anim/levelup_burst.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var burst: Node = LevelupBurst.new()
	root.add_child(burst)
	var finish_count := [0]
	burst.finished.connect(func() -> void: finish_count[0] += 1)

	check("inactive before trigger", not burst.active()
		and burst.banner_alpha() == 0.0)
	burst.trigger(7)
	check("label from level", burst.label == "Level 7", burst.label)
	var ring_start: Vector3 = burst.ring_scale()
	burst.tick(0.3)
	check("ring actually expands XZ", burst.ring_scale().x > ring_start.x
		and burst.ring_scale().z == burst.ring_scale().x, burst.ring_scale())
	check("ring stays thin", burst.ring_scale().y < 0.5)
	check("ring fades", burst.ring_alpha() < 0.9, burst.ring_alpha())
	check("banner settles to 1", absf(burst.banner_scale() - 1.0) < 0.001,
		burst.banner_scale())
	check("banner visible in hold", burst.banner_alpha() == 1.0)
	var mote_low: Vector3 = burst.mote_offset(0)
	burst.tick(0.5)
	check("motes rise", burst.mote_offset(0).y > mote_low.y,
		[mote_low, burst.mote_offset(0)])
	burst.tick(2.0)
	check("burst finishes once", burst.done() and finish_count[0] == 1,
		burst.stats())
	check("banner faded out", burst.banner_alpha() == 0.0)
	check("peak ring recorded", burst.stats()["peak_ring"] > 3.0, burst.stats())

	# Banner overshoot actually happens mid-punch.
	var punch: Node = LevelupBurst.new()
	root.add_child(punch)
	punch.trigger(0, "Skill unlocked")
	punch.tick(0.1)
	check("banner overshoots", punch.banner_scale() > 1.05, punch.banner_scale())
	check("custom label kept", punch.label == "Skill unlocked")

	# Reduced motion instant/subtle.
	var subtle: Node = LevelupBurst.new()
	root.add_child(subtle)
	subtle.reduced_motion = true
	subtle.trigger(3)
	check("reduced motion banner instant", subtle.banner_scale() == 1.0
		and subtle.banner_alpha() == 1.0, subtle.stats())
	check("reduced motion no ring or motes", subtle.ring_alpha() == 0.0
		and subtle.mote_count() == 0)

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
