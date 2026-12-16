extends SceneTree
## Cartridge pins, standalone.
## Run: godot --headless -s tests/test_cartridges.gd

const Cartridges := preload("res://game/cartridges.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _rarity(id: String) -> String:
	return str(Cartridges.CATALOG[id]["rarity"])

func _init() -> void:
	var s := Cartridges.new_state()
	var out := Cartridges.unlock(s, "pond_hopper", "shrine")
	check("unlock new cartridge",
		out["applied"] and out["is_new"] and out["count"] == 1)
	out = Cartridges.unlock(s, "pond_hopper", "shrine")
	check("duplicate stacks, trade-later flagged, no trading yet",
		out["duplicate"] and out["count"] == 2 and out["trade_later"])
	check("source cannot unlock above its ceiling",
		not Cartridges.unlock(s, "apex_arcade", "shrine")["applied"]
		and Cartridges.count_of(s, "apex_arcade") == 0)
	check("season source reaches legendary",
		Cartridges.unlock(s, "apex_arcade", "season")["applied"])
	check("unknown id and source refused",
		not Cartridges.unlock(s, "junk", "shrine")["applied"]
		and not Cartridges.unlock(s, "pond_hopper", "junk")["applied"])
	check("completion counts unique owned",
		Cartridges.completion(s) == {"owned": 2, "total": 12})
	check("shelf rows cover catalog with trade flags",
		Cartridges.shelf(s).size() == 12
		and Cartridges.shelf(s).filter(func(r: Dictionary) -> bool:
			return r["trade_later"]).size() == 1)
	# Deterministic rolls.
	check("roll deterministic in seed source index",
		Cartridges.roll("shrine", 777, 3)
			== Cartridges.roll("shrine", 777, 3)
		and Cartridges.roll("junk", 777, 3) == "")
	# Positive control: common source cannot reach gated rarities,
	# rare sources actually do, over many seeded rolls.
	var shrine_max := 0
	var gift_epic := 0
	var season_legendary := 0
	for i in 600:
		shrine_max = maxi(shrine_max, Cartridges.RARITIES.find(
			_rarity(Cartridges.roll("shrine", 4242, i))))
		if _rarity(Cartridges.roll("rival_gift", 4242, i)) == "epic":
			gift_epic += 1
		if _rarity(Cartridges.roll("season", 4242, i)) == "legendary":
			season_legendary += 1
	check("shrine rolls never reach epic or legendary",
		shrine_max <= 1, shrine_max)
	check("rival gift rolls actually reach epic",
		gift_epic > 60, gift_epic)
	check("season rolls actually reach legendary",
		season_legendary > 40, season_legendary)
	# Tamper clamping.
	var dirty := Cartridges.clean({"owned":
		{"pond_hopper": 500, "junk_cart": 9, "koi_keeper": -2,
			"apex_arcade": 1}})
	check("tampered collection actually clamped",
		dirty["owned"] == {"pond_hopper": 99, "apex_arcade": 1}, dirty)
	var parsed: Variant = JSON.parse_string(JSON.stringify(
		Cartridges.serialize(s)))
	check("collection round-trips",
		Cartridges.clean(parsed)["owned"] == s["owned"])
	check("garbage clean is empty shelf",
		Cartridges.clean(null)["owned"].is_empty())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
