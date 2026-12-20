extends RefCounted
## Rewarded ad placements and claim gate (docs/AD_REWARDS.md).
## Charter rule 8: rewarded and opt-in only, never during a match,
## never on a death screen, never forced. Every button states the
## exact reward and claims left before the tap.
##
## Economy (Micheal 2026-12-18): +50 gold 5/day, +20 gems 3/day,
## farm boost 3/day, fishing boost 2/day, meal+elixir 1/day.
## Gold and gems caps are shared between the farm Rewards dropdown
## and the results page, so the daily totals are exactly those
## numbers no matter where they are claimed. Base rewards pay no
## premium currency and no shards. The extras, +5 premium gems and
## +10 shards on every claim, come only with a cash purchase in
## the Gem Store: the one-time starter pack ($0.99 first week,
## $1.99 after, extras for life), or the $4.99 one-time Remove
## Ads purchase for life, which also lets every Rewards button
## be claimed with no ad at all, same daily limits. Rewards ad
## buttons live on the farm and in the Gem Store; no Gem Store
## cash offers on the farm.
##
## Anti-cheat, never cheat: only the ad SDK rewarded callback may
## claim, with its impression id, unless Remove Ads is owned, in
## which case the claim tap itself is the entitlement. Impressions
## grant exactly once, daily caps and cooldowns always apply,
## context must match the placement, and a rolled-back clock
## rejects the claim. "dev:" impressions always reject; no dev
## claim path exists in shipped code. When a server exists,
## AdMob server-side verification is the final word.

## Extras paid per claim while starter pack or Remove Ads is owned.
const EXTRA_PREMIUM_GEMS := 5
const EXTRA_SHARDS := 10

const PLACEMENTS := {
	"farm_gold": {"context": "farm", "currency": "gold", "amount": 50,
		"cap_group": "gold", "daily_cap": 5, "cooldown_sec": 3600},
	"farm_gems": {"context": "farm", "currency": "gems", "amount": 20,
		"cap_group": "gems", "daily_cap": 3, "cooldown_sec": 3600},
	# Ten minute farm boost: water can stays full with the real
	# count cached and restored at expiry, tend time cut 50%.
	"farm_boost": {"context": "farm", "currency": "boost", "amount": 600,
		"cap_group": "boost", "daily_cap": 3, "cooldown_sec": 1800},
	# Fishing boost: 30 minutes, max bite wait cut 50%.
	"farm_fishing": {"context": "farm", "currency": "fishing_boost",
		"cap_group": "fishing_boost", "amount": 1800,
		"daily_cap": 2, "cooldown_sec": 3600},
	# Meal duration: triples meal to 60 min and elixir to
	# 180 min; clocks tick closed, persist death. Once a day.
	"farm_meals": {"context": "farm", "currency": "meal_boost",
		"cap_group": "meal_boost", "amount": 1,
		"daily_cap": 1, "cooldown_sec": 3600},
	"results_gold": {"context": "results", "currency": "gold", "amount": 50,
		"cap_group": "gold", "daily_cap": 5, "cooldown_sec": 0},
	"results_gems": {"context": "results", "currency": "gems", "amount": 20,
		"cap_group": "gems", "daily_cap": 3, "cooldown_sec": 0},
	# Gem Store Rewards page: every ad option, same deals and
	# same shared daily caps as farm/results, claimed from the
	# hub. The full list scrolls on its own page (Micheal).
	"gemstore_gold": {"context": "hub", "currency": "gold", "amount": 50,
		"cap_group": "gold", "daily_cap": 5, "cooldown_sec": 3600},
	"gemstore_gems": {"context": "hub", "currency": "gems", "amount": 20,
		"cap_group": "gems", "daily_cap": 3, "cooldown_sec": 3600},
	"gemstore_boost": {"context": "hub", "currency": "boost",
		"amount": 600, "cap_group": "boost", "daily_cap": 3,
		"cooldown_sec": 1800},
	"gemstore_fishing": {"context": "hub", "currency": "fishing_boost",
		"amount": 1800, "cap_group": "fishing_boost",
		"daily_cap": 2, "cooldown_sec": 3600},
	"gemstore_meals": {"context": "hub", "currency": "meal_boost",
		"amount": 1, "cap_group": "meal_boost", "daily_cap": 1,
		"cooldown_sec": 3600},
}

## Contexts where an ad button may exist. Match and death are
## deliberately absent and can never be added by data alone.
const ALLOWED_CONTEXTS := ["farm", "results", "hub"]

