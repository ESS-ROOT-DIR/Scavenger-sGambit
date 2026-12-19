extends SceneTree
## Rival class parity + icon reuse + minimap safe pin.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var RCA = load("res://addons/rival_class_abilities/rival_class_abilities.gd")
	# Gates: below class-dash level only Artemis trap.
	check(RCA.plan("shield", 2, 3.0, 1.0, "enemy").is_empty(),
		"shield no bash below level 3")
	check(RCA.plan("archer", 1, 3.0, 1.0, "enemy").get("action") == "trap",
		"archer trap from level 1")
	check(RCA.plan("archer", 5, 3.0, 1.0, "enemy").get("cooldown") == 15.0,
		"vines cooldown at level 5")
	check(RCA.plan("mage", 4, 3.0, 1.0, "enemy").get("action") == "blink",
		"mage blink dash tech, no frost below 5")
	check(RCA.plan("mage", 5, 3.0, 1.0, "enemy").get("action") == "frost",
		"mage frost nova at level 5")
	check(RCA.plan("bomber", 5, 6.0, 1.0, "enemy").get("action") == "big_bomb",
		"bomber big bomb at level 5")
	check(RCA.plan("shield", 5, 8.0, 1.0, "enemy").get("action") == "leap",
		"atlas leap band at level 5")
	check(RCA.plan("shield", 3, 3.0, 1.0, "enemy").get("action") == "bash",
		"atlas bash at level 3")
	check(RCA.plan("climber", 3, 4.0, 1.0, "enemy").get("action") == "grapple",
		"zephyr grapple at level 3")
	check(RCA.plan("healer", 3, 12.0, 0.5, "enemy").get("action") == "hearth",
		"vesta hearth when hurt")
	check(RCA.plan("healer", 3, 12.0, 1.0, "enemy").is_empty(),
		"vesta holds hearth at full health far foe")
	check(RCA.plan("phantom", 5, 8.0, 1.0, "enemy").get("action") == "shadow_step",
		"lilith shadow step enemy")
	check(RCA.plan("phantom", 5, 8.0, 1.0, "neutral").is_empty(),
		"neutral lilith never vanishes")
	check(RCA.plan("phantom", 3, 8.0, 1.0, "friendly").is_empty(),
		"friendly lilith never veils")
	check(RCA.plan("monk", 5, 3.0, 1.0, "enemy").get("action") == "fof",
		"wukong fof at level 5 close")
	check(RCA.plan("monk", 3, 4.0, 1.0, "enemy").get("action") == "kick",
		"wukong kick at level 3")
	check(RCA.plan("starfall", 5, 8.0, 0.5, "enemy").get("action") == "flash",
		"hyperion flash hurt at level 5")
	check(RCA.plan("starfall", 5, 5.0, 1.0, "enemy").get("action") == "blink_out",
		"hyperion blink out full health")
	for arch in RCA.archetypes():
		check(not RCA.plan(arch, 10, 3.0, 0.5, "enemy").is_empty(),
			"%s has a kit at level 10" % arch)
	check(RCA.plan("shield", 10, 99.0, 1.0, "enemy").is_empty(),
		"no kit fires with no foe in band")
	# Main dispatch exists and plan toolkit is isolated.
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	check(main_src.contains("RivalClassAbilities.fire"),
		"main dispatches through parity toolkit")
	check(FileAccess.get_file_as_string(
			"res://addons/team_synergy_toolkit/team_synergy_toolkit.gd"
			).contains("kit_leap_slam"),
		"class leap slams, never shields target")
	var kit_src := FileAccess.get_file_as_string(
		"res://addons/rival_class_abilities/rival_class_abilities.gd")
	check(not kit_src.contains("res://game"),
		"parity toolkit isolated")
	# Icons: every class attack/dash/jump distinct.
	var TC = load("res://game/touch_controls.gd")
	var tc = TC.new()
	tc.dash_class_unlocked = true
	tc.jump_class_unlocked = true
	for cls in ["shield", "archer", "climber", "bomber", "mage",
			"healer", "phantom", "monk", "starfall"]:
		tc.skill_class = cls
		var a: Texture2D = tc.icon_for("attack")
		var d: Texture2D = tc.icon_for("dash")
		var j: Texture2D = tc.icon_for("jump")
		check(a != d and a != j and d != j,
			"%s attack/dash/jump distinct" % cls)
		check(not a.resource_path.ends_with("attack_button.png"),
			"%s attack not generic" % cls)
	tc.free()
	# Minimap/pause safe: offsets shift by insets in main.
	check(main_src.contains("_pause_btn.offset_left = -90.0 - right"),
		"pause button safe-shifted with minimap")
	check(main_src.contains("_minimap.offset_left = -166.0 - right"),
		"minimap safe-shifted")
	print("failures: ", failures)
	quit(1 if failures else 0)
