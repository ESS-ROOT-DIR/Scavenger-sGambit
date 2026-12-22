extends RefCounted
## Daily favors (Claude patch spec, Micheal relayed
## 2026-12-22): the weekly friend's card asks for goods
## once per real day. Bring them, gain 1 heart and 5
## gems; the seventh favor of the week pays a 25 gem
## bonus (60 gems across a full week). Seven favors
## carry the friend to 7 hearts, and Endless heart
## gifts cover the last 3 for the legendary.
##
## Pure logic over dictionaries; meta.gd owns stocks,
## gems, and persistence, hub.gd owns the card button.
## Amounts are shaping for Micheal's feel call.

const RivalState := preload("res://game/rival_state.gd")

const HEART_POINTS := 100 ## one heart of friendship
const GEMS := 5
const WEEKLY_BONUS_GEMS := 25
const WEEKLY_BONUS_AT := 7 ## seventh favor of the week
## The ask rotates by real day, same clock as rival
## visits (RivalFarms.visit_day, midnight UTC).
const ASKS := [
	{"kind": "herbs", "need": 10, "label": "herbs"},
	{"kind": "berries", "need": 8, "label": "berries"},
	{"kind": "fish", "need": 3, "label": "fish"},
]

static func ask_for_day(day: int) -> Dictionary:
	return ASKS[posmod(day, ASKS.size())].duplicate()

static func count_of(weekly_friend: Dictionary) -> int:
	return clampi(int(weekly_friend.get("favor_count", 0)),
		0, WEEKLY_BONUS_AT)

## Same truth without mutating anything, so the card
## button lights exactly when the tap pays and says
## why when it cannot. have = player's stock of the
## ask kind. Refusals: not this week's chosen friend,
## already done today, hearts maxed, short on goods
## (Need message names the ask and what is in hand).
static func preview(weekly_friend: Dictionary, week: String,
		name: String, entry: Dictionary, day: int,
		have: int) -> Dictionary:
	var ask := ask_for_day(day)
	var out := {"ok": false, "reason": "", "ask": ask,
		"have": have, "count": count_of(weekly_friend),
		"gems": GEMS, "bonus": 0}
	if str(weekly_friend.get("week", "")) != week \
			or str(weekly_friend.get("name", "")) != name:
		out["reason"] = "choose weekly friend first"
		return out
	if int(weekly_friend.get("favor_last_day", 0)) >= day \
			and day > 0:
		out["reason"] = "done today"
		return out
	if int(entry.get("friendship", 0)) \
			>= RivalState.cap_of(entry):
		out["reason"] = "hearts maxed"
		return out
	if have < int(ask["need"]):
		out["reason"] = "Need %d %s (have %d)" % [
			int(ask["need"]), str(ask["label"]), have]
		return out
	out["ok"] = true
	if int(out["count"]) + 1 == WEEKLY_BONUS_AT:
		out["bonus"] = WEEKLY_BONUS_GEMS
		out["gems"] = GEMS + WEEKLY_BONUS_GEMS
	return out

## Record a completed favor on the weekly friend record
## and raise friendship one heart. Caller spends the
## goods and credits gems from the preview first; this
## only lands after preview said ok.
static func complete(weekly_friend: Dictionary,
		entry: Dictionary, day: int) -> Dictionary:
	var gained := RivalState.add_friendship(
		entry, HEART_POINTS)
	weekly_friend["favor_count"] = mini(
		count_of(weekly_friend) + 1, WEEKLY_BONUS_AT)
	weekly_friend["favor_last_day"] = day
	entry["met"] = true
	entry["discovered"] = true
	return {"gained": gained,
		"count": int(weekly_friend["favor_count"]),
		"hearts": RivalState.hearts_of(entry),
		"max_hearts": RivalState.MAX_HEARTS}
