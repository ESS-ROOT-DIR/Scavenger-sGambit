extends SceneTree
## Round one hundred eight: Classes relic JSON leak plus
## Claude pre-AAB audit: gift field, PC, hearts, neutral
## trade / enemy raid, daily gems, weekly favor.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	var meta = hub._meta
	meta.ensure_rivals(12345)
	# Classes card relic detail: affix in plain words,
	# never the stored dictionary / JSON shape.
	meta.earned_relic_affixes = {"atlas": {
		"blink_strike": {"rarity": "legendary",
			"affix_id": "stormheart"}}}
	hub._show_class_relic_detail("atlas", "blink_strike")
	await process_frame
	var detail: Label = hub.find_child(
		"ClassRelicDetail", true, false)
	var detail_words := detail.text if detail else ""
	check("class relic affix plain no json",
		"Legendary Stormheart" in detail_words
		and "+12% damage" in detail_words
		and "{" not in detail_words
		and "affix_id" not in detail_words
		and "effects" not in detail_words, detail_words)
	# Gift field: a real legendary favor after sprinkler,
	# and the second field renders plots nine to fifteen.
	var Gifts = load("res://game/endless_gifts.gd")
	var Grants = load("res://game/gift_grants.gd")
	var state := {"Iris": {"disposition": "friendly",
		"friendship": 1000}}
	var weekly := {"week": "season_1", "name": "Iris",
		"legendary_claimed": false}
	var owned := {"has_home_pc": true, "has_epic_rod": true,
		"has_epic_hoe": true, "has_cook_set": true,
		"has_sprinkler": true, "gift_field_unlocked": false}
	check("gift field due after sprinkler",
		Gifts.legendary_due(weekly, state, "season_1", owned) \
			== "gift_field",
		Gifts.legendary_due(weekly, state, "season_1", owned))
	var grant: Dictionary = Grants.grant(owned, "gift_field",
		state["Iris"])
	check("gift field grant sets unlock",
		bool(grant.get("granted", false))
		and bool(grant.get("set", {}).get(
			"gift_field_unlocked", false)), grant)
	var Layout = load("res://game/farm_layout.gd")
	check("gift field plots nine to fifteen render",
		Layout.plot_positions(15, true).size() == 15
		and Layout.plot_positions(15, false).size() == 8
		and Layout.build(12345, 15, true)["plots"].size() == 15,
		[Layout.plot_positions(15, true).size(),
			Layout.plot_positions(15, false).size()])
	owned["gift_field_unlocked"] = true
	check("radio due before victrola final gifts",
		Gifts.legendary_due(weekly, state, "season_1", owned)
			== "radio")
	owned["has_radio"] = true
	var victrola: Dictionary = Grants.grant(
		owned, "victrola", state["Iris"])
	var Meta = load("res://game/meta.gd")
	var mm = Meta.new()
	mm.has_radio = true
	mm.has_victrola = true
	mm.save_meta("user://round108_meta.json")
	var mm2 = Meta.new()
	mm2.load_meta("user://round108_meta.json")
	check("victrola final gift grants and persists",
		Gifts.legendary_due(weekly, state, "season_1", owned)
			== "victrola"
		and bool(victrola.get("set", {}).get(
			"has_victrola", false))
		and mm2.has_radio and mm2.has_victrola,
		[victrola, mm2.has_radio, mm2.has_victrola])
	# Hearts and weekly favor live on Rivals cards; mailbox
	# stays mail only. Stock in hand, pick not yet made.
	meta.apply_weekly_season()
	meta.gift_stock = {"heartseed": 2, "moonpetal": 1,
		"eclipse_keepsake": 1}
	meta.weekly_friend = {}
	for person in meta.rival_state:
		meta.rival_state[person]["friendship"] = 0
		meta.rival_state[person]["herbs"] = 40
		meta.rival_state[person]["crops"] = 40
		meta.rival_state[person]["stock_gold"] = 400
		meta.rival_state[person]["interact_day"] = 0
		meta.rival_state[person]["stock_day"] = \
			hub._farm_day_now()
	var neutral := ""
	var enemy := ""
	for person in meta.rival_state:
		var disp := str(meta.rival_state[person]["disposition"])
		if disp == "neutral" and neutral == "":
			neutral = person
		if disp == "enemy" and enemy == "":
			enemy = person
	meta.gold = 0
	hub._toggle_rivals()
	for i in 5:
		await process_frame
	var gift_b: Button = hub.find_child(
		"RivalGift_" + enemy + "_heartseed", true, false)
	var pick_b: Button = hub.find_child(
		"WeeklyFriend_" + enemy, true, false)
	check("hearts gift and weekly favor buttons live",
		gift_b != null and not gift_b.disabled
		and pick_b != null and not pick_b.disabled,
		[gift_b, pick_b, enemy])
	if gift_b:
		gift_b.pressed.emit()
		await process_frame
	check("send heart gift consumes and raises hearts",
		int(meta.gift_stock.get("heartseed", 0)) == 1
		and int(meta.rival_state[enemy]["friendship"]) == 100,
		[meta.gift_stock, meta.rival_state[enemy]])
	pick_b = hub.find_child(
		"WeeklyFriend_" + enemy, true, false)
	if pick_b:
		pick_b.pressed.emit()
		await process_frame
	check("weekly favor pick locks current week",
		str(meta.weekly_friend.get("name", "")) == enemy
		and str(meta.weekly_friend.get("week", "")) \
			== meta.season_week
		and str(meta.rival_state[enemy]["disposition"]) \
			== "friendly",
		[meta.weekly_friend, meta.rival_state[enemy]])
	# Neutral trade and enemy raid ready state tells truth:
	# neutral trade free since round 109, lit at 0 gold;
	# stocked enemy raid enabled, then disabled same day.
	meta.gold = 0
	hub._refresh_rivals()
	await process_frame
	var trade_b: Button = hub.find_child(
		"RivalInteract_" + neutral, true, false)
	# Round 109 law: neutral trade is free, so no gold
	# still lights it.
	check("neutral trade free without gold",
		trade_b != null and not trade_b.disabled
		and "Free trade" in trade_b.text,
		trade_b.text if trade_b else "missing")
	var raid_person := ""
	for person in meta.rival_state:
		if str(meta.rival_state[person]["disposition"]) \
				== "enemy":
			raid_person = person
			break
	var raid_b: Button = hub.find_child(
		"RivalInteract_" + raid_person, true, false)
	var raid_ready: bool = raid_b != null \
		and not raid_b.disabled
	if raid_b and raid_ready:
		raid_b.pressed.emit()
		await process_frame
	raid_b = hub.find_child(
		"RivalInteract_" + raid_person, true, false)
	check("enemy raid once then disabled today",
		raid_ready and raid_b != null and raid_b.disabled
		and "today" in raid_b.text.to_lower(),
		[raid_ready, raid_b.text if raid_b else "missing"])
	# Stale weekly favor never tags this week's card.
	meta.weekly_friend = {"week": "season_-1", "name": enemy,
		"legendary_claimed": false}
	hub._refresh_rivals()
	await process_frame
	var stale_tag := false
	var stale_texts: Array = []
	for label in hub.find_children("*", "Label", true, false):
		if "weekly friend" in label.text:
			stale_tag = true
			stale_texts.append(label.text)
	check("stale weekly favor tag hidden", not stale_tag,
		[stale_texts, meta.weekly_friend, meta.season_week])
	# Daily gems: one shared cap across farm, hub, results.
	var Ads = load("res://game/ad_rewards.gd")
	var ads: Dictionary = Ads.new_state()
	var paid := 0
	for spec in [["farm_gems", "farm", 100000],
			["gemstore_gems", "hub", 103700],
			["results_gems", "results", 103701],
			["farm_gems", "farm", 107400]]:
		if bool(Ads.claim(ads, spec[0], spec[1],
				"sdk:r108-%d" % paid, int(spec[2]),
				"2026-12-22").get("ok", false)):
			paid += 1
	check("daily gems shared cap three", paid == 3, paid)
	# PC shelf: owning one cartridge never collapses the
	# nine-game shelf Micheal already plays.
	var farm_src := FileAccess.get_file_as_string(
		"res://game/farm.gd")
	check("pc shelf stays with owned cartridge",
		"meta.owned_cartridges.is_empty()" not in farm_src)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
