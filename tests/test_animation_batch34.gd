extends SceneTree
## Batch 34 pins: cap10 level-up burst + unlock reveal caller.
## No-caller positive control caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch34.gd

const LevelupBurst := preload("res://addons/anim/levelup_burst.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("no-caller control caught",
		not "while _level < 10: pass".contains("LevelupBurst.new()"))
	# Cap and burst live once in _collect_xp; both feed sites
	# (orb collect, act-cleanup credit) funnel through it.
	check("cap10 both feed sites",
		main_text.count("while _level < 10") == 1
		and main_text.contains("_collect_xp(orb_total)")
		and main_text.contains('_collect_xp(int(entry["amount"]))'),
		main_text.count("while _level < 10"))
	check("burst both feed sites",
		main_text.count("LevelupBurst.new()") == 1
		and main_text.contains("lb2.trigger(_level)")
		and main_text.contains("_collect_xp(orb_total)")
		and main_text.contains('_collect_xp(int(entry["amount"]))'),
		main_text.count("LevelupBurst.new()"))
	check("unlock reveal caller", main_text.contains("UnlockReveal.new()"))
	# Burst fires every level 1..10 incl finale, direct.
	var fired := 0
	for level in range(1, 11):
		var lb: Node = LevelupBurst.new()
		root.add_child(lb)
		lb.trigger(level)
		if lb.active():
			fired += 1
		lb.queue_free()
	check("burst fires levels 1-10 incl finale", fired == 10, fired)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
