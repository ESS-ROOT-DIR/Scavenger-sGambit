extends SceneTree
const Scores := preload("res://game/cartridge_scores.gd")
const Meta := preload("res://game/meta.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var s := Scores.new_state()
	Scores.record(s, {"game_id": "rockfall_blaster",
		"score": 900}, "YOU")
	check("best set 900",
		Scores.best_of(s, "rockfall_blaster") == 900)
	# Lower score: BEST untouched, last/plays update.
	var outcome: Dictionary = Scores.record(s,
		{"game_id": "rockfall_blaster", "score": 200}, "YOU")
	check("lower not new best",
		not outcome.get("new_best", true), outcome)
	check("BEST never decreases",
		Scores.best_of(s, "rockfall_blaster") == 900)
	check("plays update on lower",
		Scores.plays_of(s, "rockfall_blaster") == 2)
	var cart: Dictionary = s["carts"]["rockfall_blaster"]
	check("last updates on lower",
		int(cart["last_score"]) == 200, cart)
	# Forged lower BEST write through record refused.
	for score in [0, 1, 899]:
		Scores.record(s, {"game_id": "rockfall_blaster",
			"score": score}, "YOU")
	check("forged lower writes refused",
		Scores.best_of(s, "rockfall_blaster") == 900)
	# Higher actually replaces (positive control).
	Scores.record(s, {"game_id": "rockfall_blaster",
		"score": 901}, "YOU")
	check("higher replaces BEST",
		Scores.best_of(s, "rockfall_blaster") == 901)
	# Save/load round-trip via meta JSON.
	var meta = Meta.new()
	meta.cartridge_scores = s
	var parsed: Dictionary = JSON.parse_string(
		JSON.stringify(meta.to_dict()))
	var cleaned := Scores.clean(
		parsed.get("cartridge_scores", {}))
	check("BEST survives save/load",
		Scores.best_of(cleaned, "rockfall_blaster") == 901)
	check("plays survive save/load",
		Scores.plays_of(cleaned, "rockfall_blaster") == 6,
		Scores.plays_of(cleaned, "rockfall_blaster"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
