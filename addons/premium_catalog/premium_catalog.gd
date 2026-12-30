class_name PremiumCatalogToolkit
extends RefCounted
## Premium catalog: premium currency buys permanence
## and expression, never power. Decorations and extra
## save/profile slots live here; the caller owns the
## wallet, panels, and what a decoration looks like.
##
## Catalog tables, slot prices, and file paths are
## caller vars with shipped defaults. Buys are pure:
## they return the new balance and owned set, they
## never touch the caller's save themselves. Junk
## rows, junk owned lists, and junk registries clean
## to safe values instead of crashing.
## Junk is inert, never a freebie: junk/NAN/negative
## prices read unavailable (-1, can_buy false, buys
## refused with gems kept), huge prices cap, junk
## titles/icons/descs clean, junk/duplicate order ids
## list once, NAN rim reads shipped and negative rim
## clamps to zero, junk placement defaults read origin,
## max slots clamp, junk registry numbers read zero,
## and junk profile paths read shipped. Ids normalize.
## Install: one preload line; delete to uninstall.
## Round 145: entry points and caller vars take
## Variant (typed args script-errored on junk and
## aborted the caller), bool is not gems, a slot,
## or a rim, padded/StringName table, order,
## placement, and registry keys hit exact-first,
## junk tables/paths read shipped.
## Round 184: string/container prices, gems, slots,
## rim, max slots, and registry counts land; wrapped
## ids/texts/owned/order/catalog/defaults/placements/
## registry/paths and array/vec placement entries
## land; bool is not a number, junk still refused/
## shipped.

var decorations: Variant = {
	"stone_lantern": {"title": "Stone Lantern", "price": 50, "icon": "🏮", "desc": "Warm lantern by the farm path."},
	"flower_arch": {"title": "Flower Arch", "price": 90, "icon": "🌸", "desc": "Vine arch over the homestead walk."},
	"koi_statue": {"title": "Koi Statue", "price": 140, "icon": "🐟", "desc": "Stone koi watching the pond."},
	"crystal_garden": {"title": "Crystal Garden", "price": 200, "icon": "💎", "desc": "Purple crystals by the plots."},
	"golden_scarecrow": {"title": "Golden Scarecrow", "price": 275, "icon": "🌾", "desc": "A proud guardian for the field."},
	"vine_gem_gate": {"title": "Vine Gem Gate", "price": 350, "icon": "🍇", "desc": "Title-page vines and gems at home."},
}
var decor_order: Variant = ["stone_lantern", "flower_arch", "koi_statue", "crystal_garden", "golden_scarecrow", "vine_gem_gate"]
var profile_slot_prices: Variant = [150, 250, 400]
var max_extra_profile_slots: Variant = 3
var registry_path: Variant = "user://profiles.json"
var base_profile_path: Variant = "user://meta.json"
var profile_path_format: Variant = "user://meta_profile%d.json"
## Placement: touch a decoration, drag it where you
## want, turn it, it stays. Defaults are the fixed
## spots; saved placements win. Table and rim are
## caller vars with shipped defaults.
var placement_defaults: Variant = {
	"stone_lantern": {"x": 2.5, "z": 8.0, "yaw": 0.0},
	"flower_arch": {"x": -4.0, "z": 4.0, "yaw": 0.0},
	"koi_statue": {"x": -18.0, "z": -4.0, "yaw": 0.6},
	"crystal_garden": {"x": 10.0, "z": -8.0, "yaw": 0.0},
	"golden_scarecrow": {"x": 14.0, "z": 2.0, "yaw": -0.4},
	"vine_gem_gate": {"x": 0.0, "z": 14.0, "yaw": 0.0},
}
var placement_rim: Variant = 38.0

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
		for key in ["value", "count", "n", "amount", "price",
				"gems", "slot", "extra_slots",
				"active", "rim"]:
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
		for key in ["value", "name", "id", "title", "icon",
				"desc", "path", "format"]:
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


## A list lands bare, wrapped, or keyed, or comma text.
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
		for key in ["owned", "order", "decor_order", "prices",
				"items", "value"]:
			if _has_key(v, key):
				return _listv(_fetch(v, key),
					depth + 1)
		if v.size() == 1:
			return _listv(v.values()[0], depth + 1)
	return []
## A real price, or -1 unavailable: junk, NAN, bool,
## and negative prices never sell; huge caps.
static func _price(v: Variant) -> int:
	var value := _numv(v)
	if is_finite(value) and value >= 0.0:
		return int(minf(value, 1000000000.0))
	return -1


