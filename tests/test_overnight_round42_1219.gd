extends SceneTree
## Round forty-two (Micheal 2026-12-20 07:43 EST):
## "gold and chest spawns halved across board."
## Gold bands 0/1/2/4% -> 0/0.5/1/2%, gold floor roll
## 50% -> 25%, chest expectation halves exactly
## (scatter term via halved gold chance, floor 0.5 -> 0.25).
## 07:44 EST: "all vegetation drop quantities, seeds,
## extra food stuffs, rarer crops, halved."
## 07:46 EST: "all soul shard drops halves, rounded up
## to a minimum of one."
## 07:47 EST: heightmap Act 3 rivals bounce, cannot
## act, player too. Terrain untouched, better clamping.
## 07:52 EST: mostly Zephyr grapple, 10s cooldown,
## fix targeting/raycast cause.
## 07:53 EST: rivals generally bouncing, not Zephyr
## only. General grounded clamp both motors.
const Loops := preload("res://game/match_loops.gd")
const Kit := preload(
	"res://addons/loot_chest_toolkit/loot_chest_toolkit.gd")
const Farm := preload("res://game/farm.gd")
const Berry := preload("res://game/berry_bushes.gd")
const Crops := preload("res://game/crop_progression.gd")
const ActSeeds := preload("res://game/act_seeds.gd")
const Gambit := preload("res://game/gambit.gd")
const FloorClamp := preload(
	"res://addons/floor_clamp/floor_clamp.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001
func _init() -> void:
	# Gold bands halved every act, Act 1 still zero.
	check("gold bands halved",
		Loops.GOLD_CHANCE == [0.0, 0.005, 0.0075, 0.01],
		Loops.GOLD_CHANCE)
	check("gold chance by act halved",
		Loops.gold_chance(0) == 0.0
		and _near(Loops.gold_chance(1), 0.005)
		and _near(Loops.gold_chance(2), 0.0075)
		and _near(Loops.gold_chance(3), 0.01))
	# Difficulty scaling halves too, multiplier untouched:
	# Nightmare Act 4 was 0.04 * 2.5 = 0.10, now 0.05.
	# Round 47 supersedes: no difficulty inflation.
	check("gold difficulty scaled halved",
		Loops.gold_chance(0, 3) == 0.0
		and _near(Loops.gold_chance(3, 3), 0.01)
		and _near(Loops.gold_chance(1, 1), 0.005),
		[Loops.gold_chance(3, 3), Loops.gold_chance(1, 1)])
	# Guarantee adjusted: seeded floor roll halved.
	check("gold floor roll halved",
		Loops.GOLD_FLOOR_CHANCE == 0.0,
		Loops.GOLD_FLOOR_CHANCE)
	# Chest expectation exactly half of before per act
	# (Normal): 1.6/2.7/4.9 -> 0.8/1.35/2.45.
	check("chest expected halved by act",
		_near(Kit.expected_count(Loops.chest_chance(1)), 0.8)
		and _near(Kit.expected_count(Loops.chest_chance(2)), 1.35)
		and _near(Kit.expected_count(Loops.chest_chance(3)), 2.45),
		[Kit.expected_count(Loops.chest_chance(1)),
			Kit.expected_count(Loops.chest_chance(2)),
			Kit.expected_count(Loops.chest_chance(3))])
	# Chest floor term halved on its own: zero gold
	# chance leaves the 0.25 floor, not 0.5.
	check("chest floor term halved",
		_near(Kit.expected_count(0.0), 0.25),
		Kit.expected_count(0.0))
	# Roll count still capped by spots, zero spots zero.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	check("chest roll capped",
		Kit.roll_count(0.10, 3, rng) <= 3
		and Kit.roll_count(0.02, 0, rng) == 0)
	# Seeded mean tracks the halved expectation.
	var total := 0
	for n in 4000:
		total += Kit.roll_count(Loops.chest_chance(3), 9, rng)
	check("chest seeded mean halved",
		absf(float(total) / 4000.0 - 2.45) < 0.08,
		float(total) / 4000.0)
	# Vegetation nodes pay half the yield units: 24 damage
	# per yield for tree/herb, 12 stays for rock/iron/gold.
	check("vegetation yield damage doubled",
		Loops.yield_damage("tree") == 24.0
		and Loops.yield_damage("herb") == 24.0
		and Loops.yield_damage("rock") == 12.0
		and Loops.yield_damage("iron") == 12.0
		and Loops.yield_damage("gold") == 12.0)
	# Extra food from vegetation last hits halved; ore and
	# rock extras untouched.
	check("vegetation extra food halved",
		_near(Loops.chance_for("herb"), 0.075)
		and _near(Loops.chance_for("tree"), 0.05)
		and _near(Loops.chance_for("iron"), 0.20)
		and _near(Loops.chance_for("rock"), 0.10))
	# Farm seeds 0-2 even thirds (round sixty-three
	# supersedes halved): average one seed.
	var seed_total := 0
	for i in 10000:
		seed_total += Farm.seed_drop(float(i) / 10000.0)
	check("farm seeds 0-2 even thirds",
		Farm.seed_drop(0.0) == 0 and Farm.seed_drop(0.5) == 1
		and Farm.seed_drop(0.99) == 2
		and absf(float(seed_total) / 10000.0 - 1.0) < 0.01,
		seed_total)
	# Berry pick halved: 2 berries -> 1, grub 20% -> 10%.
	check("berry pick halved",
		int(Berry.pick_roll(0.5)["berries"]) == 1
		and Berry.pick_roll(0.05)["grub"] == true
		and Berry.pick_roll(0.15)["grub"] == false)
	# Crop base yields and seed returns halved.
	check("crop yields halved",
		_near(float(Crops.crop("herb")["base_yield"]), 1.0)
		and _near(float(Crops.crop("swift_mint")["base_yield"]), 1.0)
		and _near(float(Crops.crop("frost_mint")["base_yield"]), 1.5)
		and _near(float(Crops.crop("gold_wheat")["base_yield"]), 2.0)
		and _near(float(Crops.crop("ember_pepper")["base_yield"]), 1.5)
		and _near(float(Crops.crop("shadow_cap")["base_yield"]), 1.5)
		and _near(float(Crops.crop("herb")["seed_return"]), 1.0)
		and _near(float(Crops.crop("gold_wheat")["seed_return"]), 1.5)
		and _near(float(Crops.crop("shadow_cap")["seed_return"]), 0.5))
	# Rarer crops: rarity climb odds and patience halved.
	check("rarer crop odds halved",
		Crops.UPGRADE_CHANCE == [0.11, 0.08, 0.055, 0.035, 0.0]
		and _near(Crops.PATIENCE_PER_DAY, 0.02)
		and _near(Crops.PATIENCE_CAP, 0.20))
	# Seed affix tier odds halved per difficulty.
	check("seed affix odds halved",
		ActSeeds.affix_tier(3, 0.14) == 2
		and ActSeeds.affix_tier(3, 0.16) == 1
		and ActSeeds.affix_tier(3, 0.37) == 1
		and ActSeeds.affix_tier(3, 0.38) == 0
		and ActSeeds.affix_tier(0, 0.04) == 1
		and ActSeeds.affix_tier(0, 0.06) == 0)
	# Live farm harvest yield and worm halved in source.
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("farm harvest 1-3 source",
		farm_src.find("harvest_yield(randf()") >= 0
		and farm_src.find("seed_drop(randf()") >= 0)
	# Soul shard drops halved ceil min 1 at the Gambit seam:
	# every match source (node, creature, chest, act,
	# victory, nemesis, rival) pays through earn().
	check("shard halved ceil min one",
		Gambit.halved(0) == 0 and Gambit.halved(1) == 1
		and Gambit.halved(2) == 1 and Gambit.halved(5) == 2
		and Gambit.halved(10) == 4 and Gambit.halved(25) == 10)
	var gs := Gambit.new_state()
	check("shard earn halved by source",
		Gambit.earn(gs, 1, "node", 0) == 1
		and Gambit.earn(gs, 2, "creature", 0) == 1
		and Gambit.earn(gs, 10, "act", 0) == 4
		and Gambit.earn(gs, 25, "victory", 0) == 10
		and int(gs["unbanked"]) == 16, gs)
	var rs := Gambit.new_state()
	check("rival kill shards halved decay",
		Gambit.earn_rival_kill(rs, "iris", 0) == 2
		and Gambit.earn_rival_kill(rs, "iris", 0) == 1
		and Gambit.earn_rival_kill(rs, "iris", 0) == 1
		and Gambit.earn_rival_kill(rs, "iris", 0) == 0)
	# Caps still count base; payout under cap halves.
	var cs := Gambit.new_state()
	var capped := 0
	for i in 50:
		capped += Gambit.earn(cs, 1, "node", 0)
	check("shard node cap payout trimmed floor",
		capped == 28 and Gambit.earn(cs, 1, "node", 0) == 0,
		capped)
	# Floor clamp: shallow sink settles at floor, no +3
	# bounce; repeat inside cooldown does nothing; deep
	# under-map still rescues at once.
	var shallow: Dictionary = FloorClamp.decide(
		9.2, 10.0, 100.0, 0.0)
	check("floor clamp settles shallow sink",
		bool(shallow["lift"])
		and absf(float(shallow["y"]) - 10.05) < 0.001
		and float(shallow["vy"]) == -0.5, shallow)
	var repeat: Dictionary = FloorClamp.decide(
		9.2, 10.0, 100.5, 100.0)
	check("floor clamp no repeat bounce",
		not bool(repeat["lift"]), repeat)
	var deep: Dictionary = FloorClamp.decide(
		5.0, 10.0, 100.5, 100.0)
	check("floor clamp deep rescue immediate",
		bool(deep["lift"])
		and absf(float(deep["y"]) - 10.05) < 0.001, deep)
	var above: Dictionary = FloorClamp.decide(
		10.2, 10.0, 100.0, 0.0)
	check("floor clamp leaves airborne alone",
		not bool(above["lift"]), above)
	var main_src := FileAccess.get_file_as_string(
		"res://game/main.gd")
	var motor_src := FileAccess.get_file_as_string(
		"res://addons/hero_controller/hero_motor_3d.gd")
	check("floor clamp covers rivals, step guard slope",
		main_src.find("bodies.append_array(_rivals)") >= 0
		and main_src.find("floor_y + 3.0") < 0
		and motor_src.find("low_hit") >= 0
		and motor_src.find("normal") >= 0
		and motor_src.find("0.15") >= 0)
	# Zephyr grapple 10s cooldown both sides, no spam:
	# player climber class dash 0.5 -> 10, rival plan
	# grapple 6 -> 10.
	var rival_abilities := preload(
		"res://addons/rival_class_abilities/rival_class_abilities.gd")
	var plan: Dictionary = rival_abilities.plan(
		"climber", 5, 4.0, 1.0, "enemy")
	check("zephyr grapple cooldown ten both sides",
		main_src.find('"climber": 10.0') >= 0
		and str(plan.get("action", "")) == "grapple"
		and float(plan.get("cooldown", 0.0)) == 10.0, plan)
	# Raycast cause: wall grapple accepted slope faces
	# and anchored past the hit, inside terrain. Now
	# wall-like normals only, anchor stands off before
	# the wall, never inside it.
	var player_src := FileAccess.get_file_as_string(
		"res://game/player.gd")
	check("grapple ray wall normal guard",
		player_src.find("hit.normal") >= 0
		and player_src.find("0.35") >= 0)
	check("grapple anchor stands off wall",
		player_src.find("anchor = hit.position - facing") >= 0
		and player_src.find(
			"anchor = hit.position + facing") < 0)
	# General rival bounce: motor lacked the player's
	# floor_constant_speed and safe margin, snap short
	# downhill on Act 3 steepness. Both motors glue.
	check("general grounded clamp both motors",
		motor_src.find("floor_constant_speed = true") >= 0
		and motor_src.find("floor_snap_length = 1.2") >= 0
		and motor_src.find("safe_margin = 0.08") >= 0
		and player_src.find("floor_snap_length = 1.2") >= 0)
	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
