extends RefCounted
## Farm bag / inventory grid state, pure: no nodes, no meta, no
## scene. The farm scene paints entries() as the backpack grid and
## applies outcomes; this owns counts, capacity/stack rules,
## sort/filter views, and assign-to-hotbar outcomes.
##
## Item ids are the farm_hotbar_state.gd ids where they overlap
## (seed, water, meal, potion) plus the rest of farm stock under
## its meta names: herb (farm_herbs), bait, ember (embers), and
## fish species ids exactly as fishing.gd / meta.fish_stock hold
## them. Shards and plots are not bag items and stay out.
##
## Meta stays source of truth: from_meta_stock() syncs in,
## to_meta_stock() hands the same shape back for the scene to
## write. add() takes only what fits and reports the leftover, so
## a full bag never silently eats an item.

const VERSION := 1
const DEFAULT_CAPACITY_STACKS := 24
## category drives filter views; max_stack drives stack counting;
## assignable items are exactly the farm hotbar ids.
const ITEMS := {
	"seed": {"label": "Seed", "category": "seed", "max_stack": 99, "assignable": true},
	"water": {"label": "Water", "category": "tool", "max_stack": 1, "assignable": true},
	"meal": {"label": "Meal", "category": "food", "max_stack": 20, "assignable": true},
	"potion": {"label": "Potion", "category": "potion", "max_stack": 20, "assignable": true},
	"herb": {"label": "Herb", "category": "material", "max_stack": 99, "assignable": false},
	"bait": {"label": "Bait", "category": "bait", "max_stack": 99, "assignable": false},
	"ember": {"label": "Ember", "category": "material", "max_stack": 99, "assignable": false},
	"minnow": {"label": "Minnow", "category": "fish", "max_stack": 20, "assignable": false},
	"perch": {"label": "Perch", "category": "fish", "max_stack": 20, "assignable": false},
	"carp": {"label": "Carp", "category": "fish", "max_stack": 20, "assignable": false},
	"eel": {"label": "Eel", "category": "fish", "max_stack": 20, "assignable": false},
	"catfish": {"label": "Catfish", "category": "fish", "max_stack": 20, "assignable": false},
	"ember_koi": {"label": "Ember Koi", "category": "fish", "max_stack": 20, "assignable": false},
}
## Fixed catalog order. Views sort from here, never from dict
## iteration luck.
const ORDER := ["seed", "water", "meal", "potion", "herb", "bait",
	"ember", "minnow", "perch", "carp", "eel", "catfish", "ember_koi"]
const FISH_IDS := ["minnow", "perch", "carp", "eel", "catfish", "ember_koi"]

var capacity_stacks := DEFAULT_CAPACITY_STACKS  # 0 = unlimited
var counts := {}  # item id -> int

func _init() -> void:
	for id in ORDER:
		counts[id] = 0
	counts["water"] = 1  # the watering tool is owned, not stocked

static func is_known(item_id: String) -> bool:
	return ITEMS.has(item_id)

static func label(item_id: String) -> String:
	return str(ITEMS.get(item_id, {}).get("label", item_id))

func count(item_id: String) -> int:
	return int(counts.get(item_id, 0))

func stacks_for(item_id: String, amount: int) -> int:
	if amount <= 0:
		return 0
	return ceili(float(amount) / int(ITEMS[item_id]["max_stack"]))

func stacks_used() -> int:
	var used := 0
	for id in ORDER:
		if id != "water":  # tools ride free, they are not stock
			used += stacks_for(id, count(id))
	return used

## -1 means unlimited.
func space_left_stacks() -> int:
	if capacity_stacks <= 0:
		return -1
	return maxi(0, capacity_stacks - stacks_used())

func total_items() -> int:
	var total := 0
	for id in ORDER:
		if id != "water":
			total += count(id)
	return total

## How many of item_id fit right now under capacity/stack rules.
func fits(item_id: String, amount: int) -> int:
	if not ITEMS.has(item_id) or amount <= 0:
		return 0
	if item_id == "water" or capacity_stacks <= 0:
		return amount
	var max_stack := int(ITEMS[item_id]["max_stack"])
	var have := count(item_id)
	var free_stacks := capacity_stacks - stacks_used() + stacks_for(item_id, have)
	return clampi(free_stacks * max_stack - have, 0, amount)

func can_add(item_id: String, amount: int = 1) -> bool:
	return fits(item_id, amount) >= amount and amount > 0

## Add what fits, report the rest. Never silently eats an item.
func add(item_id: String, amount: int) -> Dictionary:
	if not ITEMS.has(item_id):
		return {"ok": false, "item": item_id, "added": 0, "leftover": maxi(0, amount),
			"reason": "unknown_item", "feedback": "Unknown item: %s" % item_id}
	if amount <= 0:
		return {"ok": false, "item": item_id, "added": 0, "leftover": 0,
			"reason": "bad_amount", "feedback": "Nothing to add."}
	var added := fits(item_id, amount)
	if item_id == "water":
		added = 0  # already owned; tools do not stack up
	counts[item_id] = count(item_id) + added
	var leftover := amount - added if item_id != "water" else 0
	return {"ok": leftover == 0, "item": item_id, "added": added,
		"leftover": leftover, "count_after": count(item_id),
		"reason": "" if leftover == 0 else "bag_full",
		"feedback": ("Bag full: %d %s did not fit." % [leftover, label(item_id)])
			if leftover > 0 else "+%d %s" % [added, label(item_id)]}

