extends RefCounted
## Per-cartridge high-score tables and daily-seed challenges.
## Pure caller-applies module, ready to lift into the assets
## repo (addons/arcade/). The PC shell owns saving; this owns
## what a valid table is, who qualifies, and tamper clamping.

const SaveClean := preload("res://addons/save_clean/save_clean.gd")
const TABLE_SIZE := 10
const MAX_SCORE := 99999999
const INITIALS_LEN := 3

static func new_state() -> Dictionary:
	return {"tables": {}, "playtime": {}, "plays": {}}

## Initials entry, arcade style: A-Z and 0-9 only, padded
## with "A" the way a cabinet starts on AAA.
static func clean_initials(raw: String) -> String:
	var out := ""
	for ch in raw.to_upper():
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
		if out.length() >= INITIALS_LEN:
			break
	while out.length() < INITIALS_LEN:
		out += "A"
	return out

static func table(state: Dictionary, game_id: String) -> Array:
	return state.get("tables", {}).get(game_id, [])

static func qualifies(state: Dictionary, game_id: String,
		score: int) -> bool:
	if score <= 0:
		return false
	var rows := table(state, game_id)
	if rows.size() < TABLE_SIZE:
		return true
	return score > int(rows[rows.size() - 1].get("score", 0))

## Insert a score; returns rank (1-based) or 0 when it does
## not make the table. Ties keep the earlier entry ahead:
## first to the score owns the rank.
static func insert(state: Dictionary, game_id: String,
		initials: String, score: int, level: int) -> int:
	if not qualifies(state, game_id, score):
		return 0
	if not (state.get("tables") is Dictionary):
		state["tables"] = {}
	var rows: Array = table(state, game_id).duplicate()
	var entry := {"initials": clean_initials(initials),
		"score": clampi(score, 0, MAX_SCORE),
		"level": maxi(1, level)}
	var rank := rows.size()
	for i in rows.size():
		if entry["score"] > int(rows[i].get("score", 0)):
			rank = i
			break
	rows.insert(rank, entry)
	while rows.size() > TABLE_SIZE:
		rows.pop_back()
	state["tables"][game_id] = rows
	return rank + 1

## File a finished credit: playtime and play count always
## count, score only if it qualifies. Returns the summary
## outcome for the PC to display.
static func file_credit(state: Dictionary,
		summary: Dictionary, initials: String) -> Dictionary:
	var game_id := str(summary.get("game_id", ""))
	if game_id.is_empty():
		return {"filed": false}
	if not (state.get("playtime") is Dictionary):
		state["playtime"] = {}
	if not (state.get("plays") is Dictionary):
		state["plays"] = {}
	state["playtime"][game_id] = float(
		state["playtime"].get(game_id, 0.0)) \
		+ maxf(0.0, float(summary.get("seconds", 0.0)))
	state["plays"][game_id] = int(
		state["plays"].get(game_id, 0)) + 1
	var rank := insert(state, game_id, initials,
		int(summary.get("score", 0)),
		int(summary.get("level", 1)))
	return {"filed": true, "game_id": game_id, "rank": rank,
		"plays": int(state["plays"][game_id]),
		"playtime": float(state["playtime"][game_id])}

## Persistence seam, ported not reinvented:
## addons/services/leaderboard.gd already owns top-10 boards
## on disk (user://leaderboard.json, atomic JSON, Play Games
## backend seam). This module owns arcade rules the board
## does not know: initials, qualifies, rank, playtime, daily
## seed, tamper clamping. Filing a credit submits through
## the leaderboard node; board name is the cartridge id.
static func submit_to_leaderboard(leaderboard: Object,
		summary: Dictionary, initials: String) -> bool:
	if leaderboard == null \
			or not leaderboard.has_method("submit"):
		return false
	var game_id := str(summary.get("game_id", ""))
	var score := int(summary.get("score", 0))
	if game_id.is_empty() or score <= 0:
		return false
	leaderboard.submit(game_id, score,
		clean_initials(initials))
	return true

## Daily challenge seed: same date string, same seed, every
## machine. Caller passes "YYYY-MM-DD" in the player's zone.
static func daily_seed(date_string: String,
		game_id: String) -> int:
	return abs(hash([date_string, game_id])) % 1000000000

static func serialize(state: Dictionary) -> Dictionary:
	return clean(state)

## Tamper clamping: known shape only, scores and counts in
## range, tables sorted and capped, initials sanitized.
static func clean(raw: Variant) -> Dictionary:
	var out := new_state()
	if not (raw is Dictionary):
		return out
	if raw.get("tables") is Dictionary:
		for game_id in raw["tables"]:
			var rows_in: Variant = raw["tables"][game_id]
			if not (rows_in is Array):
				continue
			var rows: Array = []
			for r in rows_in:
				if r is Dictionary \
						and SaveClean.integer(
							r.get("score", 0)) > 0:
					rows.append({
						"initials": clean_initials(
							SaveClean.text(
								r.get("initials", ""), 16)),
						"score": SaveClean.clamped_int(
							r["score"], 0, MAX_SCORE),
						"level": SaveClean.clamped_int(
							r.get("level", 1), 1, 999, 1)})
			rows.sort_custom(func(a: Dictionary,
					b: Dictionary) -> bool:
				return int(a["score"]) > int(b["score"]))
			while rows.size() > TABLE_SIZE:
				rows.pop_back()
			if not rows.is_empty():
				out["tables"][str(game_id)] = rows
	for key in ["playtime", "plays"]:
		if raw.get(key) is Dictionary:
			for game_id in raw[key]:
				var v := SaveClean.number(raw[key][game_id])
				if v > 0.0:
					out[key][str(game_id)] = v \
						if key == "playtime" else int(v)
	return out
