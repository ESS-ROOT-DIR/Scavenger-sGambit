extends SceneTree
## Climb gate pins, standalone.
## Run: godot --headless -s tests/test_climb_rules.gd

const ClimbRules := preload("res://game/climb_rules.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	check("only Climber and Phantom climb",
		ClimbRules.can_climb("climber")
		and ClimbRules.can_climb("phantom")
		and not ClimbRules.can_climb("shield")
		and not ClimbRules.can_climb("archer")
		and not ClimbRules.can_climb("mage")
		and not ClimbRules.can_climb("bomber")
		and not ClimbRules.can_climb("healer")
		and not ClimbRules.can_climb("monk")
		and not ClimbRules.can_climb("starfall")
		and not ClimbRules.can_climb("grunt"))
	check("Climber full climb, Phantom veil-cling slower",
		ClimbRules.rule_for("climber")["climb_speed"] == 3.6
		and ClimbRules.rule_for("phantom")["climb_speed"] == 1.8
		and ClimbRules.rule_for("phantom")["floor_angle_deg"] == 76.0)
	var player := FileAccess.get_file_as_string("res://game/player.gd")
	var rival := FileAccess.get_file_as_string("res://game/rival.gd")
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	check("player climb defaults off, class-gated in main",
		player.contains("var allow_climb := false")
		and main_text.contains("ClimbRules.rule_for(_class_id)"))
	check("enemies climb only if Climber type",
		rival.contains('== "climber"')
		and not rival.contains("abilities.can_climb = true"))
	for enemy in ["bat", "beast", "grunt", "turret"]:
		var tres := FileAccess.get_file_as_string(
			"res://data/abilities/%s.tres" % enemy)
		check("%s cannot climb" % enemy,
			tres.contains("can_climb = false"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