static func new_state() -> Dictionary:
	return {"day": "", "counts": {}, "last": {}, "impressions": [],
		"last_claim_unix": 0}

## Save-tamper clean: only known placements/groups, counts
## clamped to caps (negative counts used to mint extra claims),
## impressions strings only and deduped, timestamps sane ints.
static func clean_state(raw: Variant) -> Dictionary:
	var out := new_state()
	if not raw is Dictionary:
		return out
	var day := str(raw.get("day", ""))
	# Future-dated state (clock forward then corrected,
	# or tamper) bricked every claim as rollback until
	# that date. Clamp to today/now at load.
	var today := Time.get_date_string_from_system()
	var now_unix := int(Time.get_unix_time_from_system())
	out["day"] = day if day.length() == 10 and day <= today else today if day.length() == 10 else ""
	var counts: Dictionary = raw.get("counts", {}) if raw.get("counts", {}) is Dictionary else {}
	for key in counts:
		var id := str(key)
		var cap := 0
		for pid in PLACEMENTS:
			if pid == id or _cap_group(pid) == id:
				cap = maxi(cap, int(PLACEMENTS[pid]["daily_cap"]))
		if cap > 0 and typeof(counts[key]) in [TYPE_INT, TYPE_FLOAT]:
			out["counts"][id] = clampi(int(counts[key]), 0, cap)
	var lasts: Dictionary = raw.get("last", {}) if raw.get("last", {}) is Dictionary else {}
	for pid in PLACEMENTS:
		if typeof(lasts.get(pid, 0)) in [TYPE_INT, TYPE_FLOAT]:
			out["last"][pid] = clampi(int(lasts.get(pid, 0)), 0, now_unix)
	var impressions: Array = raw.get("impressions", []) if raw.get("impressions", []) is Array else []
	for imp in impressions:
		if typeof(imp) == TYPE_STRING and imp != "" and imp not in out["impressions"]:
			out["impressions"].append(imp)
	while out["impressions"].size() > 200:
		out["impressions"].pop_front()
	if typeof(raw.get("last_claim_unix", 0)) in [TYPE_INT, TYPE_FLOAT]:
		out["last_claim_unix"] = clampi(int(raw.get("last_claim_unix", 0)), 0, now_unix)
	return out

static func placement_ok(p: Dictionary) -> bool:
	return str(p.get("context", "")) in ALLOWED_CONTEXTS \
		and str(p.get("currency", "")) in ["gold", "gems", "boost", "fishing_boost", "meal_boost"] \
		and int(p.get("amount", 0)) > 0 \
		and int(p.get("daily_cap", 0)) > 0

static func _cap_group(placement_id: String) -> String:
	var p: Dictionary = PLACEMENTS.get(placement_id, {})
	return str(p.get("cap_group", placement_id))

## Claims used today in this placement's cap group. Legacy saves
## counted per placement; those fold into the group total until
## the next successful claim rewrites counts by group.
static func _used_today(state: Dictionary, placement_id: String,
		day_key: String) -> int:
	if str(state.get("day", "")) != day_key:
		return 0
	var counts: Dictionary = state.get("counts", {})
	var group := _cap_group(placement_id)
	if counts.has(group):
		return int(counts[group])
	var used := 0
	for id in PLACEMENTS:
		if _cap_group(id) == group:
			used += int(counts.get(id, 0))
	return used

static func claims_left(state: Dictionary, placement_id: String,
		day_key: String) -> int:
	if not PLACEMENTS.has(placement_id):
		return 0
	return maxi(0, int(PLACEMENTS[placement_id]["daily_cap"])
		- _used_today(state, placement_id, day_key))

## Ready-light predicate (round 21): lit exactly when
## the tap pays. Cap alone lied during cooldown, a lit
## Claim tap paid nothing. Same gates claim() enforces
## that a button can know: cap, cooldown, clock rollback.
static func claimable(state: Dictionary, placement_id: String,
		now_unix: int, day_key: String) -> bool:
	if not PLACEMENTS.has(placement_id):
		return false
	if claims_left(state, placement_id, day_key) <= 0:
		return false
	if now_unix < int(state.get("last_claim_unix", 0)):
		return false
	if str(state.get("day", "")) != "" \
			and day_key < str(state["day"]):
		return false
	var last := int(state.get("last", {}).get(placement_id, 0))
	if last > 0 and now_unix - last \
			< int(PLACEMENTS[placement_id]["cooldown_sec"]):
		return false
	return true

