extends RefCounted
## Rival farms umbrella: seeded dispositions, daily visit/mail/gift
## derivation, prestige reroll, serialize/clean. Pure logic over
## rival_state (dispositions/caps), farm_visits (visit plans), and
## mailbox (voices). Caller applies outcomes; no nodes, no save I/O.
##
## Locked design: 1 friendly / 2 neutral / 6 enemy / 1 nemesis per
## seed across the ten named rivals (nine match names plus Orin
## the farm neighbour). Exactly two neutrals is Micheal's ruling;
## rival_state.SPLIT is the single source.
##
## Prestige rerolls dispositions from (world_seed, prestige tier):
## tier 0 is the locked seed itself, unchanged, so prestige is the
## only reroll path and cannot circumvent the seed early. Nemesis
## does not carry over: a prestige reroll may crown a different
## nemesis, and friendship/grudge reset with the new assignment
## (farm stock is the caller's to keep, per prestige design).

const RivalState := preload("res://game/rival_state.gd")
const FarmVisits := preload("res://game/farm_visits.gd")
const Mailbox := preload("res://game/mailbox.gd")

const PRESTIGE_TIERS := ["easy", "medium", "hard", "brutal", "nightmare"]

static func effective_seed(world_seed: int, prestige: int) -> int:
	if prestige <= 0:
		return world_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 2654435761 + prestige * 40503 + 1907
	return rng.randi()

static func dispositions(world_seed: int, prestige: int = 0) -> Dictionary:
	return RivalState.assign(effective_seed(world_seed, prestige))

static func counts(world_seed: int, prestige: int = 0) -> Dictionary:
	var out := {}
	for kind in RivalState.KINDS:
		out[kind] = 0
	var d := dispositions(world_seed, prestige)
	for name in d:
		out[d[name]] = int(out[d[name]]) + 1
	return out

static func rival_with(world_seed: int, kind: String, prestige: int = 0) -> String:
	var d := dispositions(world_seed, prestige)
	for name in RivalState.NAMES:
		if str(d.get(name, "")) == kind:
			return name
	return ""

## Fresh rival farm state for a seed/prestige, or cleaned saved
## state: dispositions always re-derive from the locked seed, so a
## tampered or stale save cannot rewrite who is friendly. Earned
## numbers survive, clamped to the disposition cap by rival_state.
static func clean(saved: Variant, world_seed: int, prestige: int = 0) -> Dictionary:
	# Live RivalState.build preserves saved disposition
	# (earned neutral/betrayal stands); this umbrella's
	# locked-seed contract re-derives, so strip it first.
	var stripped: Variant = saved
	if saved is Dictionary:
		stripped = saved.duplicate(true)
		for name in stripped:
			if stripped[name] is Dictionary:
				stripped[name].erase("disposition")
	return RivalState.build(effective_seed(world_seed, prestige), stripped)

static func fresh(world_seed: int, prestige: int = 0) -> Dictionary:
	return clean(null, world_seed, prestige)

## Serialize: plain dict of known keys only, safe to drop into meta.
static func serialize(state: Dictionary) -> Dictionary:
	var out := {}
	for name in RivalState.NAMES:
		if not (state.get(name) is Dictionary):
			continue
		var src: Dictionary = state[name]
		var entry := {"disposition": str(src.get("disposition", "enemy"))}
		for key in RivalState.INT_KEYS:
			entry[key] = maxi(0, int(src.get(key, 0)))
		for key in RivalState.BOOL_KEYS:
			entry[key] = bool(src.get(key, false))
		entry["fish_stock"] = src.get("fish_stock", {}).duplicate() \
			if src.get("fish_stock") is Dictionary else {}
		out[name] = entry
	return out

## One day's rival drama as data: visit plans, mail to enqueue,
## gifts to grant. Deterministic in (seed, day, phase, weather,
## state). Caller enqueues mail via Mailbox.enqueue (caps apply),
## spawns visit bodies, and credits gifts.
static func events_for_day(state: Dictionary, world_seed: int, day: int,
		phase: String, weather: String) -> Dictionary:
	var visits := FarmVisits.plans_for_day(state, world_seed, day, phase, weather)
	var mail: Array = []
	var gifts: Array = []
	for plan in visits:
		if str(plan.get("mail_kind", "")) != "":
			var entry: Dictionary = state[plan.rival]
			var body := Mailbox.body_for(str(plan.rival), entry, day)
			if str(plan.kind) == "night_evidence":
				body = "Evidence by the gate: %s. %s" % [str(plan.evidence), body]
			mail.append({"sender": str(plan.rival), "kind": str(plan.mail_kind),
				"day": day, "body": body})
		if str(plan.get("gift", "")) != "":
			gifts.append({"rival": str(plan.rival), "gift": str(plan.gift), "day": day})
	return {"visits": visits, "mail": mail, "gifts": gifts}

