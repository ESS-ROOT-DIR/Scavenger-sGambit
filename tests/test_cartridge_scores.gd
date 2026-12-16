extends SceneTree
## Cartridge scores pins: single-source ids against both
## catalogs, new best replaces / lower does not (positive
## controls both ways), DOS rows, serialize/clean tamper
## clamping, unknown ids dropped.
## Run: godot --headless -s tests/test_cartridge_scores.gd

const CartScores := preload("res://game/cartridge_scores.gd")
const Cartridges := preload("res://game/cartridges.gd")
const Catalog := preload("res://game/arcade_catalog.gd")
const Scores := preload("res://game/arcade_scores.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_ids()
	_record()
	_dos_rows()
	_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _ids() -> void:
	var known := CartScores.known_ids()
	check("known ids cover both catalogs, no dupes",
		known.size() == Catalog.GAMES.size()
			+ Cartridges.CATALOG.size()
		and known.size() == known.duplicate().size(),
		known.size())
	# Positive control: every catalog id is known and titled.
	var all_known := true
	for id in Catalog.GAMES:
		all_known = all_known and CartScores.is_known(id) \
			and CartScores.title_of(id) != ""
	for id in Cartridges.CATALOG:
		all_known = all_known and CartScores.is_known(id) \
			and CartScores.title_of(id) != ""
	check("every catalog id known with a title", all_known)
	check("invented id is not known",
		not CartScores.is_known("bubble_trappers_2")
		and CartScores.title_of("nope") == "")

func _record() -> void:
	var state := CartScores.new_state()
	var first := CartScores.record(state,
		{"game_id": "bubble_trappers", "score": 1200,
			"level": 2, "seconds": 90.0}, "mik")
	check("first run applies and sets best",
		first["applied"] and first["new_best"]
		and first["best"] == 1200
		and first["previous_best"] == 0
		and first["initials"] == "MIK"
		and first["rank"] == 1, first)
	# Positive control: higher score actually replaces.
	var higher := CartScores.record(state,
		{"game_id": "bubble_trappers", "score": 2500,
			"level": 3, "seconds": 60.0}, "abc")
	check("new best actually replaces best and initials",
		higher["new_best"] and higher["best"] == 2500
		and higher["previous_best"] == 1200
		and CartScores.best_of(state, "bubble_trappers")
			== 2500
		and state["carts"]["bubble_trappers"]["initials"]
			== "ABC", higher)
	# Negative control: lower score actually does not.
	var lower := CartScores.record(state,
		{"game_id": "bubble_trappers", "score": 900,
			"level": 1, "seconds": 30.0}, "xyz")
	check("lower score does not replace best",
		not lower["new_best"] and lower["best"] == 2500
		and CartScores.best_of(state, "bubble_trappers")
			== 2500
		and state["carts"]["bubble_trappers"]["initials"]
			== "ABC", lower)
	# Tie keeps the earlier holder.
	var tie := CartScores.record(state,
		{"game_id": "bubble_trappers", "score": 2500,
			"level": 3, "seconds": 10.0}, "zzz")
	check("tie does not replace best",
		not tie["new_best"]
		and state["carts"]["bubble_trappers"]["initials"]
			== "ABC")
	check("plays and playtime always count",
		CartScores.plays_of(state, "bubble_trappers") == 4
		and absf(float(state["carts"]["bubble_trappers"]
			["playtime"]) - 190.0) < 0.01)
	check("top-10 delegated to arcade_scores",
		Scores.table(state["arcade"], "bubble_trappers")
			.size() == 4
		and int(Scores.table(state["arcade"],
			"bubble_trappers")[0]["score"]) == 2500)
	# Collectible cartridge id records too.
	var cart := CartScores.record(state,
		{"game_id": "pond_hopper", "score": 300,
			"level": 1, "seconds": 45.0}, "mik")
	check("collectible cartridge records",
		cart["applied"] and cart["title"] == "Pond Hopper"
		and CartScores.best_of(state, "pond_hopper") == 300)
	# Unknown id drops and mutates nothing.
	var before := JSON.stringify(CartScores.serialize(state))
	var dropped := CartScores.record(state,
		{"game_id": "hacked_cart", "score": 999999,
			"level": 9, "seconds": 1.0}, "hax")
	check("unknown cart id dropped, state untouched",
		not dropped["applied"]
		and JSON.stringify(CartScores.serialize(state))
			== before)
	# Score clamping.
	var clamped := CartScores.record(state,
		{"game_id": "serpent_trail",
			"score": Scores.MAX_SCORE + 5000,
			"level": 1, "seconds": -5.0}, "mik")
	check("score clamped to arcade max, time floored",
		clamped["best"] == Scores.MAX_SCORE
		and clamped["playtime"] == 0.0)

func _dos_rows() -> void:
	var state := CartScores.new_state()
	CartScores.record(state,
		{"game_id": "bubble_trappers", "score": 2500,
			"level": 3, "seconds": 60.0}, "mik")
	CartScores.record(state,
		{"game_id": "bubble_trappers", "score": 100,
			"level": 1, "seconds": 10.0}, "mik")
	var rows := CartScores.dos_rows(state,
		["bubble_trappers", "serpent_trail", "hacked_cart"])
	check("dos rows skip unknown, keep order",
		rows.size() == 2
		and rows[0]["id"] == "bubble_trappers"
		and rows[1]["id"] == "serpent_trail")
	check("dos row carries title, best, plays",
		rows[0]["title"] == "Bubble Trappers"
		and rows[0]["best"] == 2500
		and rows[0]["plays"] == 2
		and "BUBBLE_TRAPP" in str(rows[0]["text"])
		and "BEST     2500" in str(rows[0]["text"])
		and "PLAYS   2" in str(rows[0]["text"])
		and "MIK" in str(rows[0]["text"]), rows[0]["text"])
	check("unplayed row reads dashes, not zero",
		rows[1]["best"] == 0 and rows[1]["plays"] == 0
		and "BEST --------" in str(rows[1]["text"]),
		rows[1]["text"])
	check("all_rows covers every known cartridge",
		CartScores.all_rows(state).size()
			== CartScores.known_ids().size())

func _clean() -> void:
	var dirty := {"carts": {
			"bubble_trappers": {"best": 999999999,
				"best_level": 0, "initials": "m!k2x",
				"plays": -4, "playtime": -10.0,
				"last_score": -1},
			"hacked_cart": {"best": 12345, "plays": 9},
			"pond_hopper": "junk"},
		"arcade": {"tables": {
				"bubble_trappers": [
					{"initials": "mik", "score": 500,
						"level": 2}],
				"hacked_cart": [
					{"initials": "hax", "score": 999,
						"level": 1}]},
			"plays": {"bubble_trappers": 3,
				"hacked_cart": 7},
			"playtime": {}}}
	var cleaned := CartScores.clean(dirty)
	check("clean drops unknown carts everywhere",
		"hacked_cart" not in cleaned["carts"]
		and "hacked_cart" not in cleaned["arcade"]["tables"]
		and "hacked_cart" not in cleaned["arcade"]["plays"]
		and "pond_hopper" not in cleaned["carts"])
	var cart: Dictionary = cleaned["carts"]["bubble_trappers"]
	check("clean clamps numbers and sanitizes initials",
		cart["best"] == Scores.MAX_SCORE
		and cart["best_level"] == 1
		and cart["initials"] == "MK2"
		and cart["plays"] == 0
		and cart["playtime"] == 0.0
		and cart["last_score"] == 0, cart)
	check("clean keeps legitimate arcade rows",
		Scores.table(cleaned["arcade"], "bubble_trappers")
			.size() == 1)
	check("garbage clean reads empty state",
		CartScores.clean("junk")["carts"].is_empty()
		and CartScores.clean(null)["carts"].is_empty())
	# Round trip: serialize then clean is identity on legit.
	var state := CartScores.new_state()
	CartScores.record(state,
		{"game_id": "river_crossing", "score": 800,
			"level": 2, "seconds": 120.0}, "mik")
	var round_trip := CartScores.clean(
		JSON.parse_string(JSON.stringify(
			CartScores.serialize(state))))
	check("serialize/clean JSON round trip keeps best",
		CartScores.best_of(round_trip, "river_crossing")
			== 800
		and CartScores.plays_of(round_trip,
			"river_crossing") == 1)
