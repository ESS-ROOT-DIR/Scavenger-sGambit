extends SceneTree
const Terminal := preload("res://game/pc_terminal.gd")
const Scores := preload("res://game/cartridge_scores.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var s := Scores.new_state()
	for i in Terminal.PLAYABLE.size():
		var id: String = Terminal.PLAYABLE[i]
		if i == 7:
			continue  # river_crossing stays unplayed
		Scores.record(s, {"game_id": id,
			"score": 500 + i * 10}, "YOU")
		Scores.record(s, {"game_id": id, "score": 25}, "YOU")
	var rows := Scores.dos_rows(s, Terminal.PLAYABLE)
	check("9 shelf rows", rows.size() == 9, rows.size())
	for i in rows.size():
		var row: Dictionary = rows[i]
		if i == 7:
			check("unplayed no fake BEST",
				"--------" in str(row["text"])
				and int(row["best"]) == 0, row["text"])
			check("unplayed plays 0",
				int(row["plays"]) == 0)
		else:
			check(row["id"] + " shelf BEST truth",
				int(row["best"]) == 500 + i * 10
				and str(500 + i * 10) in str(row["text"]),
				row["text"])
			check(row["id"] + " shelf plays truth",
				int(row["plays"]) == 2
				and "PLAYS   2" in str(row["text"]),
				row["text"])
	# Corrupted row positive control fails truth check.
	var corrupted := Scores.clean({"carts": {
		"formation_strike": {"best": -999, "plays": -1}}})
	var crow: Dictionary = Scores.dos_rows(corrupted,
		["formation_strike"])[0]
	check("corrupted row no fake BEST",
		int(crow["best"]) == 0
		and "--------" in str(crow["text"]), crow["text"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
