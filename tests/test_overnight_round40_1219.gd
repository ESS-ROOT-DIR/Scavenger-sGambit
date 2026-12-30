extends SceneTree
## Round forty (Micheal 2026-12-20 06:25 EST):
## fishing meal. Fish, berries, swift mint, an ember.
## Same 20 min timer. Small wait reducer, better fish.
const FarmRecipes := preload("res://game/farm_recipes.gd")
const Session := preload("res://game/fishing_session.gd")
const Gear := preload("res://game/fishing_gear.gd")
const Meta := preload("res://game/meta.gd")
const FarmStatus := preload("res://game/farm_status.gd")
const Adapter := preload("res://game/fishing_pond_adapter.gd")
const CookingStations := preload(
	"res://addons/cooking_stations/cooking_stations.gd")
var failures := 0
func _has(src: String, needle: String) -> bool:
	return src.find(needle) >= 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var r := FarmRecipes.recipe("fishing_meal")
	check("fishing meal exists oven food",
		not r.is_empty() and str(r.get("kind", "")) == "food"
		and CookingStations.station_for_kind(
			str(r.get("kind", ""))) == "oven", r)
	check("recipe fish berries mint ember",
		int(r.get("fish", 0)) == 1
		and int(r.get("ingredients", {}).get("berry", 0)) == 1
		and int(r.get("ingredients", {}).get(
			"swift_mint", 0)) == 1
		and FarmRecipes.ember_cost("fishing_meal") == 1, r)
	var stock := {"berry": 1, "swift_mint": 1, "shadow_cap": 2} # +2 fungi round50
	check("can craft exact stock",
		FarmRecipes.can_craft("fishing_meal", stock, 0, 1, 1))
	check("refuses no fish",
		not FarmRecipes.can_craft("fishing_meal", stock, 0, 1, 0))
	check("refuses no ember",
		not FarmRecipes.can_craft("fishing_meal", stock, 0, 0, 1))
	check("refuses no berries", not FarmRecipes.can_craft(
		"fishing_meal", {"swift_mint": 1}, 0, 1, 1))
	var ing := FarmRecipes.ingredients_text("fishing_meal")
	check("ingredients text names all",
		_has(ing, "fish") and _has(ing, "berry")
		and _has(ing, "swift mint") and _has(ing, "1 embers"), ing)
	check("timer 20 min", FarmRecipes.duration_sec(
		false, "fishing_meal") == 1200)
	check("wait reducer small shaping",
		is_equal_approx(FarmRecipes.FISHING_MEAL_WAIT_MULT, 0.85))
	check("better fish shaping",
		is_equal_approx(FarmRecipes.FISHING_MEAL_RARE_MULT, 1.5))
	# Session wait: same seed, meal wait is 0.85x control.
	var waits := []
	for mult in [1.0, FarmRecipes.FISHING_MEAL_WAIT_MULT]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242
		var s = Session.new(rng)
		s.meal_wait_mult = mult
		s.start_cast("day", 5)
		s.tick(525.0) # sweep center
		s.press_use()
		waits.append(s._wait_left_ms)
	check("session wait shrinks", waits[1] < waits[0]
		and is_equal_approx(waits[1] / waits[0], 0.85), waits)
	# Better fish: rarity>=1 weights scale, commons do not.
	# Seeded distribution: meal catches more rare+ than control.
	var rare_counts := [0, 0]
	for i in 2:
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = 777
		for n in 4000:
			var id := Gear.pick_fish(rng2, "dusk", "good",
				"worm", 1.0,
				1.0 if i == 0 else FarmRecipes.FISHING_MEAL_RARE_MULT)
			if id in ["carp", "catfish", "ember_koi"]:
				rare_counts[i] += 1
	check("better fish distribution", rare_counts[1] > rare_counts[0],
		rare_counts)
	# Active buff: meta helper + chip line named.
	var meta = Meta.new()
	var now := int(Time.get_unix_time_from_system())
	meta.active_recipe = "fishing_meal"
	meta.active_recipe_until = now + 1200
	check("meta fishing meal active",
		meta.fishing_meal_active(now)
		and not meta.fishing_meal_active(now + 1201))
	var lines := FarmStatus.buff_lines(meta, now)
	check("buff chip named fishing",
		lines.size() == 1 and _has(str(lines[0]), "Fishing Meal")
		and _has(str(lines[0]), "fishing"), lines)
	# Affix law rides recipe items.
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = 9
	var item := FarmRecipes.make_item("id", "fishing_meal", rng3)
	check("affix item shape", str(item.get("id", "")) == "fishing_meal"
		and FarmRecipes.RARITIES.has(str(item.get("rarity", ""))), item)
	# Farm wiring: craft spends fish, pond reads active meal.
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("farm craft spends fish",
		_has(farm_src, "meta.take_fish()")
		and _has(farm_src, "cookable_fish_total()"))
	check("pond meal mults wired",
		_has(farm_src, "meal_wait_mult")
		and _has(farm_src, "meal_rare_mult")
		and _has(farm_src, "fishing_meal_active"))
	# Cast bar pong (Micheal 06:27): endless ping-pong
	# until pressed or walking away. Green center perfect,
	# yellow sides good.
	var rng4 := RandomNumberGenerator.new()
	rng4.seed = 5
	var pong = Session.new(rng4)
	pong.start_cast("day", 5)
	pong.tick(1050.0)
	check("pong reaches far edge", pong.state == "sweeping"
		and pong.sweep_fraction() > 0.99, pong.sweep_fraction())
	pong.tick(525.0)
	check("pong reverses to center", pong.state == "sweeping"
		and absf(pong.sweep_fraction() - 0.5) < 0.01,
		pong.sweep_fraction())
	pong.tick(525.0)
	check("pong back at start edge", pong.sweep_fraction() < 0.01,
		pong.sweep_fraction())
	pong.tick(5775.0)
	check("pong endless no auto lock", pong.state == "sweeping")
	var locked := pong.press_use()
	check("pong press locks center perfect",
		str(locked.get("quality", "")) == "perfect", locked)
	var farm_src2 := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("walk away cancels cast",
		_has(farm_src2, "Walk away, fishing stops")
		and _has(farm_src2, "_apply_pond(pond.cancel())"))
	check("green center yellow sides",
		_has(farm_src2, "CastGreatZone")
		and _has(farm_src2, "green Great, gold Perfect"))
	# Four tiers (Micheal 06:30): yellow Good, green
	# Great, gold line Perfect tiny fixed, outside miss.
	check("perfect tiny fixed all poles",
		Gear.quality_from_error(10.0, "twig") == "perfect"
		and Gear.quality_from_error(10.0, "ironwood") == "perfect"
		and Gear.quality_from_error(20.0, "ironwood") == "great")
	check("green great yellow good",
		Gear.quality_from_error(40.0, "twig") == "great"
		and Gear.quality_from_error(100.0, "twig") == "good"
		and Gear.quality_from_error(200.0, "twig") == "miss")
	check("zones expand better poles",
		Gear.great_ms("ironwood") > Gear.great_ms("reed")
		and Gear.great_ms("reed") > Gear.great_ms("twig")
		and Gear.good_ms("ironwood") > Gear.good_ms("twig")
		and Gear.PERFECT_MS == 12.0)
	check("pong speed twig up hair poles slow",
		Session.sweep_ms_for("twig") < 1200.0
		and Session.sweep_ms_for("reed") > Session.sweep_ms_for("twig")
		and Session.sweep_ms_for("ironwood") > Session.sweep_ms_for("reed"))
	var tier_counts := {}
	for q in ["miss", "good", "great", "perfect"]:
		var rng5 := RandomNumberGenerator.new()
		rng5.seed = 31337
		var rare_n := 0
		for n in 6000:
			var fid := Gear.pick_fish(rng5, "dusk", q, "worm")
			if fid in ["carp", "catfish", "ember_koi"]:
				rare_n += 1
		tier_counts[q] = rare_n
	check("odds ladder good great perfect",
		tier_counts["good"] > tier_counts["miss"]
		and tier_counts["great"] > tier_counts["good"]
		and tier_counts["perfect"] > tier_counts["great"],
		tier_counts)
	check("word feedback wired",
		_has(farm_src2, "Great!")
		and _has(farm_src2, "PERFECT!!")
		and _has(farm_src2, "CastPerfectLine"))
	# Fishing love (Micheal 06:34): pole tucked right,
	# right hand end, left up at reel, right spins reel
	# reeling. Old SET/REEL/DRAG icons restored.
	check("set reel drag icons exist",
		ResourceLoader.exists("res://assets/icons/action_set.png")
		and ResourceLoader.exists("res://assets/icons/action_reel.png")
		and ResourceLoader.exists("res://assets/icons/action_drag.png"))
	check("action labels set reel drag",
		_has(farm_src2, 'return "SET"')
		and _has(farm_src2, '"REEL"')
		and _has(farm_src2, '"DRAG"'))
	var Pose = load("res://addons/fishing_pose/fishing_pose.gd")
	var pose_inst = Pose.new() if Pose != null else null
	check("fishing pose addon", pose_inst != null
		and pose_inst.grip_right_z > pose_inst.grip_left_z
		and pose_inst.reel_spin_speed > 0.0)
	check("reel spin wired", _has(farm_src2, "ReelSpin")
		and _has(farm_src2, "fishing_pose"))
	# Every cast eats bait (Micheal 06:35).
	var pond = Adapter.new(99, {"bait_stock": {"worm": 3}})
	pond.press_use("day")
	check("walk away before press no bait",
		pond.bait_count() == 3)
	pond.tick(100.0) # sloppy edge
	var cast_out: Dictionary = pond.press_use("day")
	check("sloppy cast eats bait",
		bool(cast_out.get("bait_spent", false))
		and pond.bait_count() == 2, cast_out)
	var scared: Dictionary = pond.press_use("day")
	check("scared after cast bait already eaten once",
		pond.bait_count() == 2, scared)
	pond.press_use("day")
	pond.tick(525.0)
	pond.press_use("day")
	check("perfect cast eats bait", pond.bait_count() == 1)
	pond.cancel()
	check("walk away after cast no double bait",
		pond.bait_count() == 1)
	# Bait HUD declutter + bubble letters + koi
	# (Micheal 06:38/06:40).
	# Round59 law: bait text button became the
	# selected-bait icon chip, same love as seeds.
	check("bait hud context wired",
		_has(farm_src2, "BaitChip_")
		and _has(farm_src2, "_hud_contexts"))
	check("seed water fenced only",
		_has(farm_src2, "in_fenced_plots"))
	check("bubble letters fair perfect",
		_has(farm_src2, '"Fair"')
		and _has(farm_src2, '"PERFECT!!"')
		and _has(farm_src2, "bubble"))
	check("koi cash in sound payout",
		_has(farm_src2, "koi_cash_in")
		and _has(farm_src2, "gem_pickup"))
	var meta2 = Meta.new()
	meta2.selected_bait = "glow_grub"
	check("bait select persists field",
		meta2.selected_bait == "glow_grub"
		and _has(FileAccess.get_file_as_string(
			"res://game/meta.gd"), "selected_bait"))
	print("round40: %d PASS, %d FAIL" % [44 - failures, failures])
	quit(1 if failures > 0 else 0)
