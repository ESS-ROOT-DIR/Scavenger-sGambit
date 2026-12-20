extends SceneTree
## Fishing shop and bait-crafting pins, positive controls included.
## Separate from test_scaffold.gd on purpose: schema owns that file.
## Run: godot --headless --fixed-fps 60 -s tests/test_fishing_shop.gd

const Gear := preload("res://game/fishing_gear.gd")
const Session := preload("res://game/fishing_session.gd")
const Shop := preload("res://game/fishing_shop.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	_test_purchase()
	_test_equip_and_spend()
	_test_crafting()
	_test_rows()
	_test_serialize_clean()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)

func _test_purchase() -> void:
	var shop = Shop.new()
	check("fresh shop twig equipped, bag empty period",
		shop.owns_rod("twig") and shop.equipped_rod == "twig"
		and shop.equipped_bait == "worm" and shop.bait_count("worm") == 0)
	var verdict: Dictionary = shop.purchase_verdict("reed", 1050, false)
	check("positive control: reed verdict ok at 1050 gold, 50 left",
		verdict.ok and verdict.cost_gold == 1000
		and verdict.gold_after == 50, verdict)
	check("verdict alone buys nothing",
		not shop.owns_rod("reed") and shop.equipped_rod == "twig")
	var bought: Dictionary = shop.confirm_purchase("reed")
	check("positive control: confirm records and equips the reed",
		bought.ok and shop.owns_rod("reed")
		and shop.equipped_rod == "reed", bought)
	check("double confirm is refused harmlessly",
		not shop.confirm_purchase("reed").ok
		and shop.owned_rods.count("reed") == 1)
	check("verdict matches gear can_buy_rod exactly",
		shop.purchase_verdict("ironwood", 999, false).reason
			== Gear.can_buy_rod("ironwood", 999, false,
				shop.owned_rods).reason
		and shop.purchase_verdict("ironwood", 999, false).reason
			== "needs_furnace")
	check("short gold verdict spends nothing",
		not shop.purchase_verdict("ironwood", 10, true).ok
		and shop.purchase_verdict("ironwood", 10, true).gold_after == 10)
	check("unknown rod cannot be confirmed",
		not shop.confirm_purchase("starfall").ok
		and not shop.owns_rod("starfall"))

func _test_equip_and_spend() -> void:
	var shop = Shop.new()
	check("equipping an unowned rod is refused",
		not shop.equip_rod("ironwood").ok
		and shop.equipped_rod == "twig")
	shop.confirm_purchase("reed")
	shop.add_bait("worm", 10)
	check("positive control: owned rods equip both ways",
		shop.equip_rod("twig").ok and shop.equipped_rod == "twig"
		and shop.equip_rod("reed").ok and shop.equipped_rod == "reed")
	check("unknown bait cannot be equipped",
		not shop.equip_bait("caviar").ok and shop.equipped_bait == "worm")
	var loadout: Dictionary = shop.cast_loadout()
	check("cast loadout hands the session rod, bait, and stock",
		loadout.rod_id == "reed" and loadout.bait_id == "worm"
		and loadout.bait_available == 10 and loadout.can_cast, loadout)
	var spent: Dictionary = shop.spend_bait()
	check("positive control: spending bait decrements stock",
		spent.ok and spent.remaining == 9
		and shop.bait_count("worm") == 9, spent)
	shop.bait_stock = {"glow_grub": 1}
	shop.equip_bait("glow_grub")
	check("last bait spends cleanly to zero",
		shop.spend_bait().ok and shop.bait_count("glow_grub") == 0
		and not shop.cast_loadout().can_cast)
	check("spending at zero refuses, stock never negative",
		not shop.spend_bait().ok and shop.bait_count("glow_grub") == 0)
	check("add_bait restocks known bait only",
		shop.add_bait("crumb", 3).ok and shop.bait_count("crumb") == 3
		and not shop.add_bait("caviar", 3).ok)

