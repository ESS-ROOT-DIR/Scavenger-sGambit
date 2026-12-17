extends SceneTree
## Batch 28 pins: level-up burst caller truth, both level sites.
## No-caller positive control: a site without trigger is caught.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch28.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _site_has_burst(lines: PackedStringArray, at: int) -> bool:
	for i in range(at, mini(at + 12, lines.size())):
		if lines[i].contains("LevelupBurst") or lines[i].contains("lb.trigger"):
			return true
	return false

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var lines := main_text.split("\n")
	var sites: Array = []
	for i in lines.size():
		if lines[i].contains("_level += 1"):
			sites.append(i)
	check("two level sites found", sites.size() == 2, sites)
	# Positive control: synthetic no-caller site is caught.
	var fake := PackedStringArray(["\t\t_level += 1", "\t\t_show_toast(\"x\")"])
	check("no-caller control caught", not _site_has_burst(fake, 0))
	for idx in sites.size():
		check("level site %d burst caller" % (idx + 1),
			_site_has_burst(lines, sites[idx]),
			"line %d" % (sites[idx] + 1))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
