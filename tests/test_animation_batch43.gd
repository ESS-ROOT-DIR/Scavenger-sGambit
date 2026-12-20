extends SceneTree
## Batch 43 audit: DODGE popup + bubble refill truth.
## Headless state only, phone verdict Micheal's.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch43.gd

const Health := preload("res://addons/combat/health.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	await process_frame
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("climber 25 phantom 30 dodge", main_text.contains(
		"_player_health.dodge_chance = clampf((0.30 if _class_id "
		+ '== "phantom" else 0.25 if _class_id == "climber" else 0.0)'))
	check("dodge ring feedback no word", main_text.contains("hit.get(\"dodged\", false)") and main_text.contains("Color(0.85, 0.9, 1.0), 1.6") and "\"DODGE\"" not in main_text)
	var auto_text := FileAccess.get_file_as_string(
		"res://game/auto_levels.gd")
	check("mage bubble 20hp merlin only", auto_text.contains(
		'return 20.0 if class_id == "mage" else 0.0'))
	check("shield refill 10 mage 15", main_text.contains(
		"shield_refill_delay = 10.0 if _class_id == \"shield\" else 15.0"))
	var bulwark := FileAccess.get_file_as_string(
		"res://data/skills/bulwark.tres")
	check("bulwark bubble 50hp", bulwark.contains("\"shield\": 50.0"))
	# No refill under fire positive control, direct sim.
	var body := CharacterBody3D.new()
	root.add_child(body)
	var h: Node = Health.new()
	h.max_health = 100.0
	h.health = 100.0
	body.add_child(h)
	h.add_shield(20.0)
	h.shield = 5.0
	h.shield_refill_delay = 15.0
	h.take_hit({"damage": 1.0, "kind": "slash", "mode": "melee"})
	var after_hit: float = h.shield
	for i in 60:
		h._physics_process(0.1)
	check("no refill under fire control", h.shield == after_hit,
		[h.shield, after_hit])
	for i in 200:
		h._physics_process(0.1)
	check("refill after clean delay", h.shield > after_hit,
		[h.shield, after_hit])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
