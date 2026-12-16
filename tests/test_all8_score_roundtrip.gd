extends SceneTree
const Terminal := preload("res://game/pc_terminal.gd")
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
	var expected := {}
	for i in Terminal.PLAYABLE.size():
		var id: String = Terminal.PLAYABLE[i]
		var best := 1000 + i * 111
		Scores.record(s, {"game_id": id, "score": best}, "YOU")
		Scores.record(s, {"game_id": id, "score": 50}, "YOU")
		expected[id] = best
	var meta = Meta.new()
	meta.cartridge_scores = s
	var parsed: Dictionary = JSON.parse_string(
		JSON.stringify(meta.to_dict()))
	var cleaned := Scores.clean(
		parsed.get("cartridge_scores", {}))
	for id in Terminal.PLAYABLE:
		check(id + " BEST roundtrip",
			Scores.best_of(cleaned, id) == expected[id],
			Scores.best_of(cleaned, id))
		check(id + " plays roundtrip",
			Scores.plays_of(cleaned, id) == 2)
		var cart: Dictionary = cleaned["carts"][id]
		check(id + " last roundtrip",
			int(cart["last_score"]) == 50, cart)
	# Corrupted positive control: garbage must not pass as-is.
	var corrupted := Scores.clean({"carts": {
		"formation_strike": {"best": -50, "plays": -3,
			"last_score": 999999999},
		"bogus_cart": {"best": 5000, "plays": 9}}})
	check("corrupted negative BEST clamped",
		Scores.best_of(corrupted, "formation_strike") == 0)
	check("corrupted bogus cart dropped",
		not corrupted["carts"].has("bogus_cart"))
	check("corrupted huge last clamped",
		int(corrupted["carts"]["formation_strike"]
			["last_score"]) < 999999999)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
