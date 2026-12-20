extends RefCounted
const SaveClean := preload("res://addons/save_clean/save_clean.gd")
## Fish market sell values, caller-applies style. No nodes, no
## clock, no meta. Quotes are pure; the caller removes fish from
## stock and adds embers only after a quote says ok, then confirms
## here so lifetime sale records stay honest.
##
## Currency law: fish sell for Embers, never Soul Shards, so the
## pond cannot buy classes and matches stay the shard engine.
## Ember Koi never sells at any tier. It is a trophy that already
## paid embers when caught; there is no koi price to misclick.
##
## Prices are derived, not restated: meal value from fish_log.gd
## and rarity from fishing.gd, so the tables cannot drift. Pinned
## in tests/test_fish_market.gd.

const Fishing := preload("res://game/fishing.gd")
const FishLog := preload("res://game/fish_log.gd")

const VERSION := 1
const EMBERS_PER_MEAL_VALUE := 2
const EMBERS_PER_RARITY := 2
const FEATURED_MULT := 2 ## daily featured species pays double

var sold_counts := {} ## species id -> lifetime sold
var embers_earned_total := 0
var sales_total := 0

## Sellable species in pond order: everything fish_log converts.
static func sellable_species() -> Array:
	var out: Array = []
	for fish_id in Fishing.ORDER + ["nightmare_pike", "gloom_sturgeon"]:
		if FishLog.meal_value(fish_id) > 0:
			out.append(fish_id)
	return out

static func sellable(fish_id: String) -> bool:
	return fish_id != "ember_koi" and FishLog.meal_value(fish_id) > 0

## Derived price: meal value and rarity, both single-sourced.
## Minnow/perch 2, carp/eel 6, catfish 10. Koi and unknown are 0.
static func sell_price(fish_id: String) -> int:
	if not sellable(fish_id):
		return 0
	var rarity := int(Fishing.FISH[fish_id]["rarity"]) if Fishing.FISH.has(fish_id) else 2
	return FishLog.meal_value(fish_id) * EMBERS_PER_MEAL_VALUE \
		+ rarity * EMBERS_PER_RARITY

## Daily featured species, seeded by day number the caller passes
## (unix days work). Same day, same species, on every device.
## Koi is never featured because koi never sells.
static func featured_species(day_number: int) -> String:
	var species := sellable_species()
	var rng := RandomNumberGenerator.new()
	rng.seed = day_number * 7919 + 104729
	return str(species[rng.randi_range(0, species.size() - 1)])

static func unit_price(fish_id: String, day_number: int = -1) -> int:
	var price := sell_price(fish_id)
	if price > 0 and day_number >= 0 \
			and featured_species(day_number) == fish_id:
		price *= FEATURED_MULT
	return price

## Quote selling some or all of a stock dictionary. Pure: input is
## not mutated. Koi and unknown ids stay in remaining_stock.
## shards_gained is always 0 and said out loud.
func quote_sell(stock: Dictionary, day_number: int = -1) -> Dictionary:
	var lines: Array = []
	var sold := {}
	var remaining := {}
	var total := 0
	for fish_id in stock:
		var n := _clean_count(stock[fish_id])
		if n <= 0:
			continue
		if not sellable(str(fish_id)):
			remaining[str(fish_id)] = n
			continue
		var unit := unit_price(str(fish_id), day_number)
		sold[str(fish_id)] = n
		total += unit * n
		lines.append({"fish_id": str(fish_id), "count": n,
			"unit_price": unit, "subtotal": unit * n,
			"featured": day_number >= 0
				and featured_species(day_number) == str(fish_id)})
	return {"ok": total > 0, "day_number": day_number,
		"featured_species": featured_species(day_number)
			if day_number >= 0 else "",
		"lines": lines, "sold": sold, "remaining_stock": remaining,
		"embers_gained": total, "shards_gained": 0}