## Remove exactly amount or nothing.
func remove(item_id: String, amount: int) -> Dictionary:
	if not ITEMS.has(item_id):
		return {"ok": false, "item": item_id, "removed": 0,
			"reason": "unknown_item", "feedback": "Unknown item: %s" % item_id}
	if amount <= 0 or count(item_id) < amount:
		return {"ok": false, "item": item_id, "removed": 0,
			"count_after": count(item_id), "reason": "not_enough",
			"feedback": "Not enough %s: have %d." % [label(item_id), count(item_id)]}
	counts[item_id] = count(item_id) - amount
	return {"ok": true, "item": item_id, "removed": amount,
		"count_after": count(item_id), "reason": "",
		"feedback": "-%d %s" % [amount, label(item_id)]}

## Grid view for the backpack panel. sort: catalog, name,
## count_desc, count_asc. category filters one category, query
## matches label or id, include_empty shows zero-count cells
## (water, the owned tool, always shows).
func entries(sort: String = "catalog", category: String = "",
		include_empty: bool = false, query: String = "") -> Array:
	var out: Array = []
	for id in ORDER:
		var spec: Dictionary = ITEMS[id]
		if category != "" and str(spec["category"]) != category:
			continue
		if query != "" and not (str(spec["label"]).to_lower().contains(query.to_lower())
				or id.contains(query.to_lower())):
			continue
		if count(id) <= 0 and not include_empty and id != "water":
			continue
		out.append({
			"id": id, "label": spec["label"], "category": spec["category"],
			"count": count(id), "max_stack": spec["max_stack"],
			"stacks": stacks_for(id, count(id)),
			"assignable": spec["assignable"],
			"catalog_index": ORDER.find(id),
		})
	match sort:
		"name":
			out.sort_custom(_by_name)
		"count_desc":
			out.sort_custom(_by_count_desc)
		"count_asc":
			out.sort_custom(_by_count_asc)
	return out

static func _by_name(a: Dictionary, b: Dictionary) -> bool:
	if a["label"] != b["label"]:
		return str(a["label"]) < str(b["label"])
	return int(a["catalog_index"]) < int(b["catalog_index"])

static func _by_count_desc(a: Dictionary, b: Dictionary) -> bool:
	if a["count"] != b["count"]:
		return int(a["count"]) > int(b["count"])
	return int(a["catalog_index"]) < int(b["catalog_index"])

static func _by_count_asc(a: Dictionary, b: Dictionary) -> bool:
	if a["count"] != b["count"]:
		return int(a["count"]) < int(b["count"])
	return int(a["catalog_index"]) < int(b["catalog_index"])

## Bag tap -> hotbar outcome, compatible with farm_hotbar_state:
## the scene feeds outcome.item and outcome.slot into
## bar.assign(slot, item) or bar.assign_selected(item) when slot
## is -1. Only hotbar ids assign; stock items explain themselves.
## A zero-count consumable still assigns (the slot lights back up
## on refill), with feedback saying it is empty.
func assign_to_hotbar(item_id: String, slot: int = -1) -> Dictionary:
	if slot < -1 or slot > 2:
		return {"ok": false, "action": "", "item": item_id, "slot": slot,
			"reason": "bad_slot", "feedback": "No such hotbar slot."}
	if not ITEMS.has(item_id):
		return {"ok": false, "action": "", "item": item_id, "slot": slot,
			"reason": "unknown_item", "feedback": "Unknown item: %s" % item_id}
	if not bool(ITEMS[item_id]["assignable"]):
		return {"ok": false, "action": "", "item": item_id, "slot": slot,
			"reason": "not_assignable",
			"feedback": "%s stays in the bag. Seed, water, meal, and potion go on the bar." % label(item_id)}
	var feedback := "%s on the hotbar." % label(item_id)
	if item_id != "water" and count(item_id) <= 0:
		feedback = "%s on the hotbar, but the bag is out. It lights up on refill." % label(item_id)
	return {"ok": true, "action": "assign_hotbar", "item": item_id,
		"slot": slot, "reason": "", "feedback": feedback}

## Sync in from meta field names. Missing fields keep current
## counts; fish_stock maps species id -> count.
func from_meta_stock(stock: Dictionary) -> void:
	var mapping := {"seeds": "seed", "farm_herbs": "herb", "bait": "bait",
		"meals": "meal", "potions": "potion", "embers": "ember"}
	for field in mapping:
		if stock.has(field):
			counts[mapping[field]] = maxi(0, int(stock[field]))
	var fish: Variant = stock.get("fish_stock", null)
	if fish is Dictionary:
		for id in FISH_IDS:
			if fish.has(id):
				counts[id] = maxi(0, int(fish[id]))

## The same meta shape back out, for the scene to write.
func to_meta_stock() -> Dictionary:
	var fish := {}
	for id in FISH_IDS:
		if count(id) > 0:
			fish[id] = count(id)
	return {"seeds": count("seed"), "farm_herbs": count("herb"),
		"bait": count("bait"), "meals": count("meal"),
		"potions": count("potion"), "embers": count("ember"),
		"fish_stock": fish}

func to_dict() -> Dictionary:
	return {"version": VERSION, "capacity_stacks": capacity_stacks,
		"counts": counts.duplicate()}

## Load a saved dict, sanitizing: unknown ids drop, counts clamp
## non-negative, capacity clamps sane, water stays owned. Stock
## over capacity is kept, never destroyed on load; add() reports
## leftover until it is back under.
func from_dict(data: Variant) -> void:
	capacity_stacks = DEFAULT_CAPACITY_STACKS
	for id in ORDER:
		counts[id] = 0
	counts["water"] = 1
	if not (data is Dictionary):
		return
	capacity_stacks = clampi(int(data.get("capacity_stacks", DEFAULT_CAPACITY_STACKS)), 0, 999)
	var raw: Variant = data.get("counts", {})
	if raw is Dictionary:
		for id in ORDER:
			if id != "water" and raw.has(id):
				counts[id] = maxi(0, int(raw[id]))