static func _text(v: Variant, fallback: String) -> String:
	var clean := _textv(v)
	return clean if clean != "" else fallback


static func _id(v: Variant) -> String:
	return _textv(v).to_lower()


static func _table(table: Variant, key: String) -> Variant:
	table = _tablev(table, ["catalog", "decorations",
		"placements", "defaults", "registry", "row",
		"table", "value"])
	if table is Dictionary:
		return _fetch(table, key.to_lower())
	return null


static func _count(v: Variant, fallback: int) -> int:
	var value := _numv(v)
	if is_finite(value):
		return clampi(int(clampf(value,
			-1000000000.0, 1000000000.0)),
			-1000000000, 1000000000)
	return fallback
func _catalog() -> Dictionary:
	var raw: Variant = _tablev(decorations,
		["catalog", "decorations", "table", "value"])
	return raw if raw is Dictionary \
		else {"stone_lantern": {"title": "Stone Lantern",
			"price": 50, "icon": "🏮",
			"desc": "Warm lantern by the farm path."},
		"flower_arch": {"title": "Flower Arch",
			"price": 90, "icon": "🌸",
			"desc": "Vine arch over the homestead walk."},
		"koi_statue": {"title": "Koi Statue",
			"price": 140, "icon": "🐟",
			"desc": "Stone koi watching the pond."},
		"crystal_garden": {"title": "Crystal Garden",
			"price": 200, "icon": "💎",
			"desc": "Purple crystals by the plots."},
		"golden_scarecrow": {"title": "Golden Scarecrow",
			"price": 275, "icon": "🌾",
			"desc": "A proud guardian for the field."},
		"vine_gem_gate": {"title": "Vine Gem Gate",
			"price": 350, "icon": "🍇",
			"desc": "Title-page vines and gems at home."}}


func _row(id: String) -> Variant:
	var row: Variant = _table(_catalog(), id)
	row = _tablev(row, ["row", "decoration", "value",
		"table"])
	return row


func _rim() -> float:
	var value := _numv(placement_rim)
	if is_finite(value):
		return clampf(value, 0.0, 1000000.0)
	return 38.0

func _max_slots() -> int:
	return clampi(_count(max_extra_profile_slots, 3), 0, 100)

## Catalog ids once, in order: normalized, deduped.
## A junk non-array order reads shipped; a caller
## array is the caller's order, even empty.
func _order() -> Array:
	var shipped := ["stone_lantern", "flower_arch",
		"koi_statue", "crystal_garden",
		"golden_scarecrow", "vine_gem_gate"]
	var raw: Variant = decor_order
	if not (raw is Array or raw is Dictionary
			or typeof(raw) in [TYPE_STRING,
				TYPE_STRING_NAME]):
		return shipped
	var out: Array = []
	for entry in _listv(raw):
		var id := _id(entry)
		if id != "" and id not in out:
			out.append(id)
	if not raw is Array:
		var known := false
		for id in out:
			if _row(id) != null:
				known = true
		if not known:
			return shipped
	return out
## A placement lands as an x/z/yaw table (string/
## container channels), an [x, z, yaw] array, a
## Vector3 (x, yaw, z) / Vector2 (x, z), comma text,
## or wrapped. Junk channels drop the row.
func _clean_placement(entry: Variant) -> Dictionary:
	entry = _unwrap(entry, ["placement", "value"])
	var raw_x: Variant = null
	var raw_z: Variant = null
	var raw_yaw: Variant = 0.0
	if entry is Dictionary:
		if not _has_key(entry, "x") \
				or not (_has_key(entry, "z")
					or _has_key(entry, "y")):
			return {}
		raw_x = _fetch(entry, "x")
		raw_z = _fetch(entry, "z", _fetch(entry, "y"))
		raw_yaw = _fetch(entry, "yaw", 0.0)
	elif entry is Vector3 or entry is Vector3i:
		raw_x = entry.x
		raw_yaw = entry.y
		raw_z = entry.z
	elif entry is Vector2 or entry is Vector2i:
		raw_x = entry.x
		raw_z = entry.y
	elif entry is Array:
		if entry.size() < 2:
			return {}
		raw_x = entry[0]
		raw_z = entry[1]
		raw_yaw = entry[2] if entry.size() > 2 else 0.0
	elif typeof(entry) in [TYPE_STRING,
			TYPE_STRING_NAME]:
		var parts := String(entry).strip_edges() \
			.trim_prefix("(").trim_suffix(")") \
			.split(",")
		if parts.size() < 2:
			return {}
		return _clean_placement(Array(parts))
	else:
		return {}
	var x := _numv(raw_x)
	var z := _numv(raw_z)
	var yaw := _numv(raw_yaw)
	if not is_finite(x) or not is_finite(z) \
			or not is_finite(yaw):
		return {}
	var rim := _rim()
	return {"x": clampf(x, -rim, rim),
		"z": clampf(z, -rim, rim),
		"yaw": wrapf(yaw, -PI, PI)}


