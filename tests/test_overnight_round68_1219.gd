extends SceneTree
## Round sixty-eight (Micheal 2026-12-21 09:00 EST):
## premium hoe, water can, fishing pole gold+premium
## no embers; farm decorations and extra save/profile
## slots as premium catalog sinks.
const Gear := preload("res://game/fishing_gear.gd")
const Selection := preload("res://game/fishing_selection.gd")
const PremiumCatalog := preload("res://addons/premium_catalog/premium_catalog.gd")
## Round166: catalog kit instance, shipped defaults.
var Catalog = PremiumCatalog.new()
const Meta := preload("res://game/meta.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	check("reed gold premium", Gear.RODS["reed"]["cost_gold"] == 1000 and Gear.RODS["reed"]["cost_premium"] == 25)
	check("ironwood gold premium", Gear.RODS["ironwood"]["cost_gold"] == 3000 and Gear.RODS["ironwood"]["cost_premium"] == 75)
	check("rod premium gate", not Gear.can_buy_rod("reed", 5000, true, ["twig"], 24)["ok"])
	check("rod premium positive", Gear.can_buy_rod("reed", 5000, true, ["twig"], 25)["ok"])
	var sel = Selection.new()
	var bought: Dictionary = sel.buy_rod("reed", {"gold": 2000, "gems": 30, "embers": 99}, false)
	check("rod spends gold premium", bought["ok"] and bought["wallet_after"]["gold"] == 1000 and bought["wallet_after"]["gems"] == 5)
	check("rod embers untouched", bought["wallet_after"]["embers"] == 99)
	check("catalog decorations", Catalog.decor_order.size() == 6)
	var decor: Dictionary = Catalog.buy_decoration("stone_lantern", [], 50)
	check("decoration buy", decor["ok"] and decor["gems_after"] == 0 and "stone_lantern" in decor["owned"])
	check("decoration owned refuse", not Catalog.buy_decoration("stone_lantern", decor["owned"], 999)["ok"])
	check("decoration clean unknown", Catalog.clean_decorations(["stone_lantern", "nope"]) == ["stone_lantern"])
	check("profile prices", Catalog.profile_slot_price(0) == 150 and Catalog.profile_slot_price(1) == 250 and Catalog.profile_slot_price(2) == 400 and Catalog.profile_slot_price(3) == -1)
	var slot: Dictionary = Catalog.buy_profile_slot({}, 150)
	check("profile slot buy", slot["ok"] and slot["gems_after"] == 0 and Catalog.profile_capacity(slot["registry"]["extra_slots"]) == 2)
	check("profile paths", Catalog.profile_path(0) == "user://meta.json" and Catalog.profile_path(1) == "user://meta_profile1.json")
	check("registry clamp", Catalog.clean_registry({"extra_slots": 99, "active": 99}) == {"extra_slots": 3, "active": 3})
	var meta = Meta.new()
	meta.apply_parsed({"version": 5, "gems": 123, "premium_decorations": ["koi_statue", "bogus"]})
	check("meta decorations clean", meta.premium_decorations == ["koi_statue"] and meta.gems == 123)
	check("meta decorations serialize", meta.to_dict()["premium_decorations"] == ["koi_statue"])
	meta.wipe(1, false)
	check("decorations survive wipe", meta.premium_decorations == ["koi_statue"])
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 15: await process_frame
	farm.meta.gold = 5000
	farm.meta.gems = 500
	farm.meta.embers = 0
	farm.meta.victories = 1
	farm.meta.can_tier = 0
	farm.meta.hoe_tier = 0
	farm.meta.premium_decorations = ["stone_lantern"]
	farm.meta.shop_unlocked = true # round131 shop toggle staging
	farm._build_premium_decorations()
	farm._show_bag("shop", true)
	for i in 5: await process_frame
	var texts: Array = []
	for node in farm.bag_panel.find_children("*", "Button", true, false):
		texts.append(node.text)
	var joined := "\n".join(texts)
	check("shop can premium no embers", "Watering can (9 slots) — 600 gold + 25 premium" in joined, joined)
	check("shop hoe premium no embers", "Shop hoe (tend 25s) — 1000 gold + 40 premium" in joined)
	check("shop rod premium", "Reed Rod — 1000 gold + 25 premium" in joined or "Buy Reed Rod — 1000 gold + 25 premium" in joined, joined)
	check("shop decorations catalog", "Stone Lantern" in joined and "Vine Gem Gate" in joined)
	check("shop profile slot catalog", "Extra save/profile slot" in joined)
	check("decoration prop stands", farm.find_child("PremiumDecor_stone_lantern", true, false) != null)
	farm.queue_free()
	print("round68: failures: %d" % failures)
	quit(1 if failures else 0)
