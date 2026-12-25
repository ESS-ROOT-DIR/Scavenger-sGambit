extends Node
## Add as a child named "Inventory". Counts by item id; slots are stacks.
##
## Junk cannot forge or eat items: a null or blank-id add returns
## the full amount as leftover, junk stored counts read 0, a junk
## max_stack reads the 99 default, sell refuses zero/negative
## amounts and orphan rows and never pays a negative value, and
## saves store only clean positive rows. counts and items may
## drift in a hand-edited save; every read tolerates it.

signal changed
signal sold(id: String, amount: int, value: int)

## The bag cap: the most stacks the bag holds. 0 means unlimited. When
## the bag is full, add() only takes what fits and returns the rest, so
## a full bag never silently eats an item.
@export var max_slots := 0   ## 0 = unlimited
var counts := {}             ## id -> amount
var items := {}              ## id -> item resource


static func _clean_id(v: Variant) -> String:
	if v is String and v.strip_edges() != "":
		return v
	return ""


static func _item_id(item: Resource) -> String:
	if item == null or not is_instance_valid(item):
		return ""
	return _clean_id(item.get("id"))


static func _clean_count(v: Variant) -> int:
	if typeof(v) == TYPE_INT:
		return clampi(v, 0, 1000000000)
	if typeof(v) == TYPE_FLOAT and is_finite(v):
		return clampi(int(v), 0, 1000000000)
	return 0


## Junk stack size reads the item default; a real stack is at
## least 1.
static func _stack_of(item: Resource) -> int:
	if item == null or not is_instance_valid(item):
		return 99
	var v: Variant = item.get("max_stack")
	if typeof(v) == TYPE_INT and v > 0:
		return clampi(v, 1, 1000000000)
	if typeof(v) == TYPE_FLOAT and is_finite(v) and v > 0.0:
		return clampi(int(v), 1, 1000000000)
	return 99


## Sell (or delete) items: removes them from the bag and emits sold with
## the id, the amount, and the total value. A game that has currency
## connects to sold and grants the value; a game without one just treats
## it as delete, which is what it is until a currency system exists.
## Returns false when the bag does not hold that many, when the
## amount is zero or negative, or when the row has no matching
## item; a junk or negative item value never pays negative.
func sell(id: String, amount: int) -> bool:
	var clean := _clean_id(id)
	if clean == "" or amount <= 0 or count(clean) < amount:
		return false
	var item: Variant = items.get(clean)
	if not item is Resource or _item_id(item) != clean:
		return false
	var v: Variant = item.get("value")
	var each := 1
	if typeof(v) == TYPE_INT:
		each = clampi(v, 0, 1000000000)
	elif typeof(v) == TYPE_FLOAT and is_finite(v):
		each = clampi(int(v), 0, 1000000000)
	if not remove(clean, amount):
		return false
	sold.emit(clean, amount, each * amount)
	return true


## How many more stacks fit before the cap is hit. -1 means unlimited.
func space_left() -> int:
	if max_slots <= 0:
		return -1
	return maxi(0, max_slots - slots_used())


## True when the whole amount fits. A null or blank-id item and a
## zero or negative amount never fit.
func can_fit(item: Resource, amount: int = 1) -> bool:
	var id := _item_id(item)
	if id == "" or amount <= 0:
		return false
	if max_slots <= 0:
		return true
	return _capacity(item, id) >= amount


## Room for one more of this item under the cap, in items.
func _capacity(item: Resource, id: String) -> int:
	var stack := _stack_of(item)
	var have := count(id)
	var own_slots := ceili(float(have) / float(stack))
	var free_slots := clampi(max_slots - slots_used() + own_slots,
		-1000000000, 1000000000)
	return free_slots * stack - have


## True when every [item, amount] pair fits together. Dry run on a copy.
## A junk row (not a pair, junk item, junk or non-positive amount)
## fits nothing: the whole check is false.
func can_fit_all(stacks: Array) -> bool:
	var copy: Node = get_script().new()
	copy.max_slots = max_slots
	copy.counts = counts.duplicate()
	copy.items = items.duplicate()
	var ok := true
	for s in stacks:
		if not s is Array or s.size() < 2 or not s[0] is Resource \
				or _item_id(s[0]) == "" or typeof(s[1]) != TYPE_INT \
				or s[1] <= 0 or copy.add(s[0], s[1]) > 0:
			ok = false
			break
	copy.free()
	return ok


## Returns how many did not fit. A junk item fits nothing, so the
## full amount comes back as leftover; a zero or negative amount
## takes nothing and returns 0.
func add(item: Resource, amount: int) -> int:
	if amount <= 0:
		return 0
	var id := _item_id(item)
	if id == "":
		return amount
	var effective := mini(amount, 1000000000)
	var have := count(id)
	var fits := effective
	if max_slots > 0:
		fits = clampi(_capacity(item, id), 0, effective)
	if fits > 0:
		counts[id] = have + fits
		items[id] = item
		changed.emit()
	return amount - fits


func remove(id: String, amount: int) -> bool:
	if amount <= 0:
		return true
	var clean := _clean_id(id)
	if clean == "" or count(clean) < amount:
		return false
	var left := count(clean) - amount
	if left == 0:
		counts.erase(clean)
		items.erase(clean)
	else:
		counts[clean] = left
	changed.emit()
	return true


## Junk stored counts read 0.
func count(id: String) -> int:
	var clean := _clean_id(id)
	if clean == "":
		return 0
	return _clean_count(counts.get(clean, 0))


func slots_used() -> int:
	var used := 0
	for id in counts:
		var clean := _clean_id(id)
		var held := _clean_count(counts[id])
		if clean == "" or held <= 0:
			continue
		var item: Variant = items.get(clean)
		var stack := _stack_of(item) if item is Resource else 99
		used += ceili(float(held) / float(stack))
	return clampi(used, 0, 2000000000)


## For your save file: only clean positive rows are stored.
## `catalog` maps id -> item resource when loading; unknown ids,
## blank ids, junk catalog rows, and zero, negative, or junk
## counts are dropped, never stored.
func to_dict() -> Dictionary:
	var out := {}
	for id in counts:
		var clean := _clean_id(id)
		var held := _clean_count(counts[id])
		if clean != "" and held > 0:
			out[clean] = held
	return out


func from_dict(data: Dictionary, catalog: Dictionary) -> void:
	counts.clear()
	items.clear()
	for id in data:
		var clean := _clean_id(id)
		if clean == "" or not catalog.has(clean):
			continue
		var item: Variant = catalog[clean]
		var held := _clean_count(data[id])
		if item is Resource and _item_id(item) == clean and held > 0:
			counts[clean] = held
			items[clean] = item
	changed.emit()
