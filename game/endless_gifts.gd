extends RefCounted
## Endless heart gifts (Micheal, 2026-12-18). Rare drops that
## ONLY fall in Endless mode, made for one thing: mailing to
## a rival to raise their hearts. The player balances their
## own scales: spend gifts now on a neutral, or save them
## for the weekly friend choice. If the chosen friend's
## hearts are maxed that week, they give their legendary
## gift, once that week.
##
## Same cap law (Micheal 2026-12-20): every rival
## 1000 friendship, ten hearts, every disposition.
## Gifts never turn the nemesis: mailing the nemesis is
## refused and the gift stays in your pocket. The weekly
## chosen rival takes the friendly disposition, swapped
## with whoever held it so the 1/2/6/1 split holds.
##
## Pure logic over dictionaries; meta.gd owns persistence,
## farm.gd owns the mailbox panel, main.gd rolls drops.

const RivalState := preload("res://game/rival_state.gd")
const GiftGrants := preload("res://game/gift_grants.gd")

## Heart gifts: points are friendship, 100 points = 1 heart.
const CATALOG := {
	"heartseed": {"title": "Gilded Heartseed", "points": 100,
		"weight": 60},
	"moonpetal": {"title": "Moonpetal Brooch", "points": 200,
		"weight": 30},
	"eclipse_keepsake": {"title": "Eclipse Keepsake",
		"points": 300, "weight": 10},
}
const ORDER := ["heartseed", "moonpetal", "eclipse_keepsake"]
## Rare, endless only. Rival kills are the real source;
## creatures trickle. Expected value about 30 friendship
## points per rival kill, so maxing a chosen friend from
## zero is a saved-up week of Endless, not one lucky drop.
const RIVAL_DROP_CHANCE := 0.20
const CREATURE_DROP_CHANCE := 0.05
## Legendary payout order: next unowned epic friend gift.
## Gift field first (Claude fix, Micheal relayed
## 2026-12-22): the Home PC already lives in the house,
## so it leaves the ladder; radio and Victrola close it.
const LEGENDARY_ORDER := ["gift_field", "epic_fishing_rod",
	"epic_hoe", "epic_frying_pan", "sprinkler",
	"radio", "victrola"]
const LEGENDARY_GOLD_FALLBACK := 250

static func title_of(gift_id: String) -> String:
	return str(CATALOG.get(gift_id, {}).get("title", gift_id))

static func points_of(gift_id: String) -> int:
	return int(CATALOG.get(gift_id, {}).get("points", 0))

static func stock_total(stock: Dictionary) -> int:
	var n := 0
	for id in ORDER:
		n += maxi(0, int(stock.get(id, 0)))
	return n

static func stock_points(stock: Dictionary) -> int:
	var n := 0
	for id in ORDER:
		n += maxi(0, int(stock.get(id, 0))) * points_of(id)
	return n

## Roll one drop. Returns gift id or "". Endless only: the
## caller passes the mode, non-endless can never drop, which
## is the whole point of the lock on the mode.
static func roll_drop(endless: bool, rival_kill: bool,
		rng: RandomNumberGenerator) -> String:
	if not endless:
		return ""
	var chance := RIVAL_DROP_CHANCE if rival_kill \
		else CREATURE_DROP_CHANCE
	if rng.randf() >= chance:
		return ""
	var total := 0
	for id in ORDER:
		total += int(CATALOG[id]["weight"])
	var roll := rng.randi_range(1, total)
	for id in ORDER:
		roll -= int(CATALOG[id]["weight"])
		if roll <= 0:
			return id
	return ORDER[0]

static func hearts_of(entry: Dictionary) -> int:
	return RivalState.hearts_of(entry)

static func max_hearts_of(entry: Dictionary) -> int:
	return RivalState.cap_of(entry) / 100

static func at_max(entry: Dictionary) -> bool:
	return int(entry.get("friendship", 0)) >= RivalState.cap_of(entry)

