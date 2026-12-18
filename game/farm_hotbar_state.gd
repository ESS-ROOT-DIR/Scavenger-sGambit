extends RefCounted
## Farm 3-slot hotbar state, pure: no nodes, no meta, no scene.
## The farm scene owns rendering and applying outcomes; this owns
## select / assign / use semantics so they can be pinned headless.
##
## Model: three slots hold item ids ("" = empty), one slot is
## selected, tap selects and never consumes, the Use button calls
## use(context) and applies the returned outcome. Counts are a
## synced view of farm stock: the scene calls set_counts() from
## meta, use() decrements here and reports the consume delta, and
## the scene applies that delta to meta (meta stays source of
## truth) and re-syncs. A slot whose count hits zero stays assigned
## so a harvest or bag refill lights it back up.
##
## Context is data the scene supplies, e.g.
## {"target": "plot", "plot_state": "tilled"} or {"target": "self"}.
## Outcomes are data too: {ok, action, item, slot, consume,
## count_after, reason, feedback}. Failed uses consume nothing and
## always carry feedback, so Use is never a dead button.

const SLOT_COUNT := 3
const VERSION := 1
const DEFAULT_SLOTS := ["seed", "water", "meal"]
## kind drives use semantics: seed plants a plot, tool works a
## plot without consuming, meal/potion are self consumables.
const ITEMS := {
	"seed": {"label": "Seed", "kind": "seed", "consumable": true},
	"water": {"label": "Water", "kind": "tool", "consumable": false},
	"meal": {"label": "Meal", "kind": "meal", "consumable": true},
	"potion": {"label": "Battle Elixir", "kind": "potion", "consumable": true},
}

var slots: Array = DEFAULT_SLOTS.duplicate()
var selected := 0
var counts := {}  # item id -> int, synced from farm stock

func _init() -> void:
	for id in ITEMS:
		counts[id] = 0

static func is_known(item_id: String) -> bool:
	return ITEMS.has(item_id)

static func label(item_id: String) -> String:
	return str(ITEMS.get(item_id, {}).get("label", item_id))

## Sync counts from farm stock (meta seeds/meals/potions...).
## Unknown ids are ignored, negatives clamp to zero, ids missing
## from the dict keep their current count.
func set_counts(stock: Dictionary) -> void:
	for id in stock:
		if ITEMS.has(id):
			counts[id] = maxi(0, int(stock[id]))

func count(item_id: String) -> int:
	return int(counts.get(item_id, 0))

func selected_item() -> String:
	return str(slots[selected])

## What the scene paints for one slot.
func slot_view(index: int) -> Dictionary:
	if index < 0 or index >= SLOT_COUNT:
		return {}
	var item_id := str(slots[index])
	return {
		"index": index,
		"item": item_id,
		"label": label(item_id) if item_id != "" else "",
		"count": count(item_id) if item_id != "" else 0,
		"selected": index == selected,
		"empty": item_id == "",
	}

## Tap a slot: select it, consume nothing. Selection stays put
## across uses until the player taps another slot.
func select(index: int) -> bool:
	if index < 0 or index >= SLOT_COUNT:
		return false
	selected = index
	return true

func select_next() -> int:
	selected = (selected + 1) % SLOT_COUNT
	return selected

func select_prev() -> int:
	selected = (selected + SLOT_COUNT - 1) % SLOT_COUNT
	return selected

## Assign an item to a slot (bag tap). "" clears the slot. An item
## already in another slot moves: the two slots swap, so the bar
## never holds duplicates. Unknown ids are rejected unchanged.
func assign(index: int, item_id: String) -> Dictionary:
	if index < 0 or index >= SLOT_COUNT:
		return {"ok": false, "reason": "bad_slot", "feedback": "No such slot."}
	if item_id != "" and not ITEMS.has(item_id):
		return {"ok": false, "reason": "unknown_item",
			"feedback": "Unknown item: %s" % item_id}
	var held := str(slots[index])
	var from := slots.find(item_id) if item_id != "" else -1
	if from >= 0 and from != index:
		slots[from] = held
	slots[index] = item_id
	return {"ok": true, "reason": "", "slot": index, "item": item_id,
		"feedback": ("%s in slot %d." % [label(item_id), index + 1])
			if item_id != "" else "Slot %d cleared." % (index + 1)}

func assign_selected(item_id: String) -> Dictionary:
	return assign(selected, item_id)

