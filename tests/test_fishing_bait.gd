extends SceneTree
## Fishing bait system pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_fishing_bait.gd

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")
const Bait := preload("res://game/fishing_bait.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_single_source()
	_test_attraction()
	_test_odds()
	_test_stock_and_rows()
	_test_serialize_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_single_source() -> void:
	check("bait kinds tier order bread worm grub lure",
		Bait.ORDER == ["bread", "worm", "glow_grub", "koi_lure"])
	var delegates := true
	for bait_id in ["worm", "bread", "glow_grub"]:
		var gear_id := str(Bait.BAITS[bait_id]["gear_id"])
		if not Gear.BAITS.has(gear_id):
			delegates = false
		for fish_id in Fishing.ORDER:
			if Bait.attraction(bait_id, fish_id) \
					!= Gear.weight_mult(fish_id, gear_id):
				delegates = false
	check("existing baits delegate attraction to the gear table exactly",
		delegates)
	check("bread is the gear crumb, bite wait included",
		Bait.bite_wait_mult("bread") == Gear.bite_wait_mult("crumb")
		and Bait.bite_wait_mult("worm") == 0.85
		and Bait.bite_wait_mult("koi_lure") == 0.75)
	check("unknown bait and species fall back plainly to no bonus",
		Bait.attraction("ghost_bait", "ember_koi") == 1.0
		and Bait.attraction("koi_lure", "ghost_fish") == 1.0
		and Bait.bite_wait_mult("ghost_bait") == 1.0
		and not Bait.bait_ok("ghost_bait"))

func _test_attraction() -> void:
	check("positive control: koi lure actually raises koi weight vs no bait",
		Bait.attraction("koi_lure", "ember_koi")
			> Bait.attraction("worm", "ember_koi")
		and Bait.effective_weight("koi_lure", "ember_koi", "day", "good")
			> 3.0 * Bait.effective_weight("worm", "ember_koi", "day", "good"))
	check("positive control: wrong bait actually does not help",
		Bait.attraction("bread", "ember_koi") == 1.0
		and Bait.attraction("bread", "catfish") == 1.0
		and Bait.attraction("koi_lure", "chub") < 1.0
		and Bait.attraction("glow_grub", "chub") == 1.0)
	check("bread favours commons, glow grub favours the night fish",
		Bait.attraction("bread", "chub") > 1.0
		and Bait.attraction("glow_grub", "eel") > 1.0
		and Bait.attraction("glow_grub", "ember_koi") > 1.0)
	check("worm tier two lifts every species a little",
		Fishing.ORDER.all(func(fish_id):
			return Bait.attraction("worm", fish_id) >= 1.0)
		and Bait.attraction("worm", "chub") == 1.1)

func _test_odds() -> void:
	var plain: Dictionary = Bait.species_odds("worm", "day", "good")
	var lure: Dictionary = Bait.species_odds("koi_lure", "day", "good")
	check("positive control: koi lure raises koi odds on a real cast",
		float(lure["ember_koi"]) > float(plain["ember_koi"]) * 3.0,
		[plain["ember_koi"], lure["ember_koi"]])
	var total := 0.0
	for fish_id in Fishing.ORDER:
		total += float(lure[fish_id])
	check("species odds sum to one", is_equal_approx(total, 1.0), total)
	var miss: Dictionary = Bait.species_odds("koi_lure", "day", "miss")
	check("miss quality still lands commons only, lure or not",
		float(miss["ember_koi"]) == 0.0
		and float(miss["chub"]) > 0.0)
	check("bite windows still gate odds by phase",
		float(Bait.species_odds("glow_grub", "day",
			"good")["eel"]) == 0.0
		and float(Bait.species_odds("glow_grub", "night",
			"good")["eel"]) > 0.0)

func _test_stock_and_rows() -> void:
	var bait = Bait.new()
	check("fresh stock is empty and consume refuses",
		bait.stock_count("worm") == 0
		and not bait.consume("worm").ok
		and bait.consume("worm").reason == "out_of_bait")
	bait.add("koi_lure", 1)
	var used: Dictionary = bait.consume("koi_lure")
	check("positive control: consuming the last bait actually empties stock",
		used.ok and used.stock == 0 and used.last_one_used
		and bait.stock_count("koi_lure") == 0
		and not bait.consume("koi_lure").ok, used)
	check("unknown bait cannot be stocked or consumed",
		not bait.add("ghost_bait", 5).ok
		and bait.consume("ghost_bait").reason == "unknown_bait")
	bait.add("bread", 3)
	bait.add("worm", 10)
	var rows: Array = bait.shop_rows()
	var ids: Array = []
	for row in rows:
		ids.append(row.id)
	check("shop rows follow bait order with stock and prices",
		ids == Bait.ORDER
		and rows[0].stock == 3 and rows[1].stock == 10
		and rows[1].price > rows[0].price and rows[0].currency == "gold" and rows[3].currency == "embers", rows)
	check("shop rows name what each bait is actually for",
		rows[3].best_for == ["ember_koi"]
		and rows[0].best_for.has("chub")
		and rows[2].best_for.has("eel")
		and rows[1].best_for.has("chub"), rows)

func _test_serialize_clean() -> void:
	var bait = Bait.new()
	bait.add("glow_grub", 4)
	bait.add("koi_lure", 2)
	var restored = Bait.new()
	restored.apply_parsed(bait.serialize())
	check("serialize roundtrips bait stock",
		restored.stock_count("glow_grub") == 4
		and restored.stock_count("koi_lure") == 2)
	var dirty = Bait.new()
	dirty.apply_parsed({"stock": {"worm": 99999, "bread": -3,
		"glow_grub": "many", "ghost_bait": 5, "koi_lure": 2.9}})
	check("clean clamps tampered stock and drops junk",
		dirty.stock_count("worm") == Bait.STOCK_CAP
		and dirty.stock_count("bread") == 0
		and dirty.stock_count("glow_grub") == 0
		and dirty.stock_count("koi_lure") == 2, dirty.serialize())
	var blank = Bait.new()
	blank.apply_parsed("not a dictionary")
	check("non-dictionary save cleans to empty stock",
		blank.stock_count("worm") == 0)
