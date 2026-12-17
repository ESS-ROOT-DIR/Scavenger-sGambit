extends SceneTree
## Batch 45 pins: pantheon pass2 deep detail distinct per class.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch45.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var classes := ["shield", "archer", "climber", "bomber", "mage",
		"healer", "phantom", "monk", "starfall"]
	var layers := {}
	var grips := {}
	var skins := {}
	for class_id in classes:
		var det: Dictionary = Pantheon.detail(class_id)
		check("%s detail present" % class_id, not det.is_empty())
		layers[str(det.get("layer", ""))] = true
		grips[str(det.get("grip", ""))] = true
		skins[str(det.get("skin"))] = true
		var visual := Node3D.new()
		root.add_child(visual)
		var pieces: int = Pantheon.attach(visual, class_id)
		check("%s layered pieces >=8" % class_id, pieces >= 8, pieces)
	check("nine layers distinct", layers.size() == 9, layers.size())
	check("nine grips distinct", grips.size() == 9, grips.size())
	check("skin tones distinct", skins.size() == 9, skins.size())
	check("atlas heavy swing low",
		float(Pantheon.detail("shield")["swing"]) < 0.6)
	check("zephyr bounce lean high",
		float(Pantheon.detail("climber")["bounce"]) >= 0.10)
	check("lilith prowl lean highest",
		float(Pantheon.detail("phantom")["lean"]) >= 0.32)
	check("vulcan impact highest",
		float(Pantheon.detail("bomber")["impact"]) >= 1.6)
	var limb := FileAccess.get_file_as_string(
		"res://addons/anim/limb_anim.gd")
	check("limb flavor wired", limb.contains("Pantheon.detail"))
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("impact scale wired", main_text.contains("_impact_scale"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
