extends RefCounted
## Per-cartridge high-score / best-run table. Pure
## caller-applies module over cartridges.gd (collectible
## catalog) and arcade_scores.gd (top-10 tables, initials,
## clamping). Single-source ids: a score can only land on
## an id that exists in arcade_catalog.GAMES or
## cartridges.CATALOG; unknown ids are dropped everywhere,
## including clean() on a tampered save.
##
## State: {"carts": {id: {"best", "best_level", "initials",
## "plays", "playtime", "last_score"}}, "arcade": the
## arcade_scores state for top-10 tables}. record() is the
## one write path; dos_rows() is data for the DOS terminal
## list, formatted there or here from the same rows.

const Cartridges := preload("res://game/cartridges.gd")
const Catalog := preload("res://game/arcade_catalog.gd")
const Scores := preload("res://game/arcade_scores.gd")
const SaveClean := preload("res://addons/save_clean/save_clean.gd")

const MAX_PLAYS := 999999
const MAX_PLAYTIME := 3600000.0  # 1000 hours, tamper cap

static func known_ids() -> Array:
	var out: Array = []
	for id in Catalog.GAMES:
		out.append(id)
	for id in Cartridges.CATALOG:
		if id not in out:
			out.append(id)
	return out

static func is_known(id: String) -> bool:
	return id in Catalog.GAMES or id in Cartridges.CATALOG

static func title_of(id: String) -> String:
	if id in Catalog.GAMES:
		return str(Catalog.GAMES[id]["title"])
	if id in Cartridges.CATALOG:
		return str(Cartridges.CATALOG[id]["title"])
	return ""

static func new_state() -> Dictionary:
	return {"carts": {}, "arcade": Scores.new_state()}

static func _cart(state: Dictionary, id: String) -> Dictionary:
	return state.get("carts", {}).get(id, {})

static func best_of(state: Dictionary, id: String) -> int:
	return int(_cart(state, id).get("best", 0))

static func plays_of(state: Dictionary, id: String) -> int:
	return int(_cart(state, id).get("plays", 0))

## Record a finished run. Caller applies the outcome (DOS
## flash, toast, save). A new best replaces best/initials/
## level; a lower or tying score does not, first to the
## score owns it, same rule as arcade_scores. Plays and
## playtime always count for a known cartridge. Unknown
## ids drop with applied=false and mutate nothing.
static func record(state: Dictionary, summary: Dictionary,
		initials: String) -> Dictionary:
	var id := str(summary.get("game_id",
		summary.get("id", "")))
	if not is_known(id):
		return {"applied": false, "reason": "unknown cartridge",
			"id": id}
	if not (state.get("carts") is Dictionary):
		state["carts"] = {}
	if not (state.get("arcade") is Dictionary):
		state["arcade"] = Scores.new_state()
	var score := clampi(int(summary.get("score", 0)), 0,
		Scores.MAX_SCORE)
	var level := maxi(1, int(summary.get("level", 1)))
	var cart: Dictionary = _cart(state, id).duplicate()
	var previous_best := int(cart.get("best", 0))
	var new_best := score > previous_best
	cart["plays"] = mini(MAX_PLAYS,
		int(cart.get("plays", 0)) + 1)
	cart["playtime"] = minf(MAX_PLAYTIME,
		float(cart.get("playtime", 0.0))
		+ maxf(0.0, float(summary.get("seconds", 0.0))))
	cart["last_score"] = score
	if new_best:
		cart["best"] = score
		cart["best_level"] = level
		cart["initials"] = Scores.clean_initials(initials)
	elif not cart.has("best"):
		cart["best"] = 0
		cart["best_level"] = 1
		cart["initials"] = Scores.clean_initials("")
	state["carts"][id] = cart
	# Top-10 table delegates to arcade_scores, one rule set.
	var filed := Scores.file_credit(state["arcade"],
		{"game_id": id, "score": score, "level": level,
			"seconds": float(summary.get("seconds", 0.0))},
		initials)
	return {"applied": true, "id": id, "title": title_of(id),
		"score": score, "previous_best": previous_best,
		"best": int(cart["best"]), "new_best": new_best,
		"rank": int(filed.get("rank", 0)),
		"plays": int(cart["plays"]),
		"playtime": float(cart["playtime"]),
		"initials": str(cart["initials"])}

static func _dos_name(title: String) -> String:
	var clean := ""
	for ch in title.to_upper():
		if ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
			clean += ch
		elif ch == " " and not clean.ends_with("_"):
			clean += "_"
	return clean.left(12).rpad(12)

## DOS-formatted score rows as data for the terminal list.
## ids order is preserved (terminal passes its list order);
## unknown ids are skipped, unplayed carts read BEST
## -------- so the column never lies with a zero.
static func dos_rows(state: Dictionary, ids: Array) -> Array:
	var out: Array = []
	for raw_id in ids:
		var id := str(raw_id)
		if not is_known(id):
			continue
		var cart := _cart(state, id)
		var best := int(cart.get("best", 0))
		var plays := int(cart.get("plays", 0))
		var initials := str(cart.get("initials", ""))
		var best_text := "%8d" % best if best > 0 \
			else "--------"
		out.append({"id": id, "title": title_of(id),
			"dos_name": _dos_name(title_of(id)),
			"best": best, "plays": plays,
			"initials": initials,
			"text": "%s .CRT  BEST %s  PLAYS %3d  %s" % [
				_dos_name(title_of(id)), best_text, plays,
				initials if best > 0 else ""]})
	return out

## Rows for every known cartridge, catalog order.
static func all_rows(state: Dictionary) -> Array:
	return dos_rows(state, known_ids())

static func serialize(state: Dictionary) -> Dictionary:
	return clean(state)

## Tamper clamping: unknown cart ids dropped from both the
## best table and the delegated arcade tables, numbers in
## range, initials sanitized by arcade_scores rules.
static func clean(raw: Variant) -> Dictionary:
	var out := new_state()
	if not (raw is Dictionary):
		return out
	if raw.get("carts") is Dictionary:
		for raw_id in raw["carts"]:
			var id := str(raw_id)
			var cart_in: Variant = raw["carts"][raw_id]
			if not is_known(id) \
					or not (cart_in is Dictionary):
				continue
			out["carts"][id] = {
				"best": SaveClean.clamped_int(
					cart_in.get("best", 0), 0,
					Scores.MAX_SCORE),
				"best_level": SaveClean.clamped_int(
					cart_in.get("best_level", 1), 1, 999, 1),
				"initials": Scores.clean_initials(
					SaveClean.text(
						cart_in.get("initials", ""), 16)),
				"plays": SaveClean.clamped_int(
					cart_in.get("plays", 0), 0, MAX_PLAYS),
				"playtime": clampf(SaveClean.number(
					cart_in.get("playtime", 0.0)),
					0.0, MAX_PLAYTIME),
				"last_score": SaveClean.clamped_int(
					cart_in.get("last_score", 0), 0,
					Scores.MAX_SCORE)}
	var arcade := Scores.clean(raw.get("arcade", {}))
	for key in ["tables", "playtime", "plays"]:
		var kept := {}
		for game_id in arcade[key]:
			if is_known(str(game_id)):
				kept[str(game_id)] = arcade[key][game_id]
		arcade[key] = kept
	out["arcade"] = arcade
	return out
