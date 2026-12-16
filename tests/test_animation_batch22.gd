extends SceneTree
## Batch 22 isolation pins: LevelupBurst + UnlockReveal fire
## when triggered, silent when not, ready for live wiring.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch22.gd

const LevelupBurst := preload("res://addons/anim/levelup_burst.gd")
const UnlockReveal := preload("res://addons/anim/unlock_reveal.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var levelup: Node = LevelupBurst.new()
	root.add_child(levelup)
	check("levelup silent untriggered", not levelup.active(),
		levelup.stats())
	levelup.trigger(5, "Level 5")
	check("levelup fires on trigger", levelup.active(), levelup.stats())

	var unlock: Node = UnlockReveal.new()
	root.add_child(unlock)
	check("unlock silent untriggered", not unlock.active(),
		unlock.stats())
	unlock.trigger("climber", "Climber")
	check("unlock fires on trigger", unlock.active(), unlock.stats())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
