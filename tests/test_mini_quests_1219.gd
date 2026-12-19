extends SceneTree
## Mini quests (Micheal 2026-12-19): one-time collect
## quotas over lifetime collected stats, earn gate is the
## quota, click pays gold/gems/shards once, every quota
## claimed unlocks the unnamed final gift.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func finish_transition(main: Node) -> void:
	for i in 500:
		if main._transition_stage < 0: break
		main._tick_act_transition(0.04)
func _init() -> void:
	var MiniQuests = load("res://game/mini_quests.gd")
	var Meta = load("res://game/meta.gd")
	# Clean: junk, negatives, unknown items/ids out.
	var collected: Dictionary = MiniQuests.clean_collected(
		{"wood": 300, "stone": -5, "bogus": 99, "herb": "x"})
	var claimed: Array = MiniQuests.clean_claimed(
		["wood", "wood", "bogus", 7])
	check("clean collected and claimed",
		int(collected["wood"]) == 300
		and int(collected["stone"]) == 0
		and int(collected["herb"]) == 0
		and not collected.has("bogus")
		and claimed == ["wood"], [collected, claimed])
	MiniQuests.record(collected, "wood", 10)
	MiniQuests.record(collected, "bogus", 10)
	MiniQuests.record(collected, "wood", -5)
	check("record known positive only",
		int(collected["wood"]) == 310, collected)
	var wood_q: Dictionary = MiniQuests.quest("wood")
	check("quota met claimable, claimed not",
		MiniQuests.quota_met(collected, wood_q)
		and MiniQuests.claimable(collected, [], wood_q)
		and not MiniQuests.claimable(collected, claimed, wood_q)
		and MiniQuests.progress(collected, wood_q)
			== int(wood_q["quota"]), collected)

	# Earn gate in meta: unmet refuses paying nothing,
	# met pays once, second click refuses.
	var meta = Meta.new()
	meta.collected = MiniQuests.clean_collected({})
	meta.mini_quests_claimed = []
	meta.final_gift_claimed = false
	meta.gold = 0
	meta.gems = 0
	meta.shards = 0
	check("unmet quota refuses, pays nothing",
		meta.claim_mini_quest("wood").is_empty()
		and meta.gold == 0
		and meta.mini_quests_claimed.is_empty(), meta.gold)
	meta.collected["wood"] = int(wood_q["quota"])
	var paid: Dictionary = meta.claim_mini_quest("wood")
	check("met quota pays reward once",
		int(paid.get("gold", 0)) == 200 and meta.gold == 200
		and meta.claim_mini_quest("wood").is_empty()
		and meta.gold == 200, [paid, meta.gold])
	check("unknown quest refuses",
		meta.claim_mini_quest("bogus").is_empty()
		and meta.gold == 200, meta.gold)
	# Final gift locked until every quota claimed.
	check("final gift locked early",
		meta.claim_final_gift().is_empty()
		and not meta.final_gift_claimed, meta.gold)
	for q in MiniQuests.QUESTS:
		meta.collected[str(q["item"])] = int(q["quota"])
		meta.claim_mini_quest(str(q["id"]))
	check("all quotas claimed",
		MiniQuests.all_claimed(meta.mini_quests_claimed)
		and meta.mini_quests_claimed.size()
			== MiniQuests.QUESTS.size(),
		meta.mini_quests_claimed)
	var gold_before: int = meta.gold
	var gems_before: int = meta.gems
	var shards_before: int = meta.shards
	var gift: Dictionary = meta.claim_final_gift()
	check("final gift pays large once",
		int(gift.get("gold", 0)) == 5000
		and meta.gold - gold_before == 5000
		and meta.gems - gems_before == 250
		and meta.shards - shards_before == 500
		and meta.claim_final_gift().is_empty()
		and meta.gold - gold_before == 5000,
		[gift, meta.gold, meta.gems, meta.shards])
	# Persistence roundtrip and wipe.
	var meta2 = Meta.new()
	meta2.apply_parsed(meta.to_dict())
	check("quests survive save roundtrip",
		int(meta2.collected["wood"]) == int(wood_q["quota"])
		and MiniQuests.all_claimed(meta2.mini_quests_claimed)
		and meta2.final_gift_claimed, meta2.collected)
	meta2.wipe(0, false)
	check("new game wipe clears quests",
		meta2.collected.is_empty()
		and meta2.mini_quests_claimed.is_empty()
		and not meta2.final_gift_claimed, meta2.collected)

	# Live: node yields record collected at the grant.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.difficulty = 0
	main._meta.collected = MiniQuests.clean_collected({})
	main._reset_run(false)
	main._start_run("shield")
	finish_transition(main)
	var node: Node = null
	for n in main._nodes:
		if n.kind == "tree":
			node = n
			break
	var item_id := str(node.item.id)
	var per_yield: int = int(node.get_meta("tier", 1))
	main._grant_node_yields(node, main._player, 3)
	check("live yields record collected",
		int(main._meta.collected[item_id]) == per_yield * 3,
		[item_id, main._meta.collected])
	main.queue_free()
	await process_frame

	# Hub panel: ready claim lit and clickable, unmet dark.
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._meta.collected = MiniQuests.clean_collected(
		{"wood": int(wood_q["quota"])})
	hub._meta.mini_quests_claimed = []
	hub._meta.final_gift_claimed = false
	hub._meta.gold = 0
	hub._toggle_quests()
	await process_frame
	var claim_b: Button = hub.find_child(
		"QuestClaim_wood", true, false)
	var stone_b: Button = hub.find_child(
		"QuestClaim_stone", true, false)
	var gift_b: Button = hub.find_child(
		"QuestClaim_final_gift", true, false)
	check("panel claim ready, unmet and gift dark",
		claim_b != null and not claim_b.disabled
		and stone_b != null and stone_b.disabled
		and gift_b != null and gift_b.disabled,
		[claim_b, stone_b, gift_b])
	claim_b.pressed.emit()
	await process_frame
	await process_frame
	var claim_b2: Button = hub.find_child(
		"QuestClaim_wood", true, false)
	check("panel click pays and locks",
		hub._meta.gold == 200
		and claim_b2 != null and claim_b2.disabled
		and claim_b2.text == "Claimed",
		[hub._meta.gold, claim_b2])
	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
