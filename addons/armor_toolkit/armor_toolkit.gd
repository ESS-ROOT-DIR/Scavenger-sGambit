class_name ArmorToolkit
extends RefCounted
## Armor progression walk: which armor is next on a
## class line, what it costs, whether a bag affords
## it, crafting it out of a bag, the worn flat value,
## effective armor, and the fresh-run reset state.
## Player auto-craft and rival crafting walk through
## here, so parity is structural, not two copies.
##
## Table-passing: the caller owns all game data.
## Set lines {class_id: [armor_id, ...]}, recipes
## {armor_id: {material_id: count}}, tier_order
## [armor_id, ...] low to high, values {armor_id:
## flat}, base_armor {class_id: flat}, and born
## {class_id: armor_id} for classes born wearing a
## complete line (no armor crafting, step past the
## line). Optional affix_roller Callable(rng) ->
## Dictionary rolls gear affixes at affix_min_tier
## and up; below that, plain_affix is returned.
## Optional blast_callable(class_id, armor_id) ->
## float. Bags are duck-typed: count(id), remove(id, n).
## No autoload, no scene tree, no game data.
## Install: one preload line; delete to uninstall.
##
## Junk is inert, never a script error: ids trim
## and junk ids read absent, costs are the clean
## positive subset (junk/negative rows dropped,
## never a free craft), values/base/passive clamp
## finite, junk bag counts and wrong-arity bag/
## blast/affix seams refuse or read shipped.
## Round 144: entry points and caller vars take
## Variant (typed args script-errored on junk and
## aborted the caller), bool is not a step
## or passive, table keys normalize padded/
## StringName exact-first, junk min-tier/plain
## affix read shipped.
## Round 183: string/container step, passive, costs,
## worn/base values, min-tier, bag counts, and blast
## returns land; wrapped ids, tables, lines, bag,
## roller/blast callables, rng, and affixes land;
## bool is not a number, junk still refused/zero.

var lines: Variant = {}
var recipes: Variant = {}
var tier_order: Variant = []
var values: Variant = {}
var base_armor: Variant = {}
var born: Variant = {}
var affix_min_tier: Variant = 3
var plain_affix: Variant = {"rarity": "grey"}
var affix_roller: Variant = Callable()
var blast_callable: Variant = Callable()

static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return s.to_float()
		return NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount", "step",
				"passive", "min_tier", "tier"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


## Text lands bare, single-wrapped, or keyed; junk
## reads empty. Case is the caller's call.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "id", "armor_id",
				"class_id"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
		if v.size() == 1:
			return _textv(v.values()[0], depth + 1)
	return ""


## A value lands bare, single-wrapped, or keyed.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key):
				return _unwrap(_fetch(v, key),
					keys, depth + 1)
		if v.size() == 1:
			return _unwrap(v.values()[0],
				keys, depth + 1)
	return v


