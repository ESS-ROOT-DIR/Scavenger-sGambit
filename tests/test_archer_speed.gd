extends SceneTree
## Artemis speed law: base 1.155 with NO base attack buff.
## The +10% move/attack comes per rabbit within 10m, cap 3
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
	check("rabbit bonus 10m +10% cap 3",
		float(consts.get("ARTEMIS_RABBIT_RADIUS", 0.0)) == 10.0
		and absf(float(consts.get("ARTEMIS_RABBIT_BONUS", 0.0)) - 0.10) < 0.001
		and int(consts.get("ARTEMIS_RABBIT_MAX_STACKS", 0)) == 3)
	check("attract radius wider than bonus radius",
		float(consts.get("RABBIT_ATTRACT_RADIUS", 0.0)) == 25.0)
	print("failures: ", failures)
	quit(1 if failures else 0)
