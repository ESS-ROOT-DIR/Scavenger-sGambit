extends SceneTree
## Meal/elixir clocks (Micheal 2026-12-19): meals 20 min,
## elixirs 60, persist through death, tick while closed,
## ad triples. Death persist behavior pinned in scaffold.
const Meta := preload("res://game/meta.gd")
const Foods := preload("res://game/foods.gd")
const Recipes := preload("res://game/farm_recipes.gd")
const FarmStatus := preload("res://game/farm_status.gd")
var failures := 0
var checks := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	check("meal 20, ad 60",
		Foods.duration_sec(false) == 1200
		and Foods.duration_sec(true) == 3600)
	check("elixir 60, ad 180",
		Foods.elixir_duration_sec(false) == 3600
		and Foods.elixir_duration_sec(true) == 10800)
	check("recipe meal 20, recipe elixir 60, synergy x1.5",
		Recipes.duration_sec(false, "herb_meal") == 1200
		and Recipes.duration_sec(false, "fire_elixir") == 3600
		and Recipes.duration_sec(true, "herb_meal") == 1800)
	# Closed time ticks: a clock saved with 10 min left,
	# loaded 11 min later, is expired. Unix until governs.
	var m = Meta.new()
	var now := int(Time.get_unix_time_from_system())
	m.active_food = "basic"
	m.active_food_until = now - 60
	m.active_food_death_only = true # legacy flag, ignored
	m.start_battle_elixir(now - 3601)
	var restored = Meta.new()
	restored.apply_parsed(m.to_dict())
	check("closed time ticked meal and elixir past expiry",
		not restored.battle_elixir_active(now)
		and FarmStatus.buff_lines(restored, now).is_empty(),
		FarmStatus.buff_lines(restored, now))
	check("legacy death-only flag cleared on load",
		not restored.active_food_death_only
		and not restored.active_elixir_death_only)
	# Remaining time shrinks by closed elapsed, never resets.
	var m2 = Meta.new()
	m2.start_battle_elixir(now)
	var r2 = Meta.new()
	r2.apply_parsed(m2.to_dict())
	check("elixir remaining is until minus now, no reset",
		r2.active_elixir_until == now + 3600
		and r2.battle_elixir_active(now + 1800)
		and not r2.battle_elixir_active(now + 3600))
	# Ad triples active meal, recipe, and elixir clocks.
	var m3 = Meta.new()
	m3.active_food = "rare"
	m3.active_food_until = now + 100
	m3.active_recipe = "fire_elixir"
	m3.active_recipe_until = now + 100
	m3.start_battle_elixir(now)
	var claim: Dictionary = m3.claim_ad_reward(
		"farm_meals", "farm", "sdk:clocks-1219", now)
	check("ad triples meal to 60 from claim",
		bool(claim["ok"])
		and m3.active_food_until == now + 3600,
		[claim, m3.active_food_until - now])
	check("ad triples recipe elixir to 180 from claim",
		m3.active_recipe_until == now + 10800,
		m3.active_recipe_until - now)
	check("ad triples battle elixir to 180 from claim",
		m3.active_elixir_until == now + 10800
		and not m3.battle_elixir_active(now + 10800),
		m3.active_elixir_until - now)
	# Banked ad: next meal 60, next elixir 180.
	var m4 = Meta.new()
	m4.claim_ad_reward("farm_meals", "farm",
		"sdk:clocks-bank", now)
	var started: Dictionary = m4.start_battle_elixir(now)
	check("banked ad makes next elixir 180",
		m4.meal_double_ready
		and int(started["duration_sec"]) == 10800)
	print("meal/elixir clocks pin: %d PASS %d FAIL"
		% [checks - failures, failures])
	quit(1 if failures > 0 else 0)
