extends SceneTree
const Health := preload("res://addons/combat/health.gd")
const AutoLevels := preload("res://game/auto_levels.gd")
var failures := 0
func check(n: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + n)
	if not ok: failures += 1
func _init() -> void:
	var body := Node3D.new(); root.add_child(body)
	var h = Health.new(); h.max_health = 90; h.health = 90; h.dodge_chance = 0.25; body.add_child(h)
	Health.rng.seed = 42
	var dodges := 0
	for i in 10000:
		h.health = 90
		if h.take_hit({"damage": 10.0, "kind": "slash", "mode": "melee"}) == 0.0: dodges += 1
	check("dodge ~25 seeded", dodges > 2200 and dodges < 2800)
	var t := FileAccess.get_file_as_string("res://game/main.gd")
	check("climber hp70 elusive dodged state", t.contains('elif _class_id == "climber":\n\t\t_max_health -= 30.0') and t.contains('hit.get("dodged"') and not t.contains('"DODGE"'))
	check("phantom elusive no back halving", t.contains('0.30 if _class_id == "phantom" else 0.25 if _class_id == "climber"') and t.contains('_player_health.back_damage_mult = 0.5 if _class_id == "climber" else 1.0'))
	check("elusive +10 L6 +10 L9 both classes cap45",
		AutoLevels.effect("climber", 5, "elusive_bonus") == 0.0
		and is_equal_approx(AutoLevels.effect("climber", 6, "elusive_bonus"), 0.10)
		and is_equal_approx(AutoLevels.effect("climber", 8, "elusive_bonus"), 0.10)
		and is_equal_approx(AutoLevels.effect("climber", 9, "elusive_bonus"), 0.20)
		and AutoLevels.effect("phantom", 5, "elusive_bonus") == 0.0
		and is_equal_approx(AutoLevels.effect("phantom", 6, "elusive_bonus"), 0.10)
		and is_equal_approx(AutoLevels.effect("phantom", 9, "elusive_bonus"), 0.20)
		and t.contains("0.45 if _class_id in [\"climber\", \"phantom\"]"))
	print("failures: ", failures)
	quit(1 if failures else 0)