## A table lands bare, single-wrapped, or keyed by a
## wrapper name whose inner value is itself a table.
static func _tablev(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _tablev(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key) \
					and _fetch(v, key) is Dictionary:
				return _tablev(_fetch(v, key),
					keys, depth + 1)
	return v


## A list lands bare, wrapped, keyed, or as comma text.
static func _listv(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is Array:
		if v.size() == 1 and v[0] is Array:
			return _listv(v[0], depth + 1)
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var out: Array = []
		for part in String(v).split(","):
			var clean := part.strip_edges()
			if clean != "":
				out.append(clean)
		return out
	if v is Dictionary:
		for key in ["order", "tier_order", "line",
				"items", "stations", "buffs", "value"]:
			if _has_key(v, key):
				return _listv(_fetch(v, key),
					depth + 1)
		if v.size() == 1:
			return _listv(v.values()[0], depth + 1)
	return []
static func _id(raw: Variant) -> String:
	return _textv(raw)


static func _table(table: Variant, key: String) -> Variant:
	table = _tablev(table, ["table", "lines",
		"recipes", "values", "base_armor", "born",
		"costs", "value"])
	if table is Dictionary:
		return _fetch(table, key.to_lower())
	return null


static func _step(raw: Variant) -> int:
	var value := _numv(raw)
	if not is_finite(value):
		return -1
	return clampi(int(value), -1000000, 1000000)


static func _fn(raw: Variant, want: int) -> Callable:
	raw = _unwrap(raw, ["callable", "fn", "value",
		"roller", "blast"])
	return raw if typeof(raw) == TYPE_CALLABLE \
		and raw.is_valid() \
		and raw.get_argument_count() == want \
		else Callable()


func _min_tier() -> int:
	var value := _numv(affix_min_tier)
	if is_finite(value):
		return clampi(int(value), 1, 1000000)
	return 3


## An affix dict is itself the value: unwrap only
## array wraps and affix/value keys holding a dict,
## never a lone rarity row.
static func _affixv(v: Variant) -> Variant:
	if v is Array and v.size() == 1:
		return _affixv(v[0])
	if v is Dictionary:
		for key in ["affix", "plain_affix", "value"]:
			if _has_key(v, key) \
					and _fetch(v, key) is Dictionary:
				return _affixv(_fetch(v, key))
	return v


func _plain() -> Dictionary:
	var plain: Variant = _affixv(plain_affix)
	return plain.duplicate() \
		if plain is Dictionary \
		and not plain.is_empty() \
		else {"rarity": "grey"}


static func _num(raw: Variant, hi: float) -> float:
	var value := _numv(raw)
	return 0.0 if is_nan(value) else clampf(value, 0.0, hi)


static func _clean_costs(costs: Variant) -> Dictionary:
	var clean := {}
	costs = _tablev(costs, ["costs", "value", "table"])
	if not costs is Dictionary:
		return clean
	# Exact clean keys first, padded/cased twins after:
	# an exact key never loses to its padded twin.
	var keys: Array = costs.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ae := typeof(a) in [TYPE_STRING,
			TYPE_STRING_NAME] \
			and String(a) == _id(a).to_lower()
		var be := typeof(b) in [TYPE_STRING,
			TYPE_STRING_NAME] \
			and String(b) == _id(b).to_lower()
		return ae and not be)
	for raw_id in keys:
		var cid := _id(raw_id).to_lower()
		var raw: Variant = costs[raw_id]
		if cid == "" or cid in clean:
			continue
		var value := _numv(raw)
		if not is_finite(value) or value < 1.0:
			continue
		clean[cid] = mini(int(value), 1000000)
	return clean


static func _arity(obj: Variant, method: String,
		want: int) -> bool:
	obj = _unwrap(obj, ["bag", "value", "node"])
	if typeof(obj) != TYPE_OBJECT or obj == null \
			or not is_instance_valid(obj) \
			or not obj.has_method(method):
		return false
	return Callable(obj, method).get_argument_count() == want
func line_for(class_id: Variant) -> Array:
	return _listv(_table(lines, _id(class_id)))

## Fresh-run armor state. Every run starts unworn
## except born classes, whose step sits past the
## line so crafting stays closed. Reset must clear
## both fields or last run's armor walks in free.
func fresh_state(class_id: Variant) -> Dictionary:
	var born_id := _id(_table(born, _id(class_id)))
	if born_id != "":
		return {"armor_id": born_id,
			"armor_step": line_for(class_id).size()}
	return {"armor_id": "", "armor_step": 0}

## Next armor id on the class line at this step,
## "" when the line is finished (or born-complete).
func next_armor(class_id: Variant, step: Variant) -> String:
	var line := line_for(class_id)
	var at := _step(step)
	if at < 0 or at >= line.size():
		return ""
	return _id(line[at])

func costs_for(armor_id: Variant) -> Dictionary:
	return _clean_costs(_table(recipes, _id(armor_id)))

## Unknown armor and empty recipes never afford:
## a missing recipe row must not craft for free.
func can_afford(bag: Variant, armor_id: Variant) -> bool:
	bag = _unwrap(bag, ["bag", "value", "node"])
	if _id(armor_id) == "" \
			or not _arity(bag, "count", 1):
		return false
	var costs := costs_for(armor_id)
	if costs.is_empty():
		return false
	for cid in costs:
		var have := _numv(bag.count(cid))
		if not is_finite(have) \
				or int(have) < int(costs[cid]):
			return false
	return true

## Craft the next armor on the line out of the bag.
## Spends exactly the recipe, returns the new state.
## Refuses (spending nothing) when the line is done
## or the bag cannot afford it. Callers own gates.
func try_craft(bag: Variant, class_id: Variant,
		step: Variant) -> Dictionary:
	bag = _unwrap(bag, ["bag", "value", "node"])
	var at := _step(step)
	var shown := at if is_finite(_numv(step)) else 0
	var armor_id := next_armor(class_id, step)
	if armor_id == "" or not can_afford(bag, armor_id):
		return {"crafted": false, "armor_id": "",
			"armor_step": shown}
	if not _arity(bag, "remove", 2):
		return {"crafted": false, "armor_id": "",
			"armor_step": shown}
	var costs := costs_for(armor_id)
	for cid in costs:
		bag.remove(cid, int(costs[cid]))
	return {"crafted": true, "armor_id": armor_id,
		"armor_step": at + 1}

## Worn flat value from the caller table.
## Unworn or unknown is 0.
func worn_value(armor_id: Variant) -> float:
	return _num(_table(values, _id(armor_id)),
		1000000.0)

## Effective flat armor, one formula both sides:
## worn replaces base only when higher; passive
## armor rides both sides so it is never swallowed
## by the replace. Junk negative passive clamps to 0.
func effective_armor(class_id: Variant,
		passive_armor: Variant, armor_id: Variant) -> float:
	var passive := _num(passive_armor, 1000000.0)
	var base := _num(_table(base_armor, _id(class_id)),
		1000000.0) + passive
	var worn := worn_value(armor_id)
	if worn > 0.0:
		worn += passive
	return maxf(base, worn)

## Caller blast fraction; 1.0 (full damage) when no
## callable is wired, clamped to 0..1 when it is.
func blast_frac(class_id: Variant,
		armor_id: Variant) -> float:
	var fn := _fn(blast_callable, 2)
	if not fn.is_valid():
		return 1.0
	var raw := _numv(fn.call(_id(class_id), _id(armor_id)))
	if is_nan(raw):
		return 1.0
	return clampf(raw, 0.0, 1.0)

## Armor tier: 1-based index in tier_order.
## Unworn or unknown is 0.
func tier_of(armor_id: Variant) -> int:
	var want := _id(armor_id).to_lower()
	if want == "":
		return 0
	var order := _listv(tier_order)
	for i in order.size():
		if _id(order[i]).to_lower() == want:
			return i + 1
	return 0

## High tiers roll a gear affix at craft through
## the caller roller; low tiers stay plain. The
## affix rides the worn piece; crafting the next
## tier replaces it with a fresh roll.
func roll_affix(armor_id: Variant,
		rng: Variant) -> Dictionary:
	var plain := _plain()
	if tier_of(armor_id) < _min_tier():
		return plain
	var fn := _fn(affix_roller, 1)
	rng = _unwrap(rng, ["rng", "value"])
	if not fn.is_valid() \
			or not rng is RandomNumberGenerator:
		return plain
	var rolled: Variant = _affixv(fn.call(rng))
	return rolled.duplicate() if rolled is Dictionary \
		and not rolled.is_empty() else plain

## Plain title for rows and toasts: "Mithril Armor".
static func title_of(armor_id: Variant) -> String:
	var clean := _id(armor_id)
	if clean == "":
		return "No armor"
	return clean.replace("_", " ").capitalize()

## Plain cost text in authored recipe order:
## "4 Mithril, 2 Iron Ore, 2 Hide".
static func cost_text(costs: Variant) -> String:
	var bits: Array[String] = []
	var clean := _clean_costs(costs)
	for id in clean:
		bits.append("%d %s" % [int(clean[id]),
			str(id).replace("_", " ").capitalize()])
	return ", ".join(bits)
