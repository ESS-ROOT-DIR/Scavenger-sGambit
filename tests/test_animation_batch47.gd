extends SceneTree
## Batch 47 audit: pantheon portraits + identity truth.
## Headless file/state only, phone feel verdict Micheal's.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch47.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var names := ["atlas", "artemis", "zephyr", "vulcan", "merlin",
		"vesta", "lilith", "wukong", "hyperion"]
	var hashes := {}
	for name in names:
		var path := "res://assets/icons/portrait_%s.png" % name
		check("portrait %s exists" % name, FileAccess.file_exists(path))
		if FileAccess.file_exists(path):
			hashes[FileAccess.get_md5(path)] = name
	check("nine portraits distinct files", hashes.size() == 9, hashes.size())
	var primaries := {}
	for class_id in Pantheon.ROSTER:
		primaries[str(Pantheon.identity(class_id)["primary"])] = true
	check("nine palettes distinct", primaries.size() == 9, primaries.size())
	var impacts := {}
	for class_id in Pantheon.ROSTER:
		impacts[str(Pantheon.detail(class_id)["impact"])] = true
	check("identical impact control fails", impacts.size() > 1,
		impacts.size())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
