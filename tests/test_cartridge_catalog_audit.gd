extends SceneTree
## Catalog completeness audit: every playable row resolves
## to a loadable script, scores key, save round-trip, and
## complete DOS row. Bogus row must fail, Serpent must pass.
const Catalog := preload("res://game/arcade_catalog.gd")
const Terminal := preload("res://game/pc_terminal.gd")
const Scores := preload("res://game/cartridge_scores.gd")
const Saves := preload("res://game/cartridge_saves.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func audit_row(id: String) -> Dictionary:
	var result := {"catalog": id in Catalog.GAMES,
		"script": false, "scores_key": Scores.is_known(id),
		"save_roundtrip": false, "dos_row": false}
	var path := "res://game/%s.gd" % id
	if ResourceLoader.exists(path):
		result["script"] = load(path) != null
	var state := Scores.new_state()
	var outcome: Dictionary = Scores.record(state,
		{"game_id": id, "score": 123, "level": 2}, "YOU")
	if outcome.get("applied", false):
		var cleaned := Scores.clean(Scores.serialize(state))
		result["save_roundtrip"] = \
			Scores.best_of(cleaned, id) == 123 \
			and Scores.plays_of(cleaned, id) == 1
	var rows: Array = Terminal.entries([id], true, state)
	for row in rows:
		if row["id"] == id and str(row["title"]) != "" \
				and "BEST" in str(row["detail"]):
			result["dos_row"] = true
	return result

func _init() -> void:
	for id in Terminal.PLAYABLE:
		var r := audit_row(id)
		check(id + " catalog", r["catalog"])
		check(id + " script loads", r["script"])
		check(id + " scores key", r["scores_key"])
		check(id + " save roundtrips", r["save_roundtrip"])
		check(id + " dos row complete", r["dos_row"])
	# Positive controls.
	var serpent := audit_row("serpent_trail")
	check("serpent passes all", serpent.values().all(
		func(v: Variant) -> bool: return bool(v)), serpent)
	var bogus := audit_row("bogus_cart_xyz")
	check("bogus row fails audit", not bogus.values().all(
		func(v: Variant) -> bool: return bool(v)), bogus)
	check("bogus scores refused", not bogus["scores_key"])
	# Saves module shape round-trips for a known cart.
	var saves := Saves.new_state()
	var cleaned := Saves.clean(Saves.serialize(saves))
	check("saves shape roundtrips", cleaned is Dictionary
		and cleaned.has("cards"), cleaned.keys())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