func _defaults() -> Dictionary:
	var raw: Variant = _tablev(placement_defaults,
		["defaults", "placements", "table", "value"])
	return raw if raw is Dictionary else {
		"stone_lantern": {"x": 2.5, "z": 8.0, "yaw": 0.0},
		"flower_arch": {"x": -4.0, "z": 4.0, "yaw": 0.0},
		"koi_statue": {"x": -18.0, "z": -4.0, "yaw": 0.6},
		"crystal_garden": {"x": 10.0, "z": -8.0, "yaw": 0.0},
		"golden_scarecrow": {"x": 14.0, "z": 2.0,
			"yaw": -0.4},
		"vine_gem_gate": {"x": 0.0, "z": 14.0, "yaw": 0.0}}


func default_placements() -> Dictionary:
	var out := {}
	var defaults := _defaults()
	# Exact clean keys first, padded/cased twins
	# after: an exact key never loses to its twin.
	var keys: Array = defaults.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ae := typeof(a) in [TYPE_STRING,
			TYPE_STRING_NAME] \
			and String(a) == _id(a)
		var be := typeof(b) in [TYPE_STRING,
			TYPE_STRING_NAME] \
			and String(b) == _id(b)
		return ae and not be)
	for key in keys:
		var id := _id(key)
		if id != "" and id not in out:
			var clean := _clean_placement(defaults[key])
			out[id] = clean if not clean.is_empty() \
				else {"x": 0.0, "z": 0.0, "yaw": 0.0}
	return out


## Saved placements clean to catalog ids only, each
## a finite x/z/yaw, x/z rim-clamped, yaw wrapped.
## Junk rows drop; the default spot covers them.
func clean_placements(raw: Variant) -> Dictionary:
	var out := {}
	raw = _tablev(raw, ["placements", "saved",
		"table", "value"])
	if raw is Dictionary:
		for id in _order():
			if _row(id) == null:
				continue
			var clean := _clean_placement(_table(raw, id))
			if not clean.is_empty():
				out[id] = clean
	return out
## Where a decoration stands: the saved placement
## when one cleans, else its default spot, else
## origin. Always a fresh dictionary.
func placement_for(id: Variant,
		placements: Variant) -> Dictionary:
	var clean_id := _id(id)
	var clean := clean_placements(placements)
	if clean.has(clean_id):
		return clean[clean_id]
	var fallback := _clean_placement(
		_table(_defaults(), clean_id))
	if not fallback.is_empty():
		return fallback
	return {"x": 0.0, "z": 0.0, "yaw": 0.0}

