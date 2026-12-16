extends SceneTree
## Batch 25 isolation pins: UnlockReveal wire contract.
## Fires once per new unlock, not already-owned, dismiss clean,
## double-fire caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch25.gd

const UnlockReveal := preload("res://addons/anim/unlock_reveal.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

## The exact guard schema inserts in _buy_unlock success branch:
## buy_unlock returns false when already owned, so reveal only
## fires on a genuinely new unlock.
func _maybe_reveal(reveal: Node, bought_new: bool, id: String) -> void:
	if bought_new:
		reveal.trigger(id, id.capitalize())

func _init() -> void:
	await process_frame
	var reveal: Node = UnlockReveal.new()
	root.add_child(reveal)
	var finishes := [0]
	reveal.finished.connect(func() -> void: finishes[0] += 1)
	_maybe_reveal(reveal, false, "climber")
	check("already-owned does not fire", not reveal.active()
		and reveal.stats().triggers == 0, reveal.stats())
	_maybe_reveal(reveal, true, "climber")
	check("new unlock fires once", reveal.active()
		and reveal.stats().triggers == 1, reveal.stats())
	# Double-fire positive control: second trigger is counted.
	_maybe_reveal(reveal, true, "climber")
	check("double-fire caught by count", reveal.stats().triggers == 2,
		reveal.stats())
	# Dismiss: run to done, input clean = not active, finished once.
	reveal.tick(10.0)
	check("dismiss leaves input clean", not reveal.active()
		and reveal.done(), reveal.stats())
	check("finished emitted", finishes[0] >= 1, finishes)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