func clear(index: int) -> Dictionary:
	return assign(index, "")

func swap(a: int, b: int) -> bool:
	if a < 0 or a >= SLOT_COUNT or b < 0 or b >= SLOT_COUNT:
		return false
	var held: Variant = slots[a]
	slots[a] = slots[b]
	slots[b] = held
	return true

func _fail(item_id: String, reason: String, feedback: String) -> Dictionary:
	return {"ok": false, "action": "", "item": item_id, "slot": selected,
		"consume": {}, "count_after": count(item_id),
		"reason": reason, "feedback": feedback}

func _succeed(item_id: String, action: String, feedback: String) -> Dictionary:
	var consume := {}
	if bool(ITEMS[item_id]["consumable"]):
		counts[item_id] = maxi(0, count(item_id) - 1)
		consume[item_id] = 1
	return {"ok": true, "action": action, "item": item_id, "slot": selected,
		"consume": consume, "count_after": count(item_id),
		"reason": "", "feedback": feedback}

## The Use button. Applies the selected item to the context and
## returns the outcome as data for the scene to act on:
## action plant / water / eat_meal / drink_potion, plus the
## consume delta to apply to meta. Wrong target, empty slot, and
## out of stock all fail with feedback and consume nothing.
func use(context: Dictionary = {}) -> Dictionary:
	var item_id := selected_item()
	if item_id == "":
		return _fail(item_id, "empty_slot",
			"Empty slot. Open the bag and tap an item to load it.")
	var kind := str(ITEMS[item_id]["kind"])
	var target := str(context.get("target", "self"))
	var plot_state := str(context.get("plot_state", ""))
	match kind:
		"seed":
			if target != "plot":
				return _fail(item_id, "wrong_target",
					"Seed needs a plot. Walk to one and use it there.")
			if plot_state not in ["empty", "tilled"]:
				return _fail(item_id, "plot_not_ready",
					"That plot is %s. Seed goes in empty or tilled soil." % plot_state)
			if count(item_id) <= 0:
				return _fail(item_id, "out_of_stock",
					"No seeds left. Harvest a crop or check the bag.")
			return _succeed(item_id, "plant", "Planted. Seeds left: %d" % (count(item_id) - 1))
		"tool":
			if target != "plot":
				return _fail(item_id, "wrong_target",
					"%s works on a plot. Walk to one first." % label(item_id))
			if plot_state != "growing":
				return _fail(item_id, "plot_not_ready",
					"Nothing to water there yet. Plant first, then water.")
			return _succeed(item_id, "water", "Watered.")
		"meal":
			if count(item_id) <= 0:
				return _fail(item_id, "out_of_stock",
					"No meals ready. Cook one at the furnace.")
			return _succeed(item_id, "eat_meal", "Meal eaten.")
		"potion":
			if count(item_id) <= 0:
				return _fail(item_id, "out_of_stock",
					"No battle elixirs brewed. Herbs make battle elixirs.")
			return _succeed(item_id, "drink_potion", "Battle elixir drunk.")
	return _fail(item_id, "unknown_item", "That does not belong on the farm bar.")

## Serialize for meta to persist later. slots matches the existing
## meta.farm_hotbar shape (["seed", "water", "meal"]).
func to_dict() -> Dictionary:
	return {"version": VERSION, "slots": slots.duplicate(),
		"selected": selected, "counts": counts.duplicate()}

## Load a saved dict, sanitizing as it goes: unknown ids clear,
## duplicates keep the first slot and clear the rest, selected
## clamps into range, counts clamp to non-negative ints. A missing
## or malformed dict restores the default bar.
func from_dict(data: Variant) -> void:
	slots = DEFAULT_SLOTS.duplicate()
	selected = 0
	for id in ITEMS:
		counts[id] = 0
	if not (data is Dictionary):
		return
	var raw_slots: Variant = data.get("slots", [])
	if raw_slots is Array:
		var seen := {}
		for i in SLOT_COUNT:
			var item_id := str(raw_slots[i]) if i < raw_slots.size() else ""
			if item_id == "" or not ITEMS.has(item_id) or seen.has(item_id):
				slots[i] = ""
			else:
				slots[i] = item_id
				seen[item_id] = true
	selected = clampi(int(data.get("selected", 0)), 0, SLOT_COUNT - 1)
	var raw_counts: Variant = data.get("counts", {})
	if raw_counts is Dictionary:
		set_counts(raw_counts)