## Quote one species, capped at stock. Koi refuses by name.
func quote_sell_one(stock: Dictionary, fish_id: String, count: int = 1,
		day_number: int = -1) -> Dictionary:
	if fish_id == "ember_koi":
		return {"ok": false, "reason": "koi_never_sells",
			"fish_id": fish_id, "embers_gained": 0, "shards_gained": 0}
	if not sellable(fish_id):
		return {"ok": false, "reason": "unknown_species",
			"fish_id": fish_id, "embers_gained": 0, "shards_gained": 0}
	var n := mini(maxi(count, 0), _clean_count(stock.get(fish_id, 0)))
	if n <= 0:
		return {"ok": false, "reason": "no_fish", "fish_id": fish_id,
			"embers_gained": 0, "shards_gained": 0}
	var unit := unit_price(fish_id, day_number)
	return {"ok": true, "reason": "", "day_number": day_number,
		"fish_id": fish_id, "sold": {fish_id: n},
		"unit_price": unit, "embers_gained": unit * n,
		"shards_gained": 0,
		"featured": day_number >= 0
			and featured_species(day_number) == fish_id}

## Record a sale the caller has already applied to stock and
## embers. Recomputes the total from the sold lines, so a forged
## quote with a koi line or an inflated total records nothing.
func confirm_sell(quote: Dictionary) -> Dictionary:
	if not bool(quote.get("ok", false)):
		return {"ok": false, "reason": "quote_not_ok"}
	var sold: Variant = quote.get("sold", {})
	if not sold is Dictionary or sold.is_empty():
		return {"ok": false, "reason": "quote_not_ok"}
	var day_number := int(quote.get("day_number", -1))
	var total := 0
	for fish_id in sold:
		if not sellable(str(fish_id)):
			return {"ok": false, "reason": "koi_never_sells"
				if str(fish_id) == "ember_koi" else "unknown_species"}
		total += unit_price(str(fish_id), day_number) \
			* _clean_count(sold[fish_id])
	if total <= 0 or total != int(quote.get("embers_gained", -1)):
		return {"ok": false, "reason": "quote_mismatch"}
	for fish_id in sold:
		sold_counts[str(fish_id)] = int(sold_counts.get(str(fish_id), 0)) \
			+ _clean_count(sold[fish_id])
	embers_earned_total += total
	sales_total += 1
	return {"ok": true, "reason": "", "embers_gained": total,
		"shards_gained": 0, "embers_earned_total": embers_earned_total}

func sold_count(fish_id: String) -> int:
	return int(sold_counts.get(fish_id, 0))

## Market rows for UI, pond order, koi shown as trophy.
func market_rows(stock: Dictionary, day_number: int = -1) -> Array:
	var out: Array = []
	for fish_id in Fishing.ORDER:
		var featured: bool = day_number >= 0 \
			and featured_species(day_number) == fish_id
		out.append({"id": fish_id,
			"title": str(Fishing.FISH[fish_id]["title"]),
			"sellable": sellable(fish_id),
			"reason": "" if sellable(fish_id) else "koi_never_sells",
			"unit_price": unit_price(fish_id, day_number),
			"base_price": sell_price(fish_id),
			"featured": featured,
			"stock": _clean_count(stock.get(fish_id, 0)),
			"sold_total": sold_count(fish_id)})
	return out

## --- Serialize / clean seam for meta later ---

func serialize() -> Dictionary:
	return {"version": VERSION, "sold_counts": sold_counts.duplicate(),
		"embers_earned_total": embers_earned_total,
		"sales_total": sales_total}

func apply_parsed(raw: Variant) -> void:
	sold_counts = {}
	embers_earned_total = 0
	sales_total = 0
	if not raw is Dictionary:
		return
	var raw_sold: Variant = raw.get("sold_counts", {})
	if raw_sold is Dictionary:
		for fish_id in sellable_species():
			var n := _clean_count(raw_sold.get(fish_id, 0))
			if n > 0:
				sold_counts[fish_id] = n
	embers_earned_total = _clean_count(raw.get("embers_earned_total", 0))
	sales_total = _clean_count(raw.get("sales_total", 0))

static func _clean_count(raw: Variant) -> int:
	return SaveClean.clamped_int(raw, 0, 999999)
