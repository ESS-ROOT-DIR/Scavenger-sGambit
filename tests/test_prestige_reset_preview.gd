extends SceneTree
## Prestige reset preview pins, standalone.
## Run: godot --headless -s tests/test_prestige_reset_preview.gd

const Preview := preload("res://game/prestige_reset_preview.gd")
const Prestige := preload("res://game/prestige.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _keys(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		out.append(row["key"])
	return out

func _init() -> void:
	var rows := Preview.rows()
	check("five tier previews, names single-sourced",
		rows.size() == 5
		and rows[0]["title"] == Prestige.title_of(1)
		and rows[4]["title"] == "Starfall Legend")
	var first: Dictionary = rows[0]
	check("weekly reset only dispositions and shards",
		_keys(first["would_reset"]) == ["rival_dispositions", "shards"]
		and "farm_plots" in _keys(first["would_keep"])
		and "unlocks" in _keys(first["would_keep"])
		and "difficulty_unlocked_max" in _keys(first["would_keep"]))
	check("cartridge scores and fish log protected candidates",
		"owned_cartridges" in _keys(
			first["protected_keep_candidates"])
		and "fish_log" in _keys(
			first["protected_keep_candidates"]))
	check("higher tier shows more perk than lower",
		rows[4]["perks_gained"]["starting_bait"]
			> rows[0]["perks_gained"]["starting_bait"]
		and rows[4]["perks_gained"]["title_glow"])
	check("ruling recorded, weekly chances listed",
		str(first["warning"]).contains("Everything else accumulates")
		and not first["requires_micheal_ruling"]
		and "friend_present" in _keys(first["weekly_chances"])
		and "ability_upgrade_roll" in _keys(first["weekly_chances"])
		and first["kept_relic"]["count"] == 1
		and first["kept_relic"]["upgrade_roll"])
	check("verdict refuses apply without ruling flag",
		not Preview.verdict(1, false)["apply"]
		and Preview.verdict(1, false)["requires_micheal_ruling"])
	check("verdict applies only with ruling flag",
		Preview.verdict(1, true)["apply"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
