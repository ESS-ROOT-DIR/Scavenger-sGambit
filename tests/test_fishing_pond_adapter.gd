extends SceneTree
## Pond adapter pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_fishing_pond_adapter.gd

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")
const Bait := preload("res://game/fishing_bait.gd")
const Adapter := preload("res://game/fishing_pond_adapter.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

## One full cast through the one-call surface: start, lock at the
## sweep centre, wait for the bite, hook instantly.
func _full_cast(pond, phase: String = "day") -> Dictionary:
	var started: Dictionary = pond.press_use(phase)
	if not started.get("ok", false):
		return started
	pond.tick(600.0)
	pond.press_use(phase) ## lock the sweep, perfect centre
	for i in 700:
		var event: Dictionary = pond.tick(50.0)
		if str(event.get("event", "")) == "bite":
			var hooked: Dictionary = pond.press_use(phase)
			if str(hooked.get("event", "")) != "fish_on":
				return hooked
			var guard := 0
			var result := {}
			while pond.state() == "reeling" and guard < 900:
				pond.set_holding(not pond.session.struggling
					and pond.session.tension < 85.0)
				result = pond.tick(50.0)
				guard += 1
			if not result.has("fish_id"):
				result["fish_id"] = hooked.get("fish_id", "")
			return result
	return {"ok": false, "event": "never_bit"}

func _init() -> void:
	_test_one_call_cast()
	_test_bait_law()
	_test_lure_and_pity()
	_test_serialize()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_one_call_cast() -> void:
	var pond = Adapter.new(4242, {"bait_stock": {"worm": 5}})
	var outcome := _full_cast(pond)
	check("positive control: one-call cast catches a real species",
		str(outcome.get("event", "")) == "caught"
		and Fishing.FISH.has(str(outcome.get("fish_id", "")))
		and outcome.message.begins_with("Caught"), outcome)
	check("catch carries a fish log entry",
		bool(outcome.get("log", {}).get("ok", false))
		and bool(outcome["log"]["first_catch"])
		and pond.fish_log.count(str(outcome["fish_id"])) == 1, outcome)
	check("outcome names pity counter and bait stock for meta",
		outcome.has("casts_since_koi") and outcome.bait_stock == 4,
		outcome)
	var pond2 = Adapter.new(4242, {"bait_stock": {"worm": 5}})
	var outcome2 := _full_cast(pond2)
	check("same seed reproduces the same catch",
		outcome2.fish_id == outcome.fish_id
		and outcome2.message == outcome.message, outcome2)
	check("unknown bait and rod refuse selection",
		not pond.select_bait("ghost").ok
		and not pond.select_rod("ghost").ok
		and pond.select_bait("bread").ok
		and pond.select_rod("reed").ok)

func _test_bait_law() -> void:
	var pond = Adapter.new(7, {"bait_stock": {"worm": 2}})
	for i in 5:
		pond.fill_can()
	check("positive control: filling the can never spends bait",
		pond.bait_count() == 2 and pond.state() == "idle")
	var outcome := _full_cast(pond)
	check("positive control: bait spent once per cast, not per fill",
		str(outcome.get("event", "")) == "caught"
		and bool(outcome["bait_spent"]) and pond.bait_count() == 1,
		outcome)
	# Early tap scares the fish and keeps the bait.
	pond.press_use("day")
	pond.tick(600.0)
	pond.press_use("day")
	var scared: Dictionary = pond.press_use("day")
	check("early tap scares fish, bait kept",
		str(scared.get("event", "")) == "scared"
		and not bool(scared["bait_spent"]) and pond.bait_count() == 1,
		scared)
	# Cancel on the bite costs the one bait.
	pond.press_use("day")
	pond.tick(600.0)
	pond.press_use("day")
	for i in 700:
		if str(pond.tick(50.0).get("event", "")) == "bite":
			break
	var cancelled: Dictionary = pond.cancel()
	check("letting go on the bite costs exactly one bait",
		bool(cancelled["bait_spent"]) and pond.bait_count() == 0,
		cancelled)
	var refused: Dictionary = pond.press_use("day")
	check("no bait, no cast, stock stays at zero",
		not refused.get("ok", true)
		and refused.reason == "no_bait" and pond.bait_count() == 0,
		refused)
	var negative = Adapter.new(7, {"bait_stock": {"worm": -5},
		"casts_since_koi": -3})
	check("positive control: negative saved stock is impossible",
		negative.bait_count() == 0
		and negative.casts_since_koi() == 0
		and not negative.press_use("day").get("ok", true))

func _test_lure_and_pity() -> void:
	var worm_pond = Adapter.new(11, {"bait_stock": {"worm": 9,
		"koi_lure": 9}})
	var worm_odds := worm_pond.koi_odds("day")
	worm_pond.select_bait("koi_lure")
	check("positive control: koi lure actually shifts outcome odds",
		worm_pond.koi_odds("day") > worm_odds * 3.0,
		[worm_odds, worm_pond.koi_odds("day")])
	var stirred = Adapter.new(11, {"bait_stock": {"worm": 9},
		"casts_since_koi": 30})
	check("positive control: pity actually raises rare chance after misses",
		stirred.pity_active()
		and stirred.koi_odds("day") > worm_odds * 2.0,
		[worm_odds, stirred.koi_odds("day")])
	# Lure casts land koi far more often over many seeds.
	var lure_koi := 0
	var worm_koi := 0
	for seed_value in range(0, 300):
		var lure_pond = Adapter.new(seed_value,
			{"bait_stock": {"koi_lure": 1}})
		lure_pond.select_bait("koi_lure")
		if str(_full_cast(lure_pond).get("fish_id", "")) == "ember_koi":
			lure_koi += 1
		var plain_pond = Adapter.new(seed_value,
			{"bait_stock": {"worm": 1}})
		if str(_full_cast(plain_pond).get("fish_id", "")) == "ember_koi":
			worm_koi += 1
	check("positive control: lure casts actually catch more koi",
		lure_koi > worm_koi * 2 and lure_koi > 5,
		[lure_koi, worm_koi])
	# A caught koi pays embers and resets pity.
	var koi_pond = null
	var koi_outcome := {}
	for seed_value in range(0, 300):
		var candidate = Adapter.new(seed_value,
			{"bait_stock": {"koi_lure": 1}, "casts_since_koi": 30})
		candidate.select_bait("koi_lure")
		candidate.select_rod("ironwood")
		var outcome := _full_cast(candidate)
		if str(outcome.get("fish_id", "")) == "ember_koi":
			koi_pond = candidate
			koi_outcome = outcome
			break
	check("caught koi pays embers, names its tier, resets pity",
		koi_pond != null
		and int(koi_outcome.get("embers_gained", 0)) > 0
		and Gear.KOI_TIERS.has(str(koi_outcome.get("koi_tier", "")))
		and koi_pond.casts_since_koi() == 0, koi_outcome)

func _test_serialize() -> void:
	var pond = Adapter.new(99, {"bait_stock": {"worm": 3, "bread": 2}})
	_full_cast(pond)
	var saved: Dictionary = pond.serialize()
	var restored = Adapter.new(100, saved)
	check("serialize roundtrips pity, stock, and log",
		restored.casts_since_koi() == pond.casts_since_koi()
		and restored.bait_count("worm") == pond.bait_count("worm")
		and restored.fish_log.total_caught()
			== pond.fish_log.total_caught(), saved)
	var ids_ok := true
	for bait_id in Bait.ORDER:
		if not Bait.bait_ok(bait_id):
			ids_ok = false
	check("adapter bait ids are the bait table ids", ids_ok)
