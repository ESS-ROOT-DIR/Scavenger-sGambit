extends RefCounted
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
## Fishing shop and bait-crafting state, caller-applies style. No
## nodes, no clock, no meta. This module owns rod ownership, equip
## selection, and bait stock; the caller owns gold, herbs, eels,
## and saving, and spends them only after a verdict here says ok.
##
## Every number is single-sourced: rod costs and gates from
## fishing_gear.gd can_buy_rod, crumb and harvest yields from
## fishing_session.gd, glow grub yield from fishing_gear.gd. This
## file adds state and verdicts, never new prices. Pinned in
## tests/test_fishing_shop.gd.

const Gear := preload("res://game/fishing_gear.gd")
const Session := preload("res://game/fishing_session.gd")

const VERSION := 1
const STARTER_WORMS := 0 ## new game bag empty, period (Micheal 2026-12-20)

var owned_rods: Array = ["twig"]
var equipped_rod := "twig"
var equipped_bait := "worm"
var bait_stock := {}

## --- Rod purchase: verdict first, caller spends, then confirm ---

func purchase_verdict(rod_id: String, gold: int,
		furnace_built: bool, premium: int = 999999999) -> Dictionary:
	var verdict: Dictionary = Gear.can_buy_rod(rod_id, gold,
		furnace_built, owned_rods, premium)
	verdict["rod_id"] = rod_id
	verdict["gold_after"] = gold - int(verdict["cost_gold"]) \
		if verdict["ok"] else gold
	verdict["premium_after"] = premium - int(verdict["cost_premium"]) \
		if verdict["ok"] else premium
	return verdict

## Record a purchase the caller has already paid for. Equips the new
## rod, because buying a rod and not holding it is a trap. Refuses
## unknown or already-owned rods so a double confirm is harmless.
func confirm_purchase(rod_id: String) -> Dictionary:
	if not Gear.rod_ok(rod_id):
		return {"ok": false, "reason": "unknown_rod", "rod_id": rod_id}
	if rod_id in owned_rods:
		return {"ok": false, "reason": "owned", "rod_id": rod_id}
	owned_rods.append(rod_id)
	equipped_rod = rod_id
	return {"ok": true, "reason": "", "rod_id": rod_id,
		"equipped_rod": equipped_rod}

func owns_rod(rod_id: String) -> bool:
	return rod_id in owned_rods

## --- Equip selection ---

func equip_rod(rod_id: String) -> Dictionary:
	if not Gear.rod_ok(rod_id):
		return {"ok": false, "reason": "unknown_rod"}
	if not owns_rod(rod_id):
		return {"ok": false, "reason": "not_owned"}
	equipped_rod = rod_id
	return {"ok": true, "reason": "", "equipped_rod": equipped_rod}

## Bait can be selected at zero stock; the cast gate is cast_loadout
## plus the session's own bait check, not the selection.
func equip_bait(bait_id: String) -> Dictionary:
	if not Gear.bait_ok(bait_id):
		return {"ok": false, "reason": "unknown_bait"}
	equipped_bait = bait_id
	return {"ok": true, "reason": "", "equipped_bait": equipped_bait,
		"bait_available": bait_count(bait_id)}

func bait_count(bait_id: String) -> int:
	return int(bait_stock.get(bait_id, 0))

## What the pond hands fishing_session.start_cast.
func cast_loadout() -> Dictionary:
	return {"rod_id": equipped_rod, "bait_id": equipped_bait,
		"bait_available": bait_count(equipped_bait),
		"can_cast": bait_count(equipped_bait) > 0}

## Spend one bait after the session reports bait_spent. Refuses at
## zero so stock can never go negative through a double report.
func spend_bait(bait_id: String = "") -> Dictionary:
	var id := equipped_bait if bait_id == "" else bait_id
	if not Gear.bait_ok(id):
		return {"ok": false, "reason": "unknown_bait", "bait_id": id}
	if bait_count(id) <= 0:
		return {"ok": false, "reason": "no_bait", "bait_id": id,
			"remaining": 0}
	bait_stock[id] = bait_count(id) - 1
	if int(bait_stock[id]) == 0:
		bait_stock.erase(id)
	return {"ok": true, "reason": "", "bait_id": id,
		"remaining": bait_count(id)}

func add_bait(bait_id: String, amount: int) -> Dictionary:
	if not Gear.bait_ok(bait_id) or amount <= 0:
		return {"ok": false, "reason": "unknown_bait", "bait_id": bait_id}
	bait_stock[bait_id] = bait_count(bait_id) + amount
	return {"ok": true, "reason": "", "bait_id": bait_id,
		"stock": bait_count(bait_id)}

## --- Crafting quotes: caller spends ingredients, then add_bait ---

