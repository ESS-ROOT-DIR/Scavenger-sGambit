extends SceneTree
## Round forty-five (Micheal 2026-12-20 08:26 EST):
## "except for ads and gold nodes, reduce all gold
## earnings by half, rounded down, if that sets
## something below one, round up to one. only
## integers, no change to calculate."
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var Meta = load("res://game/meta.gd")
	check("halve 100 to 50", Meta.halved_gold(100) == 50)
	check("halve 101 floor 50", Meta.halved_gold(101) == 50)
	check("halve 3 floor 1", Meta.halved_gold(3) == 1)
	check("halve 1 min 1", Meta.halved_gold(1) == 1)
	check("halve 0 stays 0", Meta.halved_gold(0) == 0)
	check("halve negative 0", Meta.halved_gold(-5) == 0)
	var m = Meta.new()
	m.gold = 0
	var paid: int = m.earn_gold(101)
	check("earn_gold pays halved", paid == 50 and m.gold == 50, [paid, m.gold])
	paid = m.earn_gold(100, true)
	check("exempt gold node full", paid == 100 and m.gold == 150, [paid, m.gold])
	paid = m.earn_gold(1)
	check("earn 1 pays 1", paid == 1 and m.gold == 151, [paid, m.gold])
	paid = m.earn_gold(0)
	check("earn 0 pays 0", paid == 0 and m.gold == 151, [paid, m.gold])
	# Quest reward gold halved, gems untouched.
	m.gold = 0
	m.gems = 0
	m._pay_quest_reward({"gold": 201, "gems": 7, "shards": 0})
	check("quest gold halved floor", m.gold == 100, m.gold)
	check("quest gems untouched", m.gems == 7, m.gems)
	# Ad gold untouched: full 50 through claim gate.
	var m3 = Meta.new()
	m3.gold = 0
	var ad: Dictionary = m3.claim_ad_reward("farm_gold", "farm",
		"sdk:test45", 1700000000)
	check("ad claim ok", bool(ad.get("ok", false)), ad)
	check("ad gold full 50", m3.gold == 50, m3.gold)
	check("legendary fallback halves 125",
		Meta.halved_gold(250) == 125)
	# Plot buy deducts ember, never gains.
	var m2 = Meta.new()
	m2.plot_count = 1
	m2.gold = 10000
	m2.shards = 10000
	m2.gems = 10000
	m2.embers = 5
	check("plot buy succeeds", m2.buy_plot())
	check("plot ember deducted 1", m2.embers == 4, m2.embers)
	var m4 = Meta.new()
	check("relic cap 1 pre-normal", m4.relic_cap() == 1)
	m4.victories_by_difficulty = {"0": 1}
	check("relic cap 2 beat normal", m4.relic_cap() == 2)
	m4.victories_by_difficulty = {"0": 1, "1": 1}
	check("relic cap 3 beat hard", m4.relic_cap() == 3)
	m4.victories_by_difficulty = {"0": 1, "1": 1, "2": 1}
	check("relic cap 4 beat hell", m4.relic_cap() == 4)
	m4.victories_by_difficulty = {"0": 1, "1": 1, "2": 1, "3": 1}
	check("relic cap 4 beat nightmare", m4.relic_cap() == 4)
	m4.endless_relic_slot = true
	check("relic cap 5 endless slot", m4.relic_cap() == 5)
	check("brought meal icon exists",
		ResourceLoader.exists("res://assets/icons/brought_meal.png"))
	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
