extends SceneTree
## Batch 39 audit: armor never negates landed hit, min1 poke,
## dodge zero only, popup never 0 on landed armor hit.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch39.gd

const Health := preload("res://addons/combat/health.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var body := CharacterBody3D.new()
	root.add_child(body)
	var h: Node = Health.new()
	h.max_health = 100.0
	h.health = 100.0
	h.armor = 50.0
	body.add_child(h)
	var landed: float = h.take_hit({"damage": 5.0, "kind": "slash",
		"mode": "melee"})
	check("armor landed hit min1 poke", landed >= 1.0, landed)
	check("popup round never zero", int(round(landed)) >= 1,
		int(round(landed)))
	h.health = 100.0
	h.dodge_chance = 1.0
	var dodged: float = h.take_hit({"damage": 5.0, "kind": "slash",
		"mode": "melee"})
	check("dodge zero only", dodged == 0.0, dodged)
	# Popup guard is behavior now: the landed min-1 poke
	# reaches the popup hook as a nonzero number, never "0".
	var popups: Array = []
	var kit = load("res://addons/damage_reaction_toolkit/damage_reaction_toolkit.gd")
	kit.react(landed, {}, body,
		{"started": false, "run_over": false,
			"class_id": "shield", "cam_yaw": 0.0},
		{"popup": func(_at: Vector3, text: String,
				_color: Color) -> void:
			popups.append(text)})
	check("popup amount guard", popups.size() == 1
		and popups[0] == str(int(round(landed)))
		and popups[0] != "0", popups)
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("dodge ring feedback no word", main_text.contains("hit.get(\"dodged\", false)") and main_text.contains("Color(0.85, 0.9, 1.0), 1.6") and "\"DODGE\"" not in main_text)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