## Crumb from herbs, numbers from fishing_session.craft_bait.
func quote_crumb(herbs_available: int, batches: int = 1) -> Dictionary:
	var per_batch: Dictionary = Session.craft_bait(
		Session.HERBS_PER_BAIT_BATCH)
	var wanted := maxi(batches, 0)
	var affordable := herbs_available / Session.HERBS_PER_BAIT_BATCH
	var made := mini(wanted, affordable)
	return {"ok": made > 0, "bait_id": "crumb", "batches": made,
		"herbs_spent": made * int(per_batch["herbs_spent"]),
		"bait_gained": made * int(per_batch["bait_gained"])}

## Glow grub from eels, numbers from fishing_gear.craft_glow_grub.
func quote_glow_grub(eels_available: int, batches: int = 1) -> Dictionary:
	var per_batch: Dictionary = Gear.craft_glow_grub(
		Gear.EELS_PER_GRUB_BATCH)
	var wanted := maxi(batches, 0)
	var affordable := eels_available / Gear.EELS_PER_GRUB_BATCH
	var made := mini(wanted, affordable)
	return {"ok": made > 0, "bait_id": "glow_grub", "batches": made,
		"eels_spent": made * int(per_batch["eels_spent"]),
		"bait_gained": made * int(per_batch["bait_gained"])}

## Worms dug while harvesting plots, yield from fishing_session.
func quote_harvest_worms(plots_harvested: int) -> Dictionary:
	var gained := maxi(plots_harvested, 0) * Session.harvest_bait()
	return {"ok": gained > 0, "bait_id": "worm", "bait_gained": gained}

## Apply a quote the caller has paid ingredients for.
func apply_quote(quote: Dictionary) -> Dictionary:
	if not bool(quote.get("ok", false)):
		return {"ok": false, "reason": "quote_not_ok"}
	return add_bait(str(quote.get("bait_id", "")),
		int(quote.get("bait_gained", 0)))

## --- Shop rows for UI, gear order, verdicts included ---

func rod_rows(gold: int, furnace_built: bool, premium: int = 999999999) -> Array:
	var out: Array = []
	for rod_id in Gear.ROD_ORDER:
		var verdict := purchase_verdict(rod_id, gold, furnace_built, premium)
		out.append({"id": rod_id,
			"title": str(Gear.RODS[rod_id]["title"]),
			"cost_gold": int(Gear.RODS[rod_id]["cost_gold"]),
			"cost_premium": int(Gear.RODS[rod_id].get("cost_premium", 0)),
			"requires_furnace": bool(Gear.RODS[rod_id]["requires_furnace"]),
			"owned": owns_rod(rod_id),
			"equipped": equipped_rod == rod_id,
			"can_buy": bool(verdict["ok"]),
			"reason": str(verdict["reason"])})
	return out

func bait_rows() -> Array:
	var out: Array = []
	for bait_id in Gear.BAIT_ORDER:
		out.append({"id": bait_id,
			"title": str(Gear.BAITS[bait_id]["title"]),
			"stock": bait_count(bait_id),
			"equipped": equipped_bait == bait_id})
	return out

## --- Serialize / clean seam for meta later ---

func serialize() -> Dictionary:
	return {"version": VERSION, "owned_rods": owned_rods.duplicate(),
		"equipped_rod": equipped_rod, "equipped_bait": equipped_bait,
		"bait_stock": bait_stock.duplicate()}

## Clean a parsed save fragment. Twig is always owned, unknown rods
## and bait drop, equipped rod must be owned (else best owned rod),
## equipped bait must be known (else worm).
func apply_parsed(raw: Variant) -> void:
	owned_rods = ["twig"]
	equipped_rod = "twig"
	equipped_bait = "worm"
	bait_stock = {}
	if not raw is Dictionary:
		bait_stock = {}
		return
	var raw_owned: Variant = raw.get("owned_rods", [])
	if raw_owned is Array:
		for rod_id in Gear.ROD_ORDER:
			if rod_id in raw_owned and rod_id not in owned_rods:
				owned_rods.append(rod_id)
	var raw_stock: Variant = raw.get("bait_stock", {})
	if raw_stock is Dictionary:
		for bait_id in Gear.BAIT_ORDER:
			var n := _clean_count(raw_stock.get(bait_id, 0))
			if n > 0:
				bait_stock[bait_id] = n
	var want_rod := str(raw.get("equipped_rod", "twig"))
	if owns_rod(want_rod):
		equipped_rod = want_rod
	else:
		for rod_id in Gear.ROD_ORDER:
			if owns_rod(rod_id):
				equipped_rod = rod_id
	var want_bait := str(raw.get("equipped_bait", "worm"))
	equipped_bait = want_bait if Gear.bait_ok(want_bait) else "worm"

## Migration floor: meta's legacy untyped bait count becomes worms.
## No-op once any bait stock exists.
func seed_legacy_bait(legacy_count: int) -> bool:
	if not bait_stock.is_empty() or legacy_count <= 0:
		return false
	bait_stock = {"worm": legacy_count}
	return true

static func _clean_count(raw: Variant) -> int:
	return SaveClean.clamped_int(raw, 0, 999999)
