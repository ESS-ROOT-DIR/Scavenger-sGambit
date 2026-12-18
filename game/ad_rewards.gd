extends RefCounted
## Rewarded ad placements and claim gate (docs/AD_REWARDS.md).
## Charter rule 8: rewarded and opt-in only, never during a match,
## never on a death screen, never forced. Every button states the
## exact reward and claims left before the tap. Grants are gold or
## gems plus a small shard trickle (Micheal 2026-12-16): never
## power, never friendship. Every reward also pays a small
## premium-currency amount: +1 gem on top of the stated reward
## (Micheal 2026-12-18), stated on the button before the tap.
## Shards stay unsold; ads are the one
## capped exception, 24/day max across every hook.
##
## Anti-cheat, never cheat: only the ad SDK rewarded callback may
## claim, with its impression id. Impressions grant exactly once,
## daily caps and cooldowns always apply, context must match the
## placement, and a rolled-back clock rejects the claim. Dev-stage
## clicks use the same gate with a "dev:" impression and the dev
## flag set; they obey caps and idempotency like real ads, so the
## dev path can never become a cheat path. When a server exists,
## AdMob server-side verification is the final word; this gate is
## the client half and never grants on its own say-so in release.

const PLACEMENTS := {
	"farm_gold": {"context": "farm", "currency": "gold", "amount": 25, "shards": 1, "premium_gems": 1,
		"daily_cap": 3, "cooldown_sec": 3600},
	"farm_gems": {"context": "farm", "currency": "gems", "amount": 10, "shards": 1, "premium_gems": 1,
		"daily_cap": 2, "cooldown_sec": 3600},
	# Ten minute farm boost (Micheal 2026-12-16): water can stays
	# full with the real count cached and restored at expiry,
	# tend time cut 50% from base. Amount is boost seconds.
	"farm_boost": {"context": "farm", "currency": "boost", "amount": 600,
		"shards": 1, "premium_gems": 1, "daily_cap": 3, "cooldown_sec": 1800},
	# Fishing boost (Micheal 2026-12-16): 30 minutes, max bite
	# wait cut 50% (30s cap becomes 15s before rod/bait mults).
	"farm_fishing": {"context": "farm", "currency": "fishing_boost",
		"amount": 1800, "shards": 1, "premium_gems": 1, "daily_cap": 2, "cooldown_sec": 3600},
	# Meal duration (Micheal 2026-12-16): triples food duration
	# to 75 min, then only death removes it. Stats never double.
	# Battle elixirs share the food clock (Micheal 2026-12-18):
	# this reward extends the elixir time as well.
	"farm_meals": {"context": "farm", "currency": "meal_boost",
		"amount": 1, "shards": 1, "premium_gems": 1, "daily_cap": 2, "cooldown_sec": 3600},
	"results_gold": {"context": "results", "currency": "gold", "amount": 50, "shards": 2, "premium_gems": 1,
		"daily_cap": 3, "cooldown_sec": 0},
	"results_gems": {"context": "results", "currency": "gems", "amount": 8, "shards": 2, "premium_gems": 1,
		"daily_cap": 3, "cooldown_sec": 0},
}

## Contexts where an ad button may exist. Match and death are
## deliberately absent and can never be added by data alone.
const ALLOWED_CONTEXTS := ["farm", "results", "hub"]

static func new_state() -> Dictionary:
	return {"day": "", "counts": {}, "last": {}, "impressions": [],
		"last_claim_unix": 0}

static func placement_ok(p: Dictionary) -> bool:
	return str(p.get("context", "")) in ALLOWED_CONTEXTS \
		and str(p.get("currency", "")) in ["gold", "gems", "boost", "fishing_boost", "meal_boost"] \
		and int(p.get("amount", 0)) > 0 \
		and int(p.get("premium_gems", 0)) > 0 \
		and int(p.get("daily_cap", 0)) > 0

static func claims_left(state: Dictionary, placement_id: String,
		day_key: String) -> int:
	if not PLACEMENTS.has(placement_id):
		return 0
	var used := 0
	if str(state.get("day", "")) == day_key:
		used = int(state.get("counts", {}).get(placement_id, 0))
	return maxi(0, int(PLACEMENTS[placement_id]["daily_cap"]) - used)

static func button_label(state: Dictionary, placement_id: String,
		day_key: String) -> String:
	var p: Dictionary = PLACEMENTS.get(placement_id, {})
	if p.is_empty():
		return ""
	var premium := int(p.get("premium_gems", 0))
	if str(p["currency"]) == "meal_boost":
		return "▶ Ad: triple meal + battle elixir duration to 75 min +%d ◆ premium gems +%d 💎 shards (%d left today)" % [
			premium, int(p.get("shards", 0)),
			claims_left(state, placement_id, day_key)]
	if str(p["currency"]) == "fishing_boost":
		return "▶ Ad: %d min fishing, max wait half +%d ◆ premium gems +%d 💎 shards (%d left today)" % [
			int(p["amount"]) / 60, premium, int(p.get("shards", 0)),
			claims_left(state, placement_id, day_key)]
	if str(p["currency"]) == "boost":
		return "▶ Ad: %d min boost, full can, water -2s + half tend +%d ◆ premium gems +%d 💎 shards (%d left today)" % [
			int(p["amount"]) / 60, premium, int(p.get("shards", 0)),
			claims_left(state, placement_id, day_key)]
	var icon := "◆" if str(p["currency"]) == "gems" else "🪙"
	return "▶ Ad: +%d %s %s +%d ◆ premium gems +%d 💎 shards (%d left today)" % [
		int(p["amount"]), icon, str(p["currency"]), premium,
		int(p.get("shards", 0)), claims_left(state, placement_id, day_key)]

## The one claim gate. Mutates state only on success.
## Returns {ok, reason, currency, amount, shards, premium_gems}.
static func claim(state: Dictionary, placement_id: String, context: String,
		impression_id: String, now_unix: int, day_key: String,
		dev: bool = false) -> Dictionary:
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
	if impression_id.begins_with("dev:") and not dev:
		return fail.call("dev impression outside dev mode")
	if impression_id in state.get("impressions", []):
		return fail.call("impression already granted")
	if now_unix < int(state.get("last_claim_unix", 0)):
		return fail.call("clock rollback")
	if str(state.get("day", "")) != day_key:
		state["day"] = day_key
		state["counts"] = {}
	if claims_left(state, placement_id, day_key) <= 0:
		return fail.call("daily cap reached")
	var last := int(state.get("last", {}).get(placement_id, 0))
	if last > 0 and now_unix - last < int(p["cooldown_sec"]):
		return fail.call("cooldown")
	var counts: Dictionary = state.get("counts", {})
	counts[placement_id] = int(counts.get(placement_id, 0)) + 1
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
		"amount": int(p["amount"]), "shards": int(p.get("shards", 0)),
		"premium_gems": int(p.get("premium_gems", 0))}
