extends SceneTree
## Round 109: Claude four fixes. Gift field first
## legendary (PC stays in house), visits once per real
## day UTC, neutral trade free, release hiding stands.
const RivalFarms := preload("res://game/rival_farms.gd")
const EndlessGifts := preload("res://game/endless_gifts.gd")
const ReleaseGate := preload(
	"res://addons/release_gate/release_gate.gd")
var failures := 0
var passes := 0
func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)
func _init() -> void:
	check(EndlessGifts.LEGENDARY_ORDER[0] == "gift_field",
		"gift field first legendary")
	check(not ("home_pc" in EndlessGifts.LEGENDARY_ORDER),
		"home pc not a legendary gift")
	check(EndlessGifts.LEGENDARY_ORDER[-2] == "radio"
		and EndlessGifts.LEGENDARY_ORDER[-1] == "victrola",
		"radio victrola close the ladder")
	# Real day: UTC midnight boundary.
	check(RivalFarms.visit_day(86400 * 20000 + 86399)
		== 20000, "visit day before midnight")
	check(RivalFarms.visit_day(86400 * 20001) == 20001,
		"visit day rolls at midnight utc")
	# Neutral trade free at zero gold.
	var state := {"Mara": {"disposition": "neutral",
		"interact_day": 0, "herbs": 40, "crops": 40,
		"seeds_stock": 0, "stock_gold": 400,
		"shards_banked": 0, "meals": 0, "potions": 0,
		"fish_stock": {}}}
	var preview := RivalFarms.interact_preview(
		state, "Mara", 20000, 0)
	check(bool(preview.get("ok", false))
		and int(preview.get("cost", -1)) == 0,
		"neutral trade free")
	var done := RivalFarms.interact(state, "Mara", 20000, 0)
	check(bool(done.get("ok", false))
		and int(state["Mara"]["interact_day"]) == 20000,
		"visit stamps real day")
	var again := RivalFarms.interact_preview(
		state, "Mara", 20000, 9999)
	check(not bool(again.get("ok", true)),
		"second visit same real day refused")
	var tomorrow := RivalFarms.interact_preview(
		state, "Mara", 20001, 0)
	check(bool(tomorrow.get("ok", false)),
		"next real day visit open")
	# Existing save: farm-day stamp is tiny vs real day,
	# so the rival is visitable right away.
	state["Mara"]["interact_day"] = 37
	check(bool(RivalFarms.interact_preview(
		state, "Mara", 20000, 0).get("ok", false)),
		"old save visitable at once")
	check(not ReleaseGate.BILLING_WIRED
		and not ReleaseGate.ADS_WIRED,
		"cash ads unwired hidden in release")
	print("passes: ", passes)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
