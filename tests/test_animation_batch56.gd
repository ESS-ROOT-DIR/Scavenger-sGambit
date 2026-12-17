extends SceneTree
## Batch 56 audit: flat-icon truth, former placeholders.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch56.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	for icon in ["turret", "repeater_crossbow", "hide", "pickaxe",
			"meat", "rope", "claws"]:
		var path := "res://assets/icons/%s.png" % icon
		check("%s exists painted size" % icon,
			FileAccess.file_exists(path)
			and FileAccess.get_file_as_bytes(path).size() > 200000,
			FileAccess.get_file_as_bytes(path).size()
			if FileAccess.file_exists(path) else 0)
		check("%s import present" % icon,
			FileAccess.file_exists(path + ".import"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
