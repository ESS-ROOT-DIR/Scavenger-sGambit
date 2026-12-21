extends RefCounted
## Fishing bait system: kinds, per-species attraction, stock
## consume outcomes, shop rows as data. Pure caller-applies module:
## no nodes, no clock, no meta. The pond asks what a bait does,
## consumes through here, and persists serialize() in meta later.
##
## Bait tiers (Micheal round sixty-one 05:08): bread tier
## one, worms two, grubs three, lure four. Order, gold
## prices, and bite-wait ladder all climb that order.
## Existing baits delegate to fishing_gear.gd so attraction
## cannot drift from the cast roll: bread is the gear
## table's crumb under its kitchen name.
## Koi lure is the new kind: it exists for one fish and actively
## puts the commons off. Species and rarity single-sourced from
## fishing.gd, pinned in tests/test_fishing_bait.gd.

const Fishing := preload("res://game/fishing.gd")
const Gear := preload("res://game/fishing_gear.gd")

const VERSION := 1
const STOCK_CAP := 999
const ORDER := ["bread", "worm", "glow_grub", "koi_lure"]

## gear_id maps a bait onto the gear table where one exists.
## Everyday bait costs gold, the soft home currency Micheal earns
## from runs, so he can always buy his way back to fishing. The
## koi lure stays ember-priced: trophy bait for trophy fish.
const BAITS := {
	"bread": {"title": "Bread", "tier": 1, "gear_id": "crumb",
		"currency": "gold", "price": 15,
		"source": "baked from gold wheat or buy"},
	"worm": {"title": "Worm", "tier": 2, "gear_id": "worm",
		"currency": "gold", "price": 40,
		"source": "plot harvests or buy"},
	"glow_grub": {"title": "Glow Grub", "tier": 3,
		"gear_id": "glow_grub", "currency": "gold",
		"price": 150, "source": "crafted from eels or buy"},
	"koi_lure": {"title": "Koi Lure", "tier": 4, "gear_id": "",
		"currency": "embers", "price": 25,
		"bite_wait_mult": 0.75,
		"source": "ember-forged at the furnace"},
}
const KOI_LURE_KOI_MULT := 4.0
const KOI_LURE_COMMON_MULT := 0.5

var stock := {} ## bait id -> count

static func bait_ok(bait_id: String) -> bool:
	return BAITS.has(bait_id)

## Attraction multiplier on a species' pond weight. Unknown bait
## or species falls back plainly to 1.0, never to a bonus. Wrong
## bait does not help: bread does nothing for koi, and a koi lure
## halves the commons it is not meant for.
static func attraction(bait_id: String, fish_id: String) -> float:
	if not BAITS.has(bait_id) or not Fishing.FISH.has(fish_id):
		return 1.0
	if bait_id == "koi_lure":
		if fish_id == "ember_koi":
			return KOI_LURE_KOI_MULT
		if int(Fishing.FISH[fish_id]["rarity"]) == 0:
			return KOI_LURE_COMMON_MULT
		return 1.0
	return Gear.weight_mult(fish_id, str(BAITS[bait_id]["gear_id"]))

static func bite_wait_mult(bait_id: String) -> float:
	if not BAITS.has(bait_id):
		return 1.0
	var gear_id := str(BAITS[bait_id]["gear_id"])
	if gear_id != "":
		return Gear.bite_wait_mult(gear_id)
	return float(BAITS[bait_id].get("bite_wait_mult", 1.0))

## Effective pond weight for a cast, mirroring the gear pick roll:
## bite window, miss quality commons only, perfect cast rarity
## scale, then bait attraction.
static func effective_weight(bait_id: String, fish_id: String,
		phase: String, quality: String) -> float:
	if not Fishing.FISH.has(fish_id) \
			or not Fishing.bite_ok(fish_id, phase):
		return 0.0
	var rarity := int(Fishing.FISH[fish_id]["rarity"])
	if quality == "miss" and rarity > 0:
		return 0.0
	var w := float(Fishing.FISH[fish_id]["pond_weight"])
	if quality == "perfect":
		w *= 1.0 + 0.5 * rarity
	return w * attraction(bait_id, fish_id)

## Chance a cast lands each species, as data for UI odds display.
static func species_odds(bait_id: String, phase: String,
		quality: String) -> Dictionary:
	var weights := {}
	var total := 0.0
	for fish_id in Fishing.ORDER:
		var w := effective_weight(bait_id, fish_id, phase, quality)
		weights[fish_id] = w
		total += w
	var odds := {}
	for fish_id in Fishing.ORDER:
		odds[fish_id] = float(weights[fish_id]) / total \
			if total > 0.0 else 0.0
	return odds

## --- Stock, caller-applies ---

func stock_count(bait_id: String) -> int:
	return int(stock.get(bait_id, 0))

func add(bait_id: String, count: int = 1) -> Dictionary:
	if not BAITS.has(bait_id):
		return {"ok": false, "reason": "unknown_bait",
			"added": 0}
	# Report what actually landed (round twenty-eight):
	# at the cap the drop evaporated while the toast
	# still said "+1 worm".
	var before := stock_count(bait_id)
	stock[bait_id] = mini(before + maxi(count, 0),
		STOCK_CAP)
	return {"ok": true, "bait_id": bait_id,
		"added": stock_count(bait_id) - before,
		"stock": stock_count(bait_id)}

## Consume one bait for a cast. Refuses at zero; stock never goes
## negative. Outcome says what remains so the pond can warn on the
## last bait before it is gone.
func consume(bait_id: String) -> Dictionary:
	if not BAITS.has(bait_id):
		return {"ok": false, "reason": "unknown_bait", "stock": 0}
	if stock_count(bait_id) <= 0:
		return {"ok": false, "reason": "out_of_bait", "stock": 0}
	stock[bait_id] = stock_count(bait_id) - 1
	return {"ok": true, "reason": "", "bait_id": bait_id,
		"stock": stock_count(bait_id),
		"last_one_used": stock_count(bait_id) == 0}

## Shop rows as data, bait order, with the species each bait is
## actually for derived from the attraction table.
func shop_rows() -> Array:
	var out: Array = []
	for bait_id in ORDER:
		var best: Array = []
		var best_mult := 1.0
		for fish_id in Fishing.ORDER:
			var mult := attraction(bait_id, fish_id)
			if mult > best_mult:
				best_mult = mult
				best = [fish_id]
			elif mult == best_mult and mult > 1.0:
				best.append(fish_id)
		out.append({"id": bait_id,
			"tier": int(BAITS[bait_id].get("tier", 0)),
			"title": str(BAITS[bait_id]["title"]),
			"currency": str(BAITS[bait_id]["currency"]),
			"price": int(BAITS[bait_id]["price"]),
			"source": str(BAITS[bait_id]["source"]),
			"stock": stock_count(bait_id),
			"bite_wait_mult": bite_wait_mult(bait_id),
			"best_for": best, "best_mult": best_mult})
	return out

## --- Serialize / clean seam for meta later ---

func serialize() -> Dictionary:
	return {"version": VERSION, "stock": stock.duplicate()}

func apply_parsed(raw: Variant) -> void:
	stock = {}
	if not raw is Dictionary:
		return
	var raw_stock: Variant = raw.get("stock", {})
	if not raw_stock is Dictionary:
		return
	for bait_id in ORDER:
		var n: Variant = raw_stock.get(bait_id, 0)
		if n is int or n is float:
			var clamped := clampi(int(n), 0, STOCK_CAP)
			if clamped > 0:
				stock[bait_id] = clamped
