extends Node
## Add as a child named "Inventory". Counts by item id; slots are stacks.

signal changed
signal sold(id: String, amount: int, value: int)

## The bag cap: the most stacks the bag holds. 0 means unlimited. When
## the bag is full, add() only takes what fits and returns the rest, so
## a full bag never silently eats an item.
@export var max_slots := 0   ## 0 = unlimited
var counts := {}             ## id -> amount
var items := {}              ## id -> item resource

## Sell (or delete) items: removes them from the bag and emits sold with
## the id, the amount, and the total value. A game that has currency
## connects to sold and grants the value; a game without one just treats
## it as delete, which is what it is until a currency system exists.
## Returns false when the bag does not hold that many. Selling zero
## or a negative amount returns true and still emits sold.
func sell(id: String, amount: int) -> bool:
	if count(id) < amount:
		return false
	var item: Resource = items.get(id)
	var each := 1
	if item:
		each = int(item.get("value"))
	remove(id, amount)
	sold.emit(id, amount, each * amount)
	return true

## How many more stacks fit before the cap is hit. -1 means unlimited.
func space_left() -> int:
	if max_slots <= 0:
		return -1
	return maxi(0, max_slots - slots_used())

## Returns how many did not fit. A negative amount takes nothing
## and returns 0, as if it all fit.
func can_fit(item: Resource, amount: int = 1) -> bool:
	if item == null or amount <= 0:
		return false
	if max_slots <= 0:
		return true
	var have: int = counts.get(item.id, 0)
	var free_slots := max_slots - slots_used() + ceili(float(have) / item.max_stack)
	return free_slots * item.max_stack - have >= amount

func add(item: Resource, amount: int) -> int:
	var have: int = counts.get(item.id, 0)
	var fits := amount
	if max_slots > 0:
		var free_slots := max_slots - slots_used() + ceili(float(have) / item.max_stack)
		fits = clampi(free_slots * item.max_stack - have, 0, amount)
	if fits > 0:
		counts[item.id] = have + fits
		items[item.id] = item
		changed.emit()
	return amount - fits

func remove(id: String, amount: int) -> bool:
	if amount <= 0:
		return true
	if count(id) < amount:
		return false
	counts[id] -= amount
	if counts[id] == 0:
		counts.erase(id)
		items.erase(id)
	changed.emit()
	return true

func count(id: String) -> int:
	return counts.get(id, 0)

func slots_used() -> int:
	var used := 0
	for id in counts:
		used += ceili(float(counts[id]) / items[id].max_stack)
	return used

## For your save file. `catalog` maps id -> item resource when
## loading; unknown ids are dropped, and zero or negative counts are
## accepted as stored. counts and items must stay in step: a count
## with no item entry crashes slots_used().
func to_dict() -> Dictionary:
	return counts.duplicate()

func from_dict(data: Dictionary, catalog: Dictionary) -> void:
	counts.clear()
	items.clear()
	for id in data:
		if id in catalog:
			counts[id] = int(data[id])
			items[id] = catalog[id]
	changed.emit()