## Exact deal before the tap. Extras are stated only when the
## entitlement actually pays them; Remove Ads buttons say Claim,
## never Ad, because no ad will play.
static func button_label(state: Dictionary, placement_id: String,
		day_key: String, extras: bool = false,
		ad_free: bool = false) -> String:
	var p: Dictionary = PLACEMENTS.get(placement_id, {})
	if p.is_empty():
		return ""
	var tail := "%d left today" % claims_left(state, placement_id, day_key)
	if extras:
		tail = "+%d ◆ premium · +%d shards · %s" % [
			EXTRA_PREMIUM_GEMS, EXTRA_SHARDS, tail]
	var verb := "🎁 Claim:" if ad_free else "▶ Ad:"
	match str(p["currency"]):
		"meal_boost":
			return "%s Meal 60 + elixir 180 min ×3\n" % verb + tail
		"fishing_boost":
			return "%s Fishing %d min · wait halved\n" % [
				verb, int(p["amount"]) / 60] + tail
		"boost":
			return "%s Boost %d min · full can, half tend\n" % [
				verb, int(p["amount"]) / 60] + tail
	var icon := "◆" if str(p["currency"]) == "gems" else "🪙"
	return "%s +%d %s %s\n" % [verb, int(p["amount"]), icon,
		str(p["currency"])] + tail

## The one claim gate. Mutates state only on success.
## extras: starter pack owned or Remove Ads owned, pays
## +5 premium gems and +10 shards on top of the base reward.
## ad_free: Remove Ads owned, the tap claims with no ad; caps,
## cooldowns, context, and idempotency still apply.
## Returns {ok, reason, currency, amount, shards, premium_gems}.
static func claim(state: Dictionary, placement_id: String, context: String,
		impression_id: String, now_unix: int, day_key: String,
		extras: bool = false, ad_free: bool = false) -> Dictionary:
	var cleaned := clean_state(state)
	state.clear()
	state.merge(cleaned)
	var fail := func(reason: String) -> Dictionary:
		return {"ok": false, "reason": reason, "currency": "", "amount": 0,
			"shards": 0, "premium_gems": 0}
	if not PLACEMENTS.has(placement_id):
		return fail.call("unknown placement")
	var p: Dictionary = PLACEMENTS[placement_id]
	if not placement_ok(p):
		return fail.call("placement violates charter")
	if context not in ALLOWED_CONTEXTS or context != str(p["context"]):
		return fail.call("wrong context")
	if impression_id.is_empty():
		return fail.call("no impression")
	if impression_id.begins_with("dev:"):
		return fail.call("dev impression rejected")
	if impression_id.begins_with("adfree:") and not ad_free:
		return fail.call("ad-free claim without Remove Ads")
	# Only the SDK callback namespace may claim a watched ad;
	# a fabricated bare id from any other caller grants nothing.
	if not ad_free and not impression_id.begins_with("sdk:"):
		return fail.call("unverified impression")
	if ad_free and not impression_id.begins_with("adfree:"):
		return fail.call("ad-free claim malformed")
	if impression_id in state.get("impressions", []):
		return fail.call("impression already granted")
	if now_unix < int(state.get("last_claim_unix", 0)):
		return fail.call("clock rollback")
	if str(state.get("day", "")) != "" and day_key < str(state["day"]):
		return fail.call("clock rollback")
	var new_day := str(state.get("day", "")) != day_key
	if claims_left(state, placement_id, day_key) <= 0:
		return fail.call("daily cap reached")
	var last := int(state.get("last", {}).get(placement_id, 0))
	if last > 0 and now_unix - last < int(p["cooldown_sec"]):
		return fail.call("cooldown")
	if new_day:
		state["day"] = day_key
		state["counts"] = {}
	var group := _cap_group(placement_id)
	var used := _used_today(state, placement_id, day_key)
	var counts: Dictionary = state.get("counts", {})
	for id in PLACEMENTS:
		if _cap_group(id) == group and id != group:
			counts.erase(id)
	counts[group] = used + 1
	state["counts"] = counts
	var lasts: Dictionary = state.get("last", {})
	lasts[placement_id] = now_unix
	state["last"] = lasts
	var impressions: Array = state.get("impressions", [])
	impressions.append(impression_id)
	while impressions.size() > 200:
		impressions.pop_front()
	state["impressions"] = impressions
	state["last_claim_unix"] = now_unix
	return {"ok": true, "reason": "", "currency": str(p["currency"]),
		"amount": int(p["amount"]),
		"shards": EXTRA_SHARDS if extras else 0,
		"premium_gems": EXTRA_PREMIUM_GEMS if extras else 0}