func _test_crafting() -> void:
	var shop = Shop.new()
	var crumb: Dictionary = shop.quote_crumb(5, 2)
	check("positive control: crumb quote uses session numbers",
		crumb.ok and crumb.batches == 2
		and crumb.herbs_spent == 2 * Session.HERBS_PER_BAIT_BATCH
		and crumb.bait_gained == 2 * Session.BAIT_PER_BATCH, crumb)
	check("crumb quote caps batches at affordable herbs",
		shop.quote_crumb(3, 9).batches == 1
		and shop.quote_crumb(3, 9).herbs_spent
			== Session.HERBS_PER_BAIT_BATCH)
	check("no herbs, no crumb quote",
		not shop.quote_crumb(1).ok
		and shop.quote_crumb(1).bait_gained == 0)
	var grub: Dictionary = shop.quote_glow_grub(3, 2)
	check("positive control: glow grub quote uses gear numbers",
		grub.ok and grub.batches == 2
		and grub.eels_spent == 2 * Gear.EELS_PER_GRUB_BATCH
		and grub.bait_gained == 2 * Gear.GRUBS_PER_BATCH, grub)
	check("no eel, no glow grub quote",
		not shop.quote_glow_grub(0).ok)
	var worms: Dictionary = shop.quote_harvest_worms(4)
	check("harvest worms use the session yield",
		worms.ok and worms.bait_gained == 4 * Session.harvest_bait(),
		worms)
	check("quote alone adds no stock",
		shop.bait_count("crumb") == 0 and shop.bait_count("glow_grub") == 0)
	check("positive control: applying a paid quote stocks the bait",
		shop.apply_quote(crumb).ok and shop.bait_count("crumb") == 6
		and shop.apply_quote(grub).ok
		and shop.bait_count("glow_grub") == 4)
	check("applying a failed quote stocks nothing",
		not shop.apply_quote(shop.quote_crumb(0)).ok
		and shop.bait_count("crumb") == 6)

func _test_rows() -> void:
	var shop = Shop.new()
	shop.add_bait("worm", 10)
	var rows: Array = shop.rod_rows(5000, false)
	var ids: Array = []
	for row in rows:
		ids.append(row.id)
	check("rod rows follow gear order with live verdicts",
		ids == Gear.ROD_ORDER and rows[0].owned and rows[0].equipped
		and rows[1].can_buy and not rows[2].can_buy
		and rows[2].reason == "needs_furnace", rows)
	var bait_rows: Array = shop.bait_rows()
	var bait_ids: Array = []
	for row in bait_rows:
		bait_ids.append(row.id)
	check("bait rows follow gear order with stock",
		bait_ids == Gear.BAIT_ORDER and bait_rows[0].stock == 10
		and bait_rows[0].equipped, bait_rows)

func _test_serialize_clean() -> void:
	var shop = Shop.new()
	shop.confirm_purchase("reed")
	shop.add_bait("worm", 10)
	shop.add_bait("glow_grub", 2)
	shop.equip_bait("glow_grub")
	shop.spend_bait("worm")
	var restored = Shop.new()
	restored.apply_parsed(shop.serialize())
	check("serialize roundtrips ownership, equip, and stock",
		restored.owns_rod("reed") and restored.equipped_rod == "reed"
		and restored.equipped_bait == "glow_grub"
		and restored.bait_count("worm") == 9
		and restored.bait_count("glow_grub") == 2, shop.serialize())
	var dirty = Shop.new()
	dirty.apply_parsed({"owned_rods": ["ironwood", "starfall"],
		"equipped_rod": "starfall", "equipped_bait": "caviar",
		"bait_stock": {"worm": 3.9, "crumb": -2, "caviar": 7}})
	check("clean drops unknown gear and always keeps the twig",
		dirty.owns_rod("twig") and dirty.owns_rod("ironwood")
		and not dirty.owns_rod("starfall")
		and dirty.bait_count("worm") == 3
		and dirty.bait_count("crumb") == 0, dirty.serialize())
	check("clean equips best owned rod and falls back to worm bait",
		dirty.equipped_rod == "ironwood"
		and dirty.equipped_bait == "worm", dirty.serialize())
	var blank = Shop.new()
	blank.apply_parsed("not a dictionary")
	check("non-dictionary save cleans to empty bag shop",
		blank.owns_rod("twig") and blank.equipped_rod == "twig"
		and blank.bait_count("worm") == Shop.STARTER_WORMS)
	var legacy = Shop.new()
	legacy.bait_stock = {}
	check("legacy untyped bait seeds as worms once",
		legacy.seed_legacy_bait(7) and legacy.bait_count("worm") == 7
		and not legacy.seed_legacy_bait(99)
		and legacy.bait_count("worm") == 7)
