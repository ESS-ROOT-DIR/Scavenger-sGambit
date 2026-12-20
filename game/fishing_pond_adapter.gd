extends RefCounted
## Pond adapter: fishing ready to wire in one call. Wraps the
## session state machine, gear tables, bait stock, and fish log
## behind three pond calls (press_use, tick, cancel) that return
## plain outcome dictionaries the pond branch applies verbatim:
## message to say, bait stock after, embers gained, fish to stock,
## pity counter to save. No nodes, no clock, no meta.
##
## Bait law, learned the hard way: bait is spent once per resolved
## cast, never per can fill, and stock can never go negative.
## fill_can() is an explicit no-bait outcome so the pond branch
## cannot fall through into a catch again.
##
## Species and bait ids single-sourced from fishing.gd,
## fishing_gear.gd, and fishing_bait.gd. Bread maps onto the gear
## table's crumb; koi lure re-picks the bite species through the
## bait attraction table because the gear table predates it.
## Pinned in tests/test_fishing_pond_adapter.gd.

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")
const Session := preload("res://game/fishing_session.gd")
const Bait := preload("res://game/fishing_bait.gd")
const FishLog := preload("res://game/fish_log.gd")
const FishingEpic := preload("res://game/fishing_epic.gd")
## PLACEHOLDER tier-4 bite share on a landed catch, rod-gated
## heartwood/epic only. Micheal tunes the rate.
const TIER4_PLACEHOLDER_CHANCE := {"heartwood": 0.02, "epic": 0.05}

const VERSION := 1

var session
var bait_stock
var fish_log
var rod_id := "twig"
var rare_fish := false:
	set(value):
		rare_fish = value
		if session != null:
			session.rare_mult = 2.0 if value else 1.0
var selected_bait := "worm"
var _rng: RandomNumberGenerator
var _bait_charged := false ## one bait charge per cast, hard cap

## saved: {casts_since_koi, bait_stock, fish_log} fragments from
## meta, any may be missing. Negative stock clamps on the way in.
func _init(seed_value: int = 1, saved: Dictionary = {}) -> void:
	_rng = RandomNumberGenerator.new()
	# Mix the lifetime cast count: reseeding from the
	# world seed alone every farm entry replayed the
	# identical first cast forever (repeatable koi loop).
	_rng.seed = seed_value * 1000003 \
		+ maxi(int(saved.get("fish_casts", 0)), 0) * 104729
	session = Session.new(_rng,
		maxi(int(saved.get("casts_since_koi", 0)), 0))
	bait_stock = Bait.new()
	if saved.has("bait_stock"):
		bait_stock.apply_parsed({"stock": saved["bait_stock"]})
	fish_log = FishLog.new()
	if saved.has("fish_log"):
		fish_log.apply_parsed(saved["fish_log"])

func set_holding(held: bool) -> void:
	session.set_holding(held)

func state() -> String:
	return session.state

func casts_since_koi() -> int:
	return session.casts_since_koi

func pity_active() -> bool:
	return session.pity_active()

func bait_count(bait_id: String = "") -> int:
	return bait_stock.stock_count(
		bait_id if bait_id != "" else selected_bait)

func select_bait(bait_id: String) -> Dictionary:
	if not Bait.bait_ok(bait_id):
		return {"ok": false, "reason": "unknown_bait"}
	selected_bait = bait_id
	return {"ok": true, "bait_id": bait_id, "stock": bait_count()}

func select_rod(next_rod: String) -> Dictionary:
	if not Gear.rod_ok(next_rod) and not FishingEpic.tier4_reachable(next_rod):
		return {"ok": false, "reason": "unknown_rod"}
	rod_id = next_rod
	return {"ok": true, "rod_id": rod_id}

## Koi odds right now for the selected bait, pity included.
func koi_odds(phase: String, quality: String = "good") -> float:
	var odds: Dictionary = Bait.species_odds(selected_bait, phase,
		quality)
	var koi_w := float(odds.get("ember_koi", 0.0))
	if pity_active() and koi_w > 0.0 and koi_w < 1.0:
		var stirred := koi_w * Session.PITY_MULT
		koi_w = stirred / (stirred + (1.0 - koi_w))
	return koi_w

## The Use button at the pond. Idle starts a cast, sweeping locks
## it, waiting scares the fish free, bite hooks. One call for all.
func press_use(phase: String) -> Dictionary:
	if session.state == "idle":
		return _start_cast(phase)
	return _enrich(session.press_use())

## Per-frame advance. Bite arrival and hook expiry come back here.
func tick(delta_ms: float) -> Dictionary:
	return _enrich(session.tick(delta_ms))

## Interact / walk away. Free before the bite, bait once on it.
func cancel() -> Dictionary:
	return _enrich(session.cancel())

## Filling the watering can. Explicitly not fishing: no bait
## spent, no cast started, no fish. The pond branch applies the
## water and stops.
func fill_can() -> Dictionary:
	return {"ok": true, "event": "fill_can", "bait_spent": false,
		"bait_stock": bait_count(), "state": session.state,
		"message": "Filled watering can at the pond"}

