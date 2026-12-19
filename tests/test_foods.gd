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
	check("meal 20 ad 60, elixir 60 ad 180, stats never double",
		Foods.BASE_DURATION_SEC == 1200
		and Foods.AD_DURATION_SEC == 3600
		and Foods.ELIXIR_BASE_DURATION_SEC == 3600
		and Foods.ELIXIR_AD_DURATION_SEC == 10800
		and Foods.effect("legendary").damage == 0.30)
	check("unknown tier no effect", Foods.effect("nope").damage == 0.0)
	check("craft ungated by forge, needs ingredients",
		Foods.can_craft("basic", 5, 5, 5, false)
		and not Foods.can_craft("basic", 0, 5, 5, false)
		and Foods.can_craft("basic", 1, 0, 0, true)
		and not Foods.can_craft("legendary", 3, 5, 9, true)
		and Foods.can_craft("legendary", 3, 5, 10, true))
	check("meal 20/60, elixir 60/180",
		Foods.duration_sec(false) == 1200
		and Foods.duration_sec(true) == 3600
		and Foods.elixir_duration_sec(false) == 3600
		and Foods.elixir_duration_sec(true) == 10800)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
