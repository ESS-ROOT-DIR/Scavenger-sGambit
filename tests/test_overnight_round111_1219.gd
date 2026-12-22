extends SceneTree
## Round one hundred eleven: daily favors on the weekly
## friend's card (Claude patch spec, Micheal relayed
## 2026-12-22). Bring goods, +1 heart, +5 gems, seventh
## favor of the week +25 bonus gems. Ask rotates daily
## 10 herbs / 8 berries / 3 fish.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _day_for(Favor, kind: String, base: int) -> int:
	for d in range(base, base + 3):
		if str(Favor.ask_for_day(d)["kind"]) == kind:
			return d
	return base
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var Favor = load("res://game/rival_favor.gd")
	# Ask rotation: three consecutive real days cover all
	# three asks at Claude's counts.
	var kinds := {}
	var counts := {}
	for d in range(30000, 30003):
		var ask: Dictionary = Favor.ask_for_day(d)
		kinds[str(ask["kind"])] = true
		counts[str(ask["kind"])] = int(ask["need"])
	check("favor ask rotates herbs berries fish",
		kinds.size() == 3 and int(counts.get("herbs", 0)) == 10
		and int(counts.get("berries", 0)) == 8
		and int(counts.get("fish", 0)) == 3, [kinds, counts])
	var hub = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	for i in 20:
		await process_frame
	var meta = hub._meta
	meta.ensure_rivals(12345)
	meta.apply_weekly_season()
	meta.weekly_friend = {}
	for person in meta.rival_state:
		meta.rival_state[person]["friendship"] = 0
		meta.rival_state[person]["interact_day"] = 0
	var friend := ""
	var other := ""
	for person in meta.rival_state:
		var disp := str(meta.rival_state[person]["disposition"])
		if disp == "friendly" and friend == "":
			friend = person
		elif disp == "enemy" and other == "":
			other = person
	# Before the pick: friendly card hints, no favor pays.
	hub._toggle_rivals()
	for i in 5:
		await process_frame
	var hint_b: Button = hub.find_child(
		"RivalFavor_" + friend, true, false)
	check("favor hint before weekly pick",
		hint_b != null and hint_b.disabled
		and "weekly friend" in hint_b.text.to_lower(),
		hint_b.text if hint_b else "missing")
	var pick: Dictionary = meta.choose_weekly_friend(friend)
	check("weekly pick arms favor record",
		bool(pick.get("ok", false))
		and int(meta.weekly_friend.get("favor_count", -1)) == 0
		and int(meta.weekly_friend.get("favor_last_day", -1)) == 0,
		meta.weekly_friend)
	var herb_day := _day_for(Favor, "herbs", 30000)
	# Not the weekly friend: refused, nothing moves.
	meta.farm_herbs = 20
	meta.gems = 0
	var wrong: Dictionary = meta.complete_daily_favor(
		other, herb_day)
	check("favor refuses non weekly friend",
		not bool(wrong.get("ok", true))
		and meta.farm_herbs == 20 and meta.gems == 0, wrong)
	# Short on goods: Need message, nothing spent.
	meta.farm_herbs = 4
	var short: Dictionary = meta.complete_daily_favor(
		friend, herb_day)
	check("favor need message when short",
		not bool(short.get("ok", true))
		and "Need 10 herbs" in str(short.get("reason", ""))
		and meta.farm_herbs == 4 and meta.gems == 0, short)
	# The real favor: goods out, heart and gems in.
	meta.farm_herbs = 14
	var done: Dictionary = meta.complete_daily_favor(
		friend, herb_day)
	check("favor pays heart and gems",
		bool(done.get("ok", false))
		and meta.farm_herbs == 4 and meta.gems == 5
		and int(meta.rival_state[friend]["friendship"]) == 100
		and int(done.get("count", 0)) == 1,
		[done, meta.farm_herbs, meta.gems])
	# Same real day again: refused, nothing spent.
	meta.farm_herbs = 20
	var again: Dictionary = meta.complete_daily_favor(
		friend, herb_day)
	check("favor once per real day",
		not bool(again.get("ok", true))
		and meta.farm_herbs == 20 and meta.gems == 5, again)
	# Berries ask spends the berry stock.
	var berry_day := _day_for(Favor, "berries", herb_day + 1)
	meta.crop_stock["berry"] = 9
	var berry: Dictionary = meta.complete_daily_favor(
		friend, berry_day)
	check("favor berries spend berry stock",
		bool(berry.get("ok", false))
		and int(meta.crop_stock.get("berry", 0)) == 1
		and meta.gems == 10, [berry, meta.crop_stock])
	# Fish ask spends lowest fish first, koi never spent.
	var fish_day := _day_for(Favor, "fish", berry_day + 1)
	meta.fish_stock = {"perch": 2, "carp": 2,
		"ember_koi": 1}
	var fish: Dictionary = meta.complete_daily_favor(
		friend, fish_day)
	check("favor fish spends lowest koi kept",
		bool(fish.get("ok", false))
		and int(meta.fish_stock.get("perch", 0)) == 0
		and int(meta.fish_stock.get("carp", 0)) == 1
		and int(meta.fish_stock.get("ember_koi", 0)) == 1,
		[fish, meta.fish_stock])
	# Seventh favor of the week: +5 and +25 bonus.
	meta.weekly_friend["favor_count"] = 6
	meta.weekly_friend["favor_last_day"] = fish_day
	var seventh_day := fish_day + 1
	var ask7: Dictionary = Favor.ask_for_day(seventh_day)
	meta.farm_herbs = 99
	meta.crop_stock["berry"] = 99
	meta.fish_stock = {"perch": 9}
	var gems_before: int = meta.gems
	var seventh: Dictionary = meta.complete_daily_favor(
		friend, seventh_day)
	check("seventh favor weekly bonus gems",
		bool(seventh.get("ok", false))
		and int(seventh.get("gems", 0)) == 30
		and int(seventh.get("bonus", 0)) == 25
		and meta.gems == gems_before + 30
		and int(seventh.get("count", 0)) == 7,
		[seventh, ask7, meta.gems])
	# Max hearts: favor refuses, goods stay in the bag.
	meta.rival_state[friend]["friendship"] = 1000
	meta.weekly_friend["favor_last_day"] = seventh_day
	meta.farm_herbs = 20
	var maxed: Dictionary = meta.complete_daily_favor(
		friend, _day_for(Favor, "herbs", seventh_day + 1))
	check("favor refuses max hearts goods kept",
		not bool(maxed.get("ok", true))
		and meta.farm_herbs == 20, maxed)
	# Favor that maxes the weekly friend claims legendary
	# in the same breath, like a heart gift does.
	meta.rival_state[friend]["friendship"] = 900
	meta.weekly_friend["legendary_claimed"] = false
	meta.gift_field_unlocked = false
	var maxing: Dictionary = meta.complete_daily_favor(
		friend, _day_for(Favor, "herbs", seventh_day + 4))
	check("favor maxing claims legendary",
		bool(maxing.get("ok", false))
		and int(meta.rival_state[friend]["friendship"]) == 1000
		and str(maxing.get("legendary", "")) == "gift_field"
		and meta.gift_field_unlocked, maxing)
	# Persistence: favor count and day survive save/load.
	var Meta = load("res://game/meta.gd")
	meta.save_meta("user://round111_meta.json")
	var mm2 = Meta.new()
	mm2.load_meta("user://round111_meta.json")
	check("favor record persists save load",
		int(mm2.weekly_friend.get("favor_count", 0)) \
			== int(meta.weekly_friend.get("favor_count", 0))
		and int(mm2.weekly_friend.get("favor_last_day", 0)) \
			== int(meta.weekly_friend.get("favor_last_day", 0))
		and int(mm2.weekly_friend.get("favor_count", 0)) > 0,
		mm2.weekly_friend)
	# Hub button: ready text names the ask, press pays,
	# then done-today disabled. Fresh week state in hand.
	meta.rival_state[friend]["friendship"] = 0
	meta.weekly_friend["favor_count"] = 0
	meta.weekly_friend["favor_last_day"] = 0
	meta.farm_herbs = 99
	meta.crop_stock["berry"] = 99
	meta.fish_stock = {"perch": 9}
	meta.gems = 0
	hub._refresh_rivals()
	for i in 5:
		await process_frame
	var favor_b: Button = hub.find_child(
		"RivalFavor_" + friend, true, false)
	var ready: bool = favor_b != null and not favor_b.disabled \
		and "Daily favor" in favor_b.text
	if favor_b and ready:
		favor_b.pressed.emit()
		for i in 5:
			await process_frame
	favor_b = hub.find_child(
		"RivalFavor_" + friend, true, false)
	check("hub favor button pays then done today",
		ready and meta.gems == 5
		and int(meta.rival_state[friend]["friendship"]) == 100
		and favor_b != null and favor_b.disabled
		and "done today" in favor_b.text.to_lower(),
		[ready, meta.gems, favor_b.text if favor_b else "missing"])
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
