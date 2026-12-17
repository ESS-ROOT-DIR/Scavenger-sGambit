extends SceneTree
## Batch 46 audit: hurt/death/dash + impact truth per pantheon.
## Headless state only, phone feel verdict Micheal's.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch46.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var limb := FileAccess.get_file_as_string(
		"res://addons/anim/limb_anim.gd")
	var impacts := {}
	for class_id in ["shield", "archer", "climber", "bomber", "mage",
			"healer", "phantom", "monk", "starfall"]:
		impacts[class_id] = float(Pantheon.detail(class_id)["impact"])
	check("identical impact control fails distinct",
		impacts.values().count(1.0) < 9, impacts)
	check("atlas vulcan heavy", impacts["shield"] >= 1.5
		and impacts["bomber"] >= 1.6)
	check("vesta soft", impacts["healer"] <= 0.7)
	check("hurt flinch distinct path", limb.contains("func flinch"))
	check("death fall path", limb.contains("func start_death_fall"))
	check("dash pose path", limb.contains("elif dashing:"))
	check("impact scale applied caller",
		main_text.count("_impact_scale()") >= 2,
		"defined main:522, callers=" + str(main_text.count("_impact_scale()")))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