func clean_decorations(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array or raw is Dictionary \
			or typeof(raw) in [TYPE_STRING,
				TYPE_STRING_NAME]:
		var owned: Array = []
		for entry in _listv(raw):
			var owned_id := _id(entry)
			if owned_id != "":
				owned.append(owned_id)
		for id in _order():
			if id in owned and id not in out \
					and _row(id) != null:
				out.append(id)
	return out

func decoration_rows(owned: Variant,
		gems: Variant) -> Array:
	var out: Array = []
	var clean_owned := clean_decorations(owned)
	var clean_gems := _count(gems, 0)
	for id in _order():
		var row: Variant = _row(id)
		if not row is Dictionary:
			continue
		var price := _price(_table(row, "price"))
		out.append({"id": id,
			"title": _text(_table(row, "title"), id),
			"price": price,
			"icon": _text(_table(row, "icon"), ""),
			"desc": _text(_table(row, "desc"), ""),
			"owned": id in clean_owned,
			"can_buy": price >= 0 and id not in clean_owned
				and clean_gems >= price})
	return out

func buy_decoration(id: Variant, owned: Variant,
		gems: Variant) -> Dictionary:
	var clean_id := _id(id)
	var clean_owned := clean_decorations(owned)
	var clean_gems := _count(gems, 0)
	var row: Variant = _row(clean_id)
	if row == null:
		return {"ok": false, "reason": "unknown",
			"gems_after": clean_gems, "owned": clean_owned}
	if clean_id in clean_owned:
		return {"ok": false, "reason": "owned",
			"gems_after": clean_gems, "owned": clean_owned}
	var price := _price(_table(row, "price")) \
		if row is Dictionary else -1
	if price < 0:
		return {"ok": false, "reason": "unavailable",
			"price": price, "gems_after": clean_gems,
			"owned": clean_owned}
	if clean_gems < price:
		return {"ok": false, "reason": "needs_premium",
			"price": price, "gems_after": clean_gems,
			"owned": clean_owned}
	var next := clean_owned.duplicate()
	next.append(clean_id)
	# Keep catalog order in the owned set.
	next = clean_decorations(next)
	return {"ok": true, "reason": "", "price": price,
		"gems_after": clean_gems - price, "owned": next}

func _prices() -> Array:
	if profile_slot_prices is Array:
		if profile_slot_prices.size() == 1 \
				and profile_slot_prices[0] is Array:
			return profile_slot_prices[0]
		return profile_slot_prices
	if profile_slot_prices is Dictionary \
			or typeof(profile_slot_prices) in \
				[TYPE_STRING, TYPE_STRING_NAME]:
		var listed := _listv(profile_slot_prices)
		for entry in listed:
			if _price(entry) >= 0:
				return listed
	return [150, 250, 400]


func profile_slot_price(extra_slots: Variant) -> int:
	var at := _count(extra_slots, -1)
	if at < 0 or at >= _max_slots() \
			or at >= _prices().size():
		return -1
	return _price(_prices()[at])

func profile_capacity(extra_slots: Variant) -> int:
	return 1 + clampi(_count(extra_slots, 0), 0, _max_slots())

func profile_path(slot: Variant) -> String:
	var at := _count(slot, 0)
	if at <= 0:
		return _text(base_profile_path, "user://meta.json")
	var format := _text(profile_path_format, "").strip_edges()
	if format.count("%d") != 1 \
			or format.replace("%d", "").find("%") != -1:
		format = "user://meta_profile%d.json"
	return format % at

static func _clean_count(v: Variant, hi: int) -> int:
	var value := _numv(v)
	if is_finite(value):
		return clampi(int(clampf(value, 0.0, float(hi))),
			0, hi)
	return 0

func clean_registry(raw: Variant) -> Dictionary:
	var extra := 0
	var active := 0
	raw = _tablev(raw, ["registry", "table", "value"])
	if raw is Dictionary:
		extra = _clean_count(_table(raw, "extra_slots"),
			_max_slots())
		active = _clean_count(_table(raw, "active"),
			profile_capacity(extra) - 1)
	return {"extra_slots": extra, "active": active}

func _registry_path(path: Variant) -> String:
	var clean := _textv(path)
	if clean != "":
		return clean
	return _text(registry_path, "user://profiles.json")

func load_registry(path: Variant = "") -> Dictionary:
	var clean_path := _registry_path(path)
	if FileAccess.file_exists(clean_path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(clean_path)) == OK:
			return clean_registry(json.data)
	return clean_registry({})

func save_registry(registry: Variant,
		path: Variant = "") -> bool:
	var clean_path := _registry_path(path)
	var clean := clean_registry(registry)
	var file := FileAccess.open(clean_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(clean))
	return true

func buy_profile_slot(registry: Variant,
		gems: Variant) -> Dictionary:
	var clean := clean_registry(registry)
	var clean_gems := _count(gems, 0)
	var price := profile_slot_price(int(clean["extra_slots"]))
	if price < 0:
		var reason := "max_slots" \
			if int(clean["extra_slots"]) >= _max_slots() \
			else "unavailable"
		return {"ok": false, "reason": reason, "price": -1, "gems_after": clean_gems, "registry": clean}
	if clean_gems < price:
		return {"ok": false, "reason": "needs_premium", "price": price, "gems_after": clean_gems, "registry": clean}
	clean["extra_slots"] = int(clean["extra_slots"]) + 1
	return {"ok": true, "reason": "", "price": price, "gems_after": clean_gems - price, "registry": clean}
