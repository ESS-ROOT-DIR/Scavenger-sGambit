extends SceneTree
const Terminal := preload("res://game/pc_terminal.gd")
const Scores := preload("res://game/cartridge_scores.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func detail_of(rows: Array, id: String) -> String:
	for row in rows:
		if row["id"] == id:
			return str(row["detail"])
	return ""

func _init() -> void:
	var s := Scores.new_state()
	Scores.record(s, {"game_id": "formation_strike",
		"score": 1234}, "YOU")
	Scores.record(s, {"game_id": "rockfall_blaster",
		"score": 56}, "YOU")
	var owned := ["formation_strike", "rockfall_blaster",
		"stack_chef"]
	var rows := Terminal.entries(owned, false, s)
	check("shelf BEST equals stored formation",
		"BEST 1234" in detail_of(rows, "formation_strike"),
		detail_of(rows, "formation_strike"))
	check("shelf BEST equals stored rockfall",
		"BEST 56" in detail_of(rows, "rockfall_blaster"),
		detail_of(rows, "rockfall_blaster"))
	check("unplayed acquired shows BEST 0",
		"BEST 0" in detail_of(rows, "stack_chef"),
		detail_of(rows, "stack_chef"))
	# Positive control: changed stored BEST changes shelf.
	Scores.record(s, {"game_id": "formation_strike",
		"score": 2000}, "YOU")
	rows = Terminal.entries(owned, false, s)
	check("changed BEST changes shelf",
		"BEST 2000" in detail_of(rows, "formation_strike"),
		detail_of(rows, "formation_strike"))
	# Lower score leaves shelf BEST.
	Scores.record(s, {"game_id": "formation_strike",
		"score": 10}, "YOU")
	rows = Terminal.entries(owned, false, s)
	check("lower score shelf BEST holds",
		"BEST 2000" in detail_of(rows, "formation_strike"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
