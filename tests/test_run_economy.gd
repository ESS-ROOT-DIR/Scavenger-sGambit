extends SceneTree
## Run economy pins per docs/RUN_ECONOMY.md, standalone.
## Run: godot --headless -s tests/test_run_economy.gd

const RunEconomy := preload("res://game/run_economy.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var haul := [{"tier": 1, "count": 10}, {"tier": 3, "count": 2},
		{"tier": 5, "count": 1}]
	check("unused materials convert to gold home",
		RunEconomy.convert_home(haul, true) == 100 + 160 + 500,
		RunEconomy.convert_home(haul, true))
	check("death converts nothing", RunEconomy.convert_home(haul, false) == 0)
	check("tier 1 and 2 never drop gems",
		RunEconomy.gem_chance_harvest(1) == 0.0
		and RunEconomy.gem_chance_harvest(2) == 0.0)
	check("tier 3 plus small premium chance",
		RunEconomy.gem_chance_harvest(3) == 0.05
		and RunEconomy.gem_chance_harvest(4) == 0.08
		and RunEconomy.gem_chance_harvest(5) == 0.12)
	check("enemy tiny premium chance, elite higher",
		RunEconomy.gem_chance_enemy(false) == 0.03
		and RunEconomy.gem_chance_enemy(true) == 0.10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var drops := 0
	for i in 10000:
		if RunEconomy.roll_gem(RunEconomy.gem_chance_harvest(3), rng):
			drops += 1
	check("tier 3 roll rate near 5 percent", drops > 350 and drops < 650, drops)
	check("zero chance never drops",
		not RunEconomy.roll_gem(0.0, rng))
	check("gold ore instant coins pinned at 100",
		RunEconomy.GOLD_ORE_INSTANT_COINS == 100)
	check("duplicate heirloom weapon melts to gold",
		RunEconomy.duplicate_weapon_gold(3) == 320)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
