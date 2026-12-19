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

func ids(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		out.append(row["id"])
	return out

func _init() -> void:
	var scores := Scores.new_state()
	Scores.record(scores,
		{"game_id": "formation_strike", "score": 777}, "YOU")
	# Unacquired hidden (no free play).
	var rows := Terminal.entries(["bubble_trappers"], false,
		scores)
	check("acquired appears", "bubble_trappers" in ids(rows))
	check("unacquired hidden",
		"formation_strike" not in ids(rows), ids(rows))
	check("only acquired listed", rows.size() == 1, rows.size())
	# Acquired appears with BEST.
	rows = Terminal.entries(
		["bubble_trappers", "formation_strike"], false, scores)
	var detail := ""
	for row in rows:
		if row["id"] == "formation_strike":
			detail = str(row["detail"])
	check("acquired BEST shows", "BEST 777" in detail, detail)
	# Free play positive control shows all 9 (Pellet Maze added).
	rows = Terminal.entries([], true, scores)
	check("free play shows 9", rows.size() == 9, rows.size())
	# Save/load round-trip isolation via meta dict.
	var meta = Meta.new()
	meta.owned_cartridges = ["formation_strike"]
	var saved: Dictionary = meta.to_dict()
	var parsed: Dictionary = JSON.parse_string(
		JSON.stringify(saved))
	check("owned survives save roundtrip",
		parsed.get("owned_cartridges", [])
			== ["formation_strike"],
		parsed.get("owned_cartridges"))
	rows = Terminal.entries(parsed["owned_cartridges"],
		false, scores)
	check("gating survives roundtrip",
		ids(rows) == ["formation_strike"], ids(rows))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
