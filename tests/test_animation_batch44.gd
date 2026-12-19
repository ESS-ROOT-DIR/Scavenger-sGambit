extends SceneTree
## Batch 44 pins: pantheon identity per class exact.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch44.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var expected := {
		"shield": "Atlas", "archer": "Artemis", "climber": "Zephyr",
		"bomber": "Vulcan", "mage": "Merlin", "healer": "Vesta",
		"phantom": "Lilith", "monk": "Wukong", "starfall": "Hyperion"}
	var primaries := {}
	for class_id in expected:
		var id: Dictionary = Pantheon.identity(class_id)
		check("%s is %s" % [class_id, expected[class_id]],
			str(id.get("name", "")) == expected[class_id])
		primaries[class_id] = id.get("primary")
		var visual := Node3D.new()
		root.add_child(visual)
		var pieces: int = Pantheon.attach(visual, class_id)
		check("%s silhouette pieces" % class_id, pieces >= 2, pieces)
	var distinct := {}
	for class_id in primaries:
		distinct[str(primaries[class_id])] = true
	check("all nine palettes distinct", distinct.size() == 9,
		distinct.size())
	check("female long hair roster",
		Pantheon.identity("archer")["gender"] == "f"
		and Pantheon.identity("healer")["gender"] == "f"
		and Pantheon.identity("phantom")["gender"] == "f")
	# Pantheon silhouette now wears via the creator mantle:
	# vessel identity plus the class preset (atlas, lilith, ...).
	var player := FileAccess.get_file_as_string("res://game/player.gd")
	var actor_skin := FileAccess.get_file_as_string(
		"res://game/actor_skin.gd")
	check("set_class mantle preset wired",
		player.contains("Vessel.mantle_data(vessel_data, id)")
		and player.contains("ActorSkin.preset_for(id)")
		and player.contains("ActorSkin.apply_data(_visual,")
		and actor_skin.contains('"shield": "atlas"')
		and actor_skin.contains('"phantom": "lilith"')
		and actor_skin.contains('"starfall": "hyperion"'))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