func _start_cast(phase: String) -> Dictionary:
	if bait_count() <= 0:
		return {"ok": false, "event": "none", "reason": "no_bait",
			"bait_spent": false, "bait_stock": 0,
			"message": "No bait"}
	var gear_bait := str(Bait.BAITS[selected_bait]["gear_id"])
	if gear_bait == "":
		gear_bait = "worm" ## lure rides the session as plain bait
	var started: Dictionary = session.start_cast(phase, bait_count(),
		rod_id, gear_bait)
	if not started.get("ok", false):
		started["message"] = "No bait" \
			if started.get("reason", "") == "no_bait" else ""
		return started
	_bait_charged = false
	return {"ok": true, "event": "cast_started", "state": session.state,
		"bait_id": selected_bait, "rod_id": rod_id,
		"bait_spent": false, "bait_stock": bait_count(),
		"pity_active": pity_active(),
		"message": "Cast out... tap Use at the centre"}

## Turn a session event into a pond outcome: charge bait once,
## record the log entry, name the fish, write the message.
func _enrich(event: Dictionary) -> Dictionary:
	var outcome := event.duplicate()
	outcome["bait_id"] = selected_bait
	outcome["casts_since_koi"] = session.casts_since_koi
	outcome["pity_active"] = pity_active()
	if str(event.get("event", "")) == "bite" \
			and selected_bait == "koi_lure":
		_repick_for_lure(outcome)
	if bool(event.get("bait_spent", false)) and not _bait_charged:
		_bait_charged = true
		var spent: Dictionary = bait_stock.consume(selected_bait)
		outcome["bait_stock"] = maxi(int(spent.get("stock", 0)), 0)
		outcome["last_bait_used"] = bool(spent.get("last_one_used",
			false))
	else:
		outcome["bait_spent"] = false
		outcome["bait_stock"] = bait_count()
	match str(event.get("event", "")):
		"cast":
			outcome["message"] = "Waiting for a bite..."
		"bite":
			outcome["message"] = "!! BITE !! Tap Interact to set the hook!"
		"fish_on":
			outcome["message"] = "Fish on! Hold Use to reel!"
		"reeling":
			var shore := int(event.get("shore_pct", 20.0))
			outcome["message"] = \
				"RED LINE! Release! Shore %d%%" % shore \
				if float(event.get("tension", 0.0)) >= 70.0 \
				else "Fish pulling! Hold! Shore %d%%" % shore \
				if bool(event.get("struggling", false)) \
				else "Reeling to shore... %d%%" % shore
		"scared":
			outcome["message"] = "Scared it off. Bait kept."
		"cancelled":
			outcome["message"] = "Reeled in."
		"lost":
			outcome["message"] = "It got away. Bait %d" \
				% int(outcome["bait_stock"])
		"caught":
			var fish_id := str(event.get("fish_id", ""))
			if FishingEpic.tier4_reachable(rod_id) and _rng.randf() < float(TIER4_PLACEHOLDER_CHANCE.get(rod_id, 0.0)):
				var t4 := FishingEpic.tier4_roll(rod_id, _rng.randf())
				if bool(t4.get("ok", false)):
					fish_id = str(t4["fish_id"])
					outcome["fish_id"] = fish_id
					outcome["tier4_placeholder"] = true
			var tier := str(event.get("koi_tier", ""))
			outcome["log"] = fish_log.record_catch(fish_id, tier)
			outcome["fish_title"] = str(
				FishingEpic.species_row(fish_id).get("title", fish_id))
			outcome["message"] = _caught_message(outcome)
		_:
			outcome["message"] = ""
	return outcome

func _caught_message(outcome: Dictionary) -> String:
	var fish_id := str(outcome.get("fish_id", ""))
	if fish_id == "ember_koi":
		var tier := str(outcome.get("koi_tier", ""))
		var title := str(Gear.KOI_TIERS[tier]["title"]) \
			if Gear.KOI_TIERS.has(tier) else "Ember Koi"
		return "Caught %s! +%d embers, bait %d" % [title,
			int(outcome.get("embers_gained", 0)),
			int(outcome["bait_stock"])]
	return "Caught %s! Bait %d" % [str(outcome["fish_title"]),
		int(outcome["bait_stock"])]

## Koi lure attraction lives in fishing_bait.gd, past the gear
## table, so the bite species re-picks through it with pity.
func _repick_for_lure(outcome: Dictionary) -> void:
	var weights := {}
	var total := 0.0
	for fish_id in Fishing.ORDER:
		var w := Bait.effective_weight("koi_lure", fish_id,
			session.phase, session.quality)
		if fish_id == "ember_koi" and pity_active():
			w *= Session.PITY_MULT
		if rare_fish and int(Fishing.FISH[fish_id]["rarity"]) >= 1:
			w *= 2.0
		weights[fish_id] = w
		total += w
	if total <= 0.0:
		return
	var roll := _rng.randf() * total
	for fish_id in Fishing.ORDER:
		roll -= float(weights[fish_id])
		if roll < 0.0:
			session.fish_id = fish_id
			break
	outcome["rarity"] = int(Fishing.FISH[session.fish_id]["rarity"])
	outcome["hook_window_ms"] = Gear.hook_window_ms(session.fish_id,
		rod_id)

## Fragments meta persists between visits.
func serialize() -> Dictionary:
	return {"version": VERSION,
		"casts_since_koi": session.casts_since_koi,
		"bait_stock": bait_stock.serialize()["stock"],
		"fish_log": fish_log.serialize(),
		"rod_id": rod_id, "selected_bait": selected_bait}