## Rival farm stock (Micheal 2026-12-20): representative
## and useful. Each rival farm grows daily by disposition
## and personality specialty; friendship and gifts improve
## yield; perishables decay; stock caps so no farm is an
## infinite bank. Player loop, once per rival per farm
## real day: friendly shares free, neutral trades free,
## enemy/nemesis can be raided (steal, grudge rises,
## nemesis stock bigger and grudge harder). Shaping
## numbers for Micheal's feel. No new currency.
const SPECIALTY := {
	"Iris": "crops", "Mara": "herbs", "Vex": "fish",
	"Bram": "gold", "Koda": "potions", "Sable": "meals",
	"Nyx": "shards", "Jin": "crops", "Sol": "gold",
	"Orin": "seeds",
}
const STOCK_CAPS := {"herbs": 99, "crops": 99,
	"seeds_stock": 49, "stock_gold": 9999,
	"shards_banked": 99, "meals": 20, "potions": 20}
const DISPOSITION_MULT := {"friendly": 1.2, "neutral": 1.0,
	"enemy": 0.9, "nemesis": 1.5}
const TRADE_COST := 0 ## neutral trade free (2026-12-22)
const MAX_CATCHUP_DAYS := 7

static func _yield_mult(entry: Dictionary) -> float:
	var mult := float(DISPOSITION_MULT.get(
		str(entry.get("disposition", "enemy")), 1.0))
	mult *= 1.0 + float(int(entry.get("friendship", 0))) / 2000.0
	mult *= 1.0 + minf(0.25,
		float(int(entry.get("gifts_received", 0))) * 0.02)
	return mult

static func _add_stock(entry: Dictionary, key: String,
		amount: int) -> void:
	var cap := int(STOCK_CAPS.get(key, 999999))
	entry[key] = clampi(int(entry.get(key, 0)) + amount, 0, cap)

## Grow every rival farm to farm_day. Idempotent per day,
## catch-up capped, perishables (meals, fish, herbs)
## decay 10% per elapsed day before growth.
static func accrue(state: Dictionary, _world_seed: int,
		farm_day: int) -> Dictionary:
	for name in state:
		var entry: Dictionary = state[name]
		var last := int(entry.get("stock_day", 0))
		if farm_day <= last:
			continue
		var days := mini(farm_day - last, MAX_CATCHUP_DAYS) \
			if last > 0 else mini(farm_day, MAX_CATCHUP_DAYS)
		if days <= 0:
			entry["stock_day"] = farm_day
			continue
		for _d in days:
			for key in ["meals", "herbs"]:
				entry[key] = int(floor(
					float(int(entry.get(key, 0))) * 0.9))
			var fish: Dictionary = entry.get("fish_stock", {}) \
				if entry.get("fish_stock") is Dictionary else {}
			for kind in fish:
				fish[kind] = int(floor(float(int(fish[kind])) * 0.9))
			entry["fish_stock"] = fish
		var mult := _yield_mult(entry) * float(days)
		_add_stock(entry, "herbs", int(round(2.0 * mult)))
		_add_stock(entry, "crops", int(round(3.0 * mult)))
		_add_stock(entry, "seeds_stock", int(round(1.0 * mult)))
		_add_stock(entry, "stock_gold", int(round(25.0 * mult)))
		_add_stock(entry, "shards_banked",
			int(round(1.0 * mult)))
		match str(SPECIALTY.get(name, "")):
			"herbs":
				_add_stock(entry, "herbs", int(round(3.0 * mult)))
			"crops":
				_add_stock(entry, "crops", int(round(4.0 * mult)))
			"seeds":
				_add_stock(entry, "seeds_stock",
					int(round(2.0 * mult)))
			"gold":
				_add_stock(entry, "stock_gold",
					int(round(40.0 * mult)))
			"shards":
				_add_stock(entry, "shards_banked",
					int(round(2.0 * mult)))
			"meals":
				_add_stock(entry, "meals", int(round(1.0 * mult)))
			"potions":
				_add_stock(entry, "potions",
					int(round(1.0 * mult)))
			"fish":
				var fish2: Dictionary = entry.get("fish_stock", {}) \
					if entry.get("fish_stock") is Dictionary else {}
				fish2["perch"] = mini(49,
					int(fish2.get("perch", 0))
					+ int(round(2.0 * mult)))
				entry["fish_stock"] = fish2
		# Plot/pond tiers grow slowly with the farm itself.
		var wealth := int(entry.get("crops", 0)) \
			+ int(entry.get("herbs", 0))
		entry["plot_tier"] = clampi(wealth / 40, 0, 3)
		entry["stock_day"] = farm_day
	return state

