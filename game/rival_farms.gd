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
