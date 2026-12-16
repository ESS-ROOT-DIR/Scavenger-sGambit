extends SceneTree
## Animation batch 7 pins: impact feedback hit-stop + trauma shake.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch7.gd

const ImpactFeedback := preload("res://addons/anim/impact_feedback.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var impact: Node = ImpactFeedback.new(777)
	root.add_child(impact)

	# Event table sanity.
	check("crit stops longer than hit",
		ImpactFeedback.event_data("crit")[0] > ImpactFeedback.event_data("hit")[0])
	check("slam shakes harder than blink",
		ImpactFeedback.event_data("slam")[1] > ImpactFeedback.event_data("blink")[1])
	check("unknown event refused", not impact.trigger("nope")
		and impact.stats()["unknown"] == 1)

	# Hit-stop actually freezes then releases.
	impact.trigger("crit")
	check("hit-stop freezes", impact.frozen() and impact.time_scale() < 0.1,
		impact.time_scale())
	impact.tick(0.03)
	check("hit-stop holds mid-freeze", impact.frozen())
	impact.tick(0.1)
	check("hit-stop releases", not impact.frozen() and impact.time_scale() == 1.0)

	# Hit-stop extends to longest, never stacks.
	impact.reset()
	impact.trigger("hit")
	impact.trigger("hit")
	check("hit-stop does not stack", impact.stats()["hit_stop_left"] <= 0.031,
		impact.stats())
	impact.trigger("kill")
	check("longer hit-stop extends", impact.stats()["hit_stop_left"] > 0.08,
		impact.stats())

	# Shake actually offsets then decays to zero.
	impact.reset()
	impact.trigger("slam")
	impact.tick(1.0 / 60.0)
	var saw_offset := false
	for i in 10:
		impact.tick(1.0 / 60.0)
		if impact.shake_offset().length() > 0.001:
			saw_offset = true
	check("shake actually offsets", saw_offset)
	for i in 120:
		impact.tick(1.0 / 60.0)
	check("shake decays to zero", impact.trauma() == 0.0
		and impact.shake_offset() == Vector3.ZERO, impact.stats())
	check("peak trauma recorded", impact.stats()["peak_trauma"] > 0.5,
		impact.stats())

	# Deterministic seeded offsets: same seed, same sequence.
	var a: Node = ImpactFeedback.new(42)
	var b: Node = ImpactFeedback.new(42)
	root.add_child(a)
	root.add_child(b)
	a.trigger("slam")
	b.trigger("slam")
	var same := true
	for i in 20:
		a.tick(1.0 / 60.0)
		b.tick(1.0 / 60.0)
		same = same and a.shake_offset() == b.shake_offset()
	check("seeded shake deterministic", same)

	# Reduced motion suppresses shake, keeps hit-stop readable.
	impact.reset()
	impact.reduced_motion = true
	impact.trigger("slam")
	impact.tick(1.0 / 60.0)
	check("reduced motion zeroes shake", impact.shake_offset() == Vector3.ZERO
		and impact.trauma() == 0.0, impact.stats())
	check("reduced motion keeps hit-stop", impact.frozen()
		and impact.stats()["hit_stop_left"] >= 0.02, impact.stats())
	check("suppression counted", impact.stats()["suppressed_shakes"] == 1)
	impact.reduced_motion = false

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