## Visits reset once per real day, midnight UTC
## (Claude fix 2026-12-22): farm stock still grows on
## farm days, but share/trade/raid is a real-day loop.
## Old saves carry a tiny farm-day stamp, far below any
## real day, so every rival is visitable at once.
static func visit_day(unix: int) -> int:
	return unix / 86400

## One useful interaction per rival per real day. Returns
## goods for the caller to credit to the player; stock
## leaves the rival farm either way. Friendly share is a
## quarter of stock free, neutral trade is a quarter, free, raid takes a third (nemesis half)
## and grudge rises. Empty farm refuses plainly.
## Preview is the same truth without mutating stock, so
## buttons light exactly when the tap pays.
static func interact_preview(state: Dictionary, name: String,
		visit_day_now: int, player_gold: int) -> Dictionary:
	if not (state.get(name) is Dictionary):
		return {"ok": false, "reason": "unknown rival"}
	var entry: Dictionary = state[name]
	if int(entry.get("interact_day", 0)) >= visit_day_now \
			and visit_day_now > 0:
		return {"ok": false, "reason": "already today"}
	var disp := str(entry.get("disposition", "enemy"))
	var kind := "raid"
	var frac := 1.0 / 3.0
	var cost := 0
	if disp == "friendly":
		kind = "share"
		frac = 0.25
	elif disp == "neutral":
		kind = "trade"
		frac = 0.25
		cost = TRADE_COST
	elif disp == "nemesis":
		frac = 0.5
	var goods := {}
	var takes := {}
	var keys := {"herbs": "herbs", "crops": "crops",
		"seeds_stock": "seeds", "stock_gold": "gold",
		"shards_banked": "shards", "meals": "meals",
		"potions": "potions"}
	for key in keys:
		var take := int(floor(
			float(int(entry.get(key, 0))) * frac))
		if take > 0:
			takes[key] = take
			goods[keys[key]] = take
	var fish: Dictionary = entry.get("fish_stock", {}) \
		if entry.get("fish_stock") is Dictionary else {}
	var fish_takes := {}
	var fish_take := 0
	for fkind in fish:
		var take2 := int(floor(
			float(int(fish[fkind])) * frac))
		if take2 > 0:
			fish_takes[fkind] = take2
			fish_take += take2
	if fish_take > 0:
		goods["fish"] = fish_take
	if goods.is_empty():
		return {"ok": false, "reason": "nothing stocked",
			"kind": kind, "cost": cost}
	return {"ok": true, "kind": kind, "cost": cost,
		"goods": goods, "takes": takes,
		"fish_takes": fish_takes}

static func interact(state: Dictionary, name: String,
		visit_day_now: int, player_gold: int) -> Dictionary:
	var preview := interact_preview(state, name,
		visit_day_now, player_gold)
	if not bool(preview.get("ok", false)):
		return preview
	var entry: Dictionary = state[name]
	for key in preview["takes"]:
		entry[key] = int(entry.get(key, 0)) \
			- int(preview["takes"][key])
	var fish: Dictionary = entry.get("fish_stock", {}) \
		if entry.get("fish_stock") is Dictionary else {}
	for fkind in preview["fish_takes"]:
		fish[fkind] = int(fish.get(fkind, 0)) \
			- int(preview["fish_takes"][fkind])
	entry["fish_stock"] = fish
	entry["interact_day"] = visit_day_now
	if str(preview["kind"]) == "raid":
		entry["grudge"] = int(entry.get("grudge", 0)) \
			+ (3 if str(entry.get("disposition", "")) \
				== "nemesis" else 1)
	return {"ok": true, "kind": preview["kind"],
		"cost": preview["cost"], "goods": preview["goods"]}
