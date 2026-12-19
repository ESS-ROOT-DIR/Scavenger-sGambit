extends SceneTree
## Artemis speed law: base 1.155 with NO base attack buff.
## Rabbit move/attack per rabbit within 10m: +4% cap 3
## inherent, +6% cap 4 at L6, +7% cap 5 at L9
## (behavior pinned live in test_artemis_rabbit_stacks.gd).
var failures := 0
func check(n: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + n)
	if not ok: failures += 1
func _init() -> void:
	var consts: Dictionary = load("res://game/main.gd") \
		.get_script_constant_map()
	check("base speed 1.155 not 1.2705",
		absf(float(consts.get("ARTEMIS_SPEED_MULT", 0.0)) - 1.155) < 0.001)
	check("no base attack multiplier constant",
		not consts.has("ARTEMIS_ATTACK_MULT"))
	check("rabbit bonus 10m scaling 4/6/7 caps 3/4/5",
		float(consts.get("ARTEMIS_RABBIT_RADIUS", 0.0)) == 10.0
		and absf(float(consts.get("ARTEMIS_RABBIT_BONUS", 0.0)) - 0.04) < 0.001
		and absf(float(consts.get("ARTEMIS_RABBIT_BONUS_L6", 0.0)) - 0.06) < 0.001
		and absf(float(consts.get("ARTEMIS_RABBIT_BONUS_L9", 0.0)) - 0.07) < 0.001
		and int(consts.get("ARTEMIS_RABBIT_MAX_STACKS", 0)) == 3
		and int(consts.get("ARTEMIS_RABBIT_MAX_STACKS_L6", 0)) == 4
		and int(consts.get("ARTEMIS_RABBIT_MAX_STACKS_L9", 0)) == 5)
	check("attract radius wider than bonus radius",
		float(consts.get("RABBIT_ATTRACT_RADIUS", 0.0)) == 25.0)
	print("failures: ", failures)
	quit(1 if failures else 0)
