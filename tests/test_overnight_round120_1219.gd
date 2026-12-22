extends SceneTree
## Round one hundred twenty (Micheal 2026-12-22):
## quest rows must display what a claim actually pays,
## and rewards must be worth tracking down, higher than
## ordinary earnings. Display read 200 / 5000 gold while
## _pay_quest_reward halved gold on pay: 100 / 2500.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var MiniQuests = load("res://game/mini_quests.gd")
	var Meta = load("res://game/meta.gd")
	# Raised table, shaping for Micheal's feel: each
	# claim covers a real sink (first plot 500 gold,
	# can/rod premium, a class step in shards).
	var want := {
		"wood": {"gold": 500}, "stone": {"gold": 500},
		"herb": {"shards": 100}, "iron": {"gems": 50},
		"ironwood": {"shards": 150},
		"mithril": {"gems": 100},
		"heartwood": {"shards": 250},
		"gold": {"gems": 150}}
	var table_ok := true
	for q in MiniQuests.QUESTS:
		if q["reward"] != want[str(q["id"])]:
			table_ok = false
	check("quest rewards raised worth tracking",
		table_ok, MiniQuests.QUESTS)
	# Display equals payout, every quest: fresh meta,
	# quota met, claim delta equals the row's reward
	# and the reward_text the hub prints.
	var display_ok := true
	var detail: Array = []
	for q in MiniQuests.QUESTS:
		var meta = Meta.new()
		meta.collected = MiniQuests.clean_collected(
			{str(q["item"]): int(q["quota"])})
		meta.mini_quests_claimed = []
		meta.final_gift_claimed = false
		meta.gold = 0
		meta.gems = 0
		meta.shards = 0
		var paid: Dictionary = meta.claim_mini_quest(
			str(q["id"]))
		var r: Dictionary = q["reward"]
		var row_ok: bool = paid == r \
			and meta.gold == int(r.get("gold", 0)) \
			and meta.gems == int(r.get("gems", 0)) \
			and meta.shards == int(r.get("shards", 0)) \
			and MiniQuests.reward_text(r) != ""
		if not row_ok:
			display_ok = false
			detail.append([q["id"], paid, meta.gold,
				meta.gems, meta.shards])
	check("displayed reward is paid reward, all quests",
		display_ok, detail)
	# Final gift: same law, no halving on the big one.
	var meta2 = Meta.new()
	meta2.collected = MiniQuests.clean_collected({})
	meta2.mini_quests_claimed = []
	meta2.final_gift_claimed = false
	meta2.gold = 0
	meta2.gems = 0
	meta2.shards = 0
	for q in MiniQuests.QUESTS:
		meta2.collected[str(q["item"])] = int(q["quota"])
		meta2.claim_mini_quest(str(q["id"]))
	var gold_before: int = meta2.gold
	var gift: Dictionary = meta2.claim_final_gift()
	check("final gift pays displayed 5000 gold whole",
		int(gift.get("gold", 0)) == 5000
		and meta2.gold - gold_before == 5000
		and MiniQuests.reward_text(gift)
			== "5000 gold + 250 gems + 500 Soul Shards",
		[gift, meta2.gold - gold_before])
	# Lifetime totals the panel adds up to.
	check("lifetime quest totals 6000/550/1000",
		meta2.gold == 6000 and meta2.gems == 550
		and meta2.shards == 1000,
		[meta2.gold, meta2.gems, meta2.shards])
	# Ordinary gold earnings still halve; quest gold
	# is the named exemption, like ads and gold nodes.
	var meta3 = Meta.new()
	meta3.gold = 0
	check("ordinary gold still halved, quest exempt",
		meta3.earn_gold(200) == 100 and meta3.gold == 100,
		meta3.gold)
	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
