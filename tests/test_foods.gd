extends SceneTree
const Foods := preload("res://game/foods.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	var b := Foods.effect("basic")
	var r := Foods.effect("rare")
	var l := Foods.effect("legendary")
	check("strength climbs basic rare legendary",
		b.damage < r.damage and r.damage < l.damage
		and b.heal < r.heal and r.heal < l.heal
		and b.haste < r.haste and r.haste < l.haste)
	check("duration base 25 ad 90, stats never double",
		Foods.BASE_DURATION_SEC == 1500
		and Foods.AD_DURATION_SEC == 4500
		and Foods.effect("legendary").damage == 0.30)
	check("unknown tier no effect", Foods.effect("nope").damage == 0.0)
	check("craft needs furnace and ingredients",
		not Foods.can_craft("basic", 5, 5, 5, false)
		and Foods.can_craft("basic", 1, 0, 0, true)
		and not Foods.can_craft("legendary", 3, 5, 9, true)
		and Foods.can_craft("legendary", 3, 5, 10, true))
	check("endless bonus 75, ad triples to 225",
		Foods.duration_sec(false, false) == 1500
		and Foods.duration_sec(false, true) == 4500
		and Foods.duration_sec(true, false) == 4500
		and Foods.duration_sec(true, true) == 13500)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