## Mail one gift. Mutates stock and the rival entry on
## success only. Refusals never consume: no stock, unknown
## rival/gift, nemesis (gifts do not turn a nemesis), or
## already at 1000 (no wasted hearts).
## Outcome: {ok, reason, gained, wasted, hearts, max_hearts,
## maxed}.
static func mail_gift(stock: Dictionary, rival_state: Dictionary,
		name: String, gift_id: String) -> Dictionary:
	if not CATALOG.has(gift_id):
		return {"ok": false, "reason": "unknown_gift"}
	if int(stock.get(gift_id, 0)) <= 0:
		return {"ok": false, "reason": "no_stock"}
	if not rival_state.has(name):
		return {"ok": false, "reason": "unknown_rival"}
	var entry: Dictionary = rival_state[name]
	if str(entry.get("disposition", "")) == RivalState.NEMESIS:
		return {"ok": false, "reason": "nemesis_refuses"}
	if at_max(entry):
		return {"ok": false, "reason": "already_maxed",
			"hearts": hearts_of(entry),
			"max_hearts": max_hearts_of(entry)}
	stock[gift_id] = int(stock[gift_id]) - 1
	var was := str(entry.get("disposition", ""))
	var gained := RivalState.add_friendship(entry, points_of(gift_id))
	entry["gifts_received"] = int(entry.get("gifts_received", 0)) + 1
	entry["met"] = true
	entry["discovered"] = true
	return {"ok": true, "reason": "", "gained": gained,
		"disposition": str(entry.get("disposition", "")),
		"became_neutral": was == RivalState.NEVER
			and str(entry.get("disposition", "")) == RivalState.NEUTRAL,
		"wasted": points_of(gift_id) - gained,
		"hearts": hearts_of(entry),
		"max_hearts": max_hearts_of(entry),
		"maxed": at_max(entry)}

## Weekly friend choice. One pick per week, locked once made.
## The chosen rival swaps dispositions with whoever holds
## friendly, so the split holds. Same 1000 cap for
## everyone. The nemesis can never be chosen. Mutates
## rival_state and returns the new weekly_friend record, or
## {} with reason in outcome when refused. Caller stores
## the record; a new week key means a fresh choice.
static func choose_weekly_friend(rival_state: Dictionary,
		current: Dictionary, week: String,
		name: String) -> Dictionary:
	if not rival_state.has(name):
		return {"ok": false, "reason": "unknown_rival"}
	if str(current.get("week", "")) == week \
			and str(current.get("name", "")) != "":
		return {"ok": false, "reason": "already_chosen",
			"name": str(current["name"])}
	var entry: Dictionary = rival_state[name]
	if str(entry.get("disposition", "")) == RivalState.NEMESIS:
		return {"ok": false, "reason": "nemesis_never_friend"}
	for other in rival_state:
		var o: Dictionary = rival_state[other]
		if other != name and str(o.get("disposition", "")) \
				== RivalState.FRIENDLY:
			o["disposition"] = str(entry["disposition"])
			o["friendship"] = mini(int(o["friendship"]),
				RivalState.cap_of(o))
			break
	entry["disposition"] = RivalState.FRIENDLY
	return {"ok": true, "reason": "", "weekly_friend": {
		"week": week, "name": name, "legendary_claimed": false,
		"favor_count": 0, "favor_last_day": 0}}

## The legendary payout check: chosen friend, this week,
## hearts maxed, not yet claimed. Returns the gift id to
## grant (next unowned epic) or "" when not due. Caller
## applies through GiftGrants and marks claimed; when every
## epic is owned the payout is gold, id "gold".
static func legendary_due(weekly_friend: Dictionary,
		rival_state: Dictionary, week: String,
		meta_like: Dictionary) -> String:
	if str(weekly_friend.get("week", "")) != week:
		return ""
	if bool(weekly_friend.get("legendary_claimed", false)):
		return ""
	var name := str(weekly_friend.get("name", ""))
	if name == "" or not rival_state.has(name):
		return ""
	var entry: Dictionary = rival_state[name]
	if str(entry.get("disposition", "")) != RivalState.FRIENDLY:
		return ""
	if not at_max(entry):
		return ""
	for gift_id in LEGENDARY_ORDER:
		var field := str(GiftGrants.GIFTS[gift_id]["field"])
		if not bool(meta_like.get(field, false)):
			return gift_id
	return "gold"

static func legendary_title(gift_id: String) -> String:
	if gift_id == "gold":
		return "%d gold" % LEGENDARY_GOLD_FALLBACK
	return str(GiftGrants.GIFTS.get(gift_id, {}).get("title", gift_id))
