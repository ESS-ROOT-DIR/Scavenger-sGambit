extends SceneTree
## Round one hundred thirty-six (Micheal
## 2026-12-22 18:05 EST): gold from regular
## selling runs high; shards and premium fine.
## Superseded minutes later, same evening: no
## selling materials for gold at all. Act-win
## bag clear and end-run conversion pay zero;
## gold nodes, chests, quest gold, duplicate
## weapon melt, gem chances untouched.
const RunEconomy := preload(
	"res://game/run_economy.gd")
const Meta := preload("res://game/meta.gd")
var failures := 0
var passes := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)
func _init() -> void:
	check("melt table halved above tier one",
		RunEconomy.GOLD_BY_TIER == {
			1: 1, 2: 2, 3: 4, 4: 10, 5: 25},
		RunEconomy.GOLD_BY_TIER)
	# Representative leftover act haul: regular
	# materials must not outpay a gold node plus
	# a chest on their own.
	var haul := [{"tier": 1, "count": 200},
		{"tier": 2, "count": 50},
		{"tier": 3, "count": 20},
		{"tier": 4, "count": 5}]
	var raw := RunEconomy.convert_home(haul, true)
	check("representative haul sells for nothing",
		raw == 0, raw)
	check("paid after earn halving still nothing",
		Meta.halved_gold(raw) == 0,
		Meta.halved_gold(raw))
	check("death still converts nothing",
		RunEconomy.convert_home(haul, false) == 0)
	check("duplicate melt rides sell table",
		RunEconomy.duplicate_weapon_gold(3) == 16
		and RunEconomy.duplicate_weapon_gold(4) == 40,
		[RunEconomy.duplicate_weapon_gold(3),
			RunEconomy.duplicate_weapon_gold(4)])
	# Premium fine means premium untouched.
	check("premium chances untouched",
		RunEconomy.gem_chance_harvest(3) == 0.05
		and RunEconomy.gem_chance_harvest(4) == 0.08
		and RunEconomy.gem_chance_harvest(5) == 0.12
		and RunEconomy.gem_chance_enemy(false) == 0.03
		and RunEconomy.gem_chance_enemy(true) == 0.10)
	check("gold node instant untouched",
		RunEconomy.GOLD_ORE_INSTANT_COINS == 100)
	var doc := FileAccess.get_file_as_string(
		"res://docs/RUN_ECONOMY.md")
	check("run economy doc matches no-sell law",
		"never auto-sell" in doc
		and not "pays 500" in doc,
		"stale sell doc")
	print("passes: ", passes,
		" failures: ", failures)
	quit(1 if failures > 0 else 0)
