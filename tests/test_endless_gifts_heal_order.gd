extends SceneTree
## Micheal 2026-12-18: bandages always first consumable spot
## and always checked first for auto heal, cooked meat second
## always (not-healing loop fix). Endless locked until first
## prestige. Endless-only rare heart gifts, mailed at the farm
## mailbox, saved for the weekly friend choice; max hearts
## that week pays their legendary gift.
## Run: godot --headless --fixed-fps 60 -s tests/test_endless_gifts_heal_order.gd
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var Heal := load("res://game/heal_rules.gd")
	var Gifts := load("res://game/endless_gifts.gd")
	var RivalState := load("res://game/rival_state.gd")
	var Meta := load("res://game/meta.gd")
	# Heal order law, exact table.
	check("order bandage meat", Heal.AUTO_HEAL_ORDER == ["bandage", "cooked_meat"])
	for frac in [0.85, 0.7, 0.6, 0.4, 0.2]:
		check("bandage first at %s" % frac,
			Heal.auto_heal_choice(frac, 2, 2, false) == "bandage")
		check("bandage first hot at %s" % frac,
			Heal.auto_heal_choice(frac, 2, 2, true) == "bandage")
	check("meat second deep no bandage",
		Heal.auto_heal_choice(0.5, 0, 2, false) == "cooked_meat")
	check("meat waits scratch",
		Heal.auto_heal_choice(0.8, 0, 2, false) == "")
	check("no heal above 85",
		Heal.auto_heal_choice(0.9, 2, 2, false) == "")
	# Fixed consumable spots in the real hotbar.
	var hotbar = load("res://addons/ui/hotbar.gd").new()
	root.add_child(hotbar)
	await process_frame
	var bag = load("res://addons/inventory/inventory.gd").new()
	root.add_child(bag)
	# Meat first in bag: spot order must not follow acquisition.
	var items := {}
	for id in ["bandage", "cooked_meat"]:
		var it := Resource.new()
		it.set_meta("id", id)
		items[id] = it
	# Inventory add needs real items; use counts directly.
	bag.counts = {"cooked_meat": 2}
	bag.items = {}
	hotbar.bind(bag, null)
	check("meat second spot reserved",
		hotbar._touch_slots[0] == "bandage"
		and hotbar._touch_slots[1] == "cooked_meat",
		hotbar._touch_slots)
	bag.counts = {"bandage": 3, "cooked_meat": 0}
	hotbar._auto_assign()
	hotbar._refresh()
	check("bandage first meat second at zero",
		hotbar._touch_slots[0] == "bandage"
		and hotbar._touch_slots[1] == "cooked_meat",
		hotbar._touch_slots)
	hotbar._touch_slots[0] = "cooked_meat"
	hotbar._touch_slots[1] = "bandage"
	hotbar._auto_assign()
	check("swap cannot move consumable spots",
		hotbar._touch_slots[0] == "bandage"
		and hotbar._touch_slots[1] == "cooked_meat")
	# Endless lock: first prestige gate only.
	var meta = Meta.new()
	meta.victories_by_difficulty = {"0": 5, "1": 3, "2": 2}
	meta.victories = 10
	meta.classes_won = ["shield"]
	check("endless locked pre prestige", not meta.endless_unlocked())
	meta.victories_by_difficulty["3"] = 1
	meta.victories = 11
	# Round 82 law: Nightmare Act Four alone never opens
	# prestige; the Nightmare nemesis kill does.
	meta.nightmare_nemesis_wins = 1
	check("endless unlocks first prestige", meta.endless_unlocked())
	check("lock text names gate",
		"first prestige" in meta.endless_lock_text())
	var matches_text := FileAccess.get_file_as_string(
		"res://game/matches.gd")
	check("matches endless lock icon wired",
		matches_text.find("endless_unlocked") >= 0
		and matches_text.find("_add_lock(endless)") >= 0)
	# Drops: endless only, seeded positive control.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var non_endless := 0
	for i in 500:
		if Gifts.roll_drop(false, true, rng) != "":
			non_endless += 1
	check("no gift drops outside endless", non_endless == 0)
	rng.seed = 12345
	var drops := {}
	for i in 1000:
		var d: String = Gifts.roll_drop(true, true, rng)
		if d != "":
			drops[d] = int(drops.get(d, 0)) + 1
	var total_drops := 0
	for k in drops:
		total_drops += int(drops[k])
	check("endless rival drops rare but real",
		total_drops > 120 and total_drops < 300, drops)
	check("all gift tiers drop", drops.size() == 3, drops)
	# Same cap: everyone 10 hearts, nemesis refused.
	var state: Dictionary = RivalState.build(777, {})
	var names := {}
	for n in state:
		names[str(state[n]["disposition"])] = n
	var stock := {"heartseed": 5, "moonpetal": 5,
		"eclipse_keepsake": 5}
	var neutral: String = names["neutral"]
	var out: Dictionary = Gifts.mail_gift(stock, state, neutral,
		"eclipse_keepsake")
	check("mail neutral gains hearts", bool(out["ok"])
		and int(out["hearts"]) == 3 and int(out["max_hearts"]) == 10,
		out)
	state[neutral]["friendship"] = 1000
	out = Gifts.mail_gift(stock, state, neutral, "heartseed")
	check("same cap refuses waste at 1000", not bool(out["ok"])
		and str(out["reason"]) == "already_maxed"
		and int(stock["heartseed"]) == 5, out)
	var nemesis: String = names["nemesis"]
	var before: int = int(stock["heartseed"])
	out = Gifts.mail_gift(stock, state, nemesis, "heartseed")
	check("nemesis refuses gift kept", not bool(out["ok"])
		and int(stock["heartseed"]) == before
		and int(state[nemesis]["friendship"]) == 0, out)
	# Neutral threshold: enemy at 1 heart flips neutral,
	# same cap, nemesis never flips.
	var enemy0: String = names["enemy"]
	out = Gifts.mail_gift(stock, state, enemy0, "heartseed")
	check("enemy threshold becomes neutral", bool(out["ok"])
		and bool(out["became_neutral"])
		and str(state[enemy0]["disposition"]) == "neutral"
		and int(out["max_hearts"]) == 10, out)
	check("nemesis friendship never moves",
		RivalState.add_friendship(state[nemesis], 500) == 0
		and str(state[nemesis]["disposition"]) == "nemesis")
	# Weekly friend: swap disposition, lock choice, max pays.
	meta.rival_state = state
	meta.season_week = meta.week_key_now()
	meta.gift_stock = {"heartseed": 10, "moonpetal": 10,
		"eclipse_keepsake": 10}
	meta.mail = []
	var enemy: String = names["enemy"]
	out = meta.choose_weekly_friend(nemesis)
	check("nemesis never weekly friend", not bool(out["ok"]))
	out = meta.choose_weekly_friend(enemy)
	check("weekly friend chosen", bool(out["ok"])
		and str(state[enemy]["disposition"]) == "friendly", out)
	var split := {"friendly": 0, "neutral": 0, "enemy": 0,
		"nemesis": 0}
	for n in state:
		split[str(state[n]["disposition"])] += 1
	check("split earned neutral 1/3/5/1", split == {"friendly": 1,
		"neutral": 3, "enemy": 5, "nemesis": 1}, split)
	out = meta.choose_weekly_friend(neutral)
	check("weekly choice locked", not bool(out["ok"])
		and str(out["reason"]) == "already_chosen")
	# Max the friend: 1000 points of saved gifts.
	var legendary := ""
	for i in 4:
		out = meta.mail_gift(enemy, "eclipse_keepsake", 10)
		if str(out.get("legendary", "")) != "":
			legendary = str(out["legendary"])
	check("max hearts weekly friend", int(state[enemy]["friendship"]) == 1000
		and EndlessGifts_hearts(state[enemy]) == 10, state[enemy])
	check("legendary gift paid once", legendary == "gift_field"
		and meta.gift_field_unlocked, legendary)
	out = meta.mail_gift(enemy, "heartseed", 10)
	check("no second legendary no waste", not bool(out["ok"])
		and int(meta.gift_stock["heartseed"]) == 10)
	# Persistence: stock and choice survive save shape, wipe clears.
	var saved: Dictionary = meta.to_dict()
	var meta2 = Meta.new()
	meta2.apply_parsed(saved)
	check("gift stock persists",
		int(meta2.gift_stock.get("moonpetal", 0)) == 10
		and str(meta2.weekly_friend.get("name", "")) == enemy)
	meta2.wipe(4242, false)
	check("new game clears gifts and choice",
		meta2.gift_stock.is_empty() and meta2.weekly_friend.is_empty())
	# Hearts live on hub Rivals cards; mailbox mail only.
	var hub_text := FileAccess.get_file_as_string("res://game/hub.gd")
	check("hub rivals gift panel wired",
		hub_text.find("RivalGift_") >= 0
		and hub_text.find("choose_weekly_friend") >= 0
		and hub_text.find("mail_gift") >= 0)
	var card: Dictionary = load("res://game/rival_card.gd").build(
		{"name": enemy}, state[enemy], {}, enemy)
	var card_text := "\n".join(
		load("res://game/rival_card.gd").lines(card))
	check("card weekly friend max hearts",
		"weekly friend" in card_text and int(card["max_hearts"]) == 10,
		card_text)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func EndlessGifts_hearts(entry: Dictionary) -> int:
	return mini(10, int(entry["friendship"]) / 100)
