class_name HeldWeapon
extends RefCounted
## HeldWeapon toolkit addon: the ONE owner of the held-weapon
## visual for one body. Before this shape, two systems could
## attach a visual to the same arm, so two weapons rode one
## hand and separated on elbow bend. One instance per body.
##
##   var held := HeldWeapon.new()
##   held.show(rig_joint_root, title)  # swaps, clears old
##   held.set_fade(0.65)               # stealth, re-applied on swap
##   held.clear()
##
## The catalog is registerable data, not code: register(title,
## {"style": ..., "detailed_id": ..., "boxes": [...],
## "hand": "L"/"R"}). The built-in catalog below is a small
## generic EXAMPLE (Sword/Bow/Staff/Dagger box parts); games
## register their own titles over it. Detailed meshes and
## materials are injected Callables, never preloads:
## detailed_builder(detailed_id, quality) -> Node3D and
## material_maker(color) -> Material. Without a builder, box
## parts render; without a material maker, a plain albedo
## material does. Parent is the Hand joint under the Elbow
## when the rig has one (follows elbow bend), else the arm
## joint. Bows ride the left hand by default, everything else
## the right; a catalog "hand" overrides. Tier/variant
## titles alias onto a family title (register_alias /
## register_family, per-title overrides merge over the
## family spec) instead of falling through to punch.
## Fists / empty title show nothing. Visual only.
## Zero dependencies.
## Round 151: junk values are inert. Variant entry
## points and caller vars, padded/StringName spec,
## override and box keys land first-wins, single and
## packed containers land, bool is not a number,
## arity-checked builder/material seams inert, junk
## shipped or refused, never aborts caller.
## Round 161: single array box part and dict
## colours land; three array parts stay three.
## Round 190: exact spec/box keys win padded/cased
## twins; wrapped/keyed/pair title, spec, fields,
## fade, quality, grip, root, boxes, box entries,
## family, alias, and builder/material seams land;
## container numerics land, bool is not a number.
## Wrong-arity seams stay inert, junk shipped.
## Round 200: data/state/record/payload wrappers,
## flag-dict family titles, keyed/pair-entry boxes,
## wrapped catalog/alias caller vars, dict vectors
## with a missing component land; bool is not a
## number, numeric titles never stringify.

const METAL := Color(0.75, 0.77, 0.82)
const WOOD := Color(0.45, 0.3, 0.18)

## Example catalog: box parts are [size, offset from grip,
## colour]. Replace or extend via register(); nothing here
## is a game's real weapon list.
const EXAMPLE_CATALOG := {
	"Sword": {"style": "chop", "boxes": [
		[Vector3(0.06, 0.7, 0.1), Vector3(0, -0.36, 0), METAL]]},
	"Bow": {"style": "bow", "hand": "L", "boxes": [
		[Vector3(0.05, 0.05, 0.8), Vector3(0, -0.05, 0), WOOD]]},
	"Staff": {"style": "staff_thrust", "boxes": [
		[Vector3(0.06, 1.1, 0.06), Vector3(0, -0.4, 0),
			Color(0.5, 0.3, 0.9)]]},
	"Dagger": {"style": "stab", "boxes": [
		[Vector3(0.05, 0.35, 0.08), Vector3(0, -0.2, 0), METAL]]},
}

var shown: Variant = ""
var node: Variant = null
var quality: Variant = "ultra"
## Grip offset from the arm joint; adjusted by elbow/hand
## positions when the visual parents under the Hand.
var grip_offset: Variant = Vector3(0, -0.56, 0)
## Injected seams; leave invalid for box parts / plain albedo.
var detailed_builder: Variant = Callable()
var material_maker: Variant = Callable()

var _catalog: Variant = {}
var _aliases: Variant = {}
var _fade: Variant = 0.0


static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Variant, key: String) -> bool:
	if d is Dictionary:
		if d.has(key):
			return true
		for k in d:
			if _key_name(k) == _key_name(key):
				return true
	return false


## Exact key first, then padded/cased twins.
static func _lookup(d: Variant, key: String,
		fallback: Variant = null) -> Variant:
	if d is Dictionary:
		if d.has(key):
			return d[key]
		for k in d:
			if _key_name(k) == _key_name(key):
				return d[k]
	return fallback


## Text lands bare, single-wrapped, packed, pair,
## or keyed; junk, numbers, bool read empty.
static func _clean_title(title: Variant,
		depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(title) in [TYPE_STRING,
			TYPE_STRING_NAME]:
		return String(title).strip_edges() \
			.substr(0, 200)
	if title is PackedStringArray \
			and title.size() == 1:
		return _clean_title(title[0], depth + 1)
	if title is Array and title.size() == 1:
		return _clean_title(title[0], depth + 1)
	if title is Array and title.size() == 2 \
			and _key_name(title[0]) != "":
		return _clean_title(title[1], depth + 1)
	if title is Dictionary:
		for key in ["value", "data", "state",
				"record", "payload", "args",
				"params", "name", "title", "id",
				"weapon", "family", "style",
				"detailed_id", "hand", "quality",
				"tier", "side", "target", "alias",
				"canonical", "text", "accent",
				"color", "colour"]:
			if _has_key(title, key):
				return _clean_title(
					_lookup(title, key), depth + 1)
	return ""


static func _clean_text(value: Variant,
		fallback: String) -> String:
	var clean := _clean_title(value)
	return clean if clean != "" else fallback


static func _finite_vec(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) \
		and is_finite(v.z)


static func _callable_ok(v: Variant, arity: int) -> bool:
	return typeof(v) == TYPE_CALLABLE and v.is_valid() \
		and v.get_argument_count() == arity


## Generic wrappers land beside the caller's own
## keys: value/data/state/record/payload/args/params.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	var wraps: Array = keys + ["value", "data",
		"state", "record", "payload", "args",
		"params"]
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) in wraps:
		return _unwrap(v[1], keys, depth + 1)
	if v is Dictionary and v.size() == 1:
		for key in wraps:
			if _has_key(v, key):
				return _unwrap(_lookup(v, key),
					keys, depth + 1)
	return v

static func _callable_v(v: Variant,
		arity: int) -> Callable:
	var inner: Variant = _unwrap(v,
		["value", "callable", "builder", "maker",
			"detailed_builder", "material_maker",
			"hook"])
	return inner if _callable_ok(inner, arity) \
		else Callable()


static func _node_v(v: Variant) -> Variant:
	var inner: Variant = _unwrap(v,
		["value", "node", "root", "joint_root",
			"parent", "host"])
	if typeof(inner) == TYPE_OBJECT \
			and is_instance_valid(inner) \
			and inner is Node3D:
		return inner
	return null


static func _put(out: Dictionary, k: Variant,
		value: Variant) -> void:
	var norm := _key_name(k)
	if norm == "":
		return
	for old in out.keys():
		if _key_name(old) == norm:
			if typeof(k) in [TYPE_STRING,
					TYPE_STRING_NAME] \
					and String(k) == norm \
					and String(old) != norm:
				out.erase(old)
				out[k] = value
			return
	out[k] = value


## A table lands bare, wrapped, keyed, or as pair
## entries; a single pair only for known fields.
static func _dictv(v: Variant, known: Array = [],
		depth: int = 0) -> Dictionary:
	if depth > 4:
		return {}
	if v is Dictionary:
		if v.size() == 1:
			for key in ["value", "opts", "options",
					"spec", "overrides", "row",
					"entry", "item", "data", "state",
					"record", "payload", "args",
					"params", "config", "box",
					"part"]:
				if _has_key(v, key):
					var inner: Variant = _lookup(v, key)
					if inner is Dictionary \
							or inner is Array:
						return _dictv(inner, known,
							depth + 1)
		return v
	if v is Array:
		if v.size() == 1 and (v[0] is Dictionary
				or v[0] is Array):
			return _dictv(v[0], known, depth + 1)
		if v.size() == 2 \
				and _key_name(v[0]) in known:
			return {v[0]: v[1]}
		var pairs: bool = not v.is_empty()
		for entry in v:
			if not (entry is Array) \
					or entry.size() < 2 \
					or _key_name(entry[0]) == "":
				pairs = false
		if pairs:
			var out := {}
			for entry in v:
				_put(out, entry[0], entry[1])
			return out
	return {}


## Bool is not a number; string/container numbers
## land.
static func _num(v: Variant, fallback: float,
		depth: int = 0) -> float:
	if depth > 4:
		return fallback
	if typeof(v) == TYPE_BOOL:
		return fallback
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(v)):
		return float(v)
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var text := String(v).strip_edges()
		if text.is_valid_float() \
				and is_finite(text.to_float()):
			return text.to_float()
		return fallback
	if v is PackedFloat32Array \
			or v is PackedFloat64Array \
			or v is PackedInt32Array \
			or v is PackedInt64Array \
			or v is PackedByteArray:
		return _num(Array(v), fallback, depth + 1)
	if v is Array and v.size() == 1:
		return _num(v[0], fallback, depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _num(v[1], fallback, depth + 1)
	if v is Dictionary:
		for key in ["value", "data", "state",
				"amount", "count", "n", "fade",
				"budget", "budget_mb", "mb",
				"alpha", "a", "x", "y", "z",
				"r", "g", "b"]:
			if _has_key(v, key):
				return _num(_lookup(v, key),
					fallback, depth + 1)
	return fallback
static func _vec3(v: Variant, fallback: Vector3,
		depth: int = 0) -> Vector3:
	if depth > 4:
		return fallback
	if v is Vector3 and _finite_vec(v):
		return v
	if v is Vector3i:
		return Vector3(v)
	if v is Vector2 and is_finite(v.x) \
			and is_finite(v.y):
		return Vector3(v.x, v.y, 0.0)
	if v is Vector2i:
		return Vector3(v.x, v.y, 0.0)
	if v is Array and v.size() == 1:
		return _vec3(v[0], fallback, depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _vec3(v[1], fallback, depth + 1)
	if v is Array or v is PackedFloat32Array \
			or v is PackedFloat64Array \
			or v is PackedInt32Array \
			or v is PackedInt64Array:
		if v.size() >= 3:
			var parts := [_num(v[0], NAN),
				_num(v[1], NAN), _num(v[2], NAN)]
			if is_finite(parts[0]) \
					and is_finite(parts[1]) \
					and is_finite(parts[2]):
				return Vector3(parts[0], parts[1],
					parts[2])
		return fallback
	if v is Dictionary:
		if _has_key(v, "x") or _has_key(v, "y") \
				or _has_key(v, "z"):
			# A missing component reads the fallback
			# component; a junk component refuses.
			var parts := [
				_num(_lookup(v, "x"), NAN) \
					if _has_key(v, "x") else fallback.x,
				_num(_lookup(v, "y"), NAN) \
					if _has_key(v, "y") else fallback.y,
				_num(_lookup(v, "z"), NAN) \
					if _has_key(v, "z") else fallback.z]
			if is_finite(parts[0]) \
					and is_finite(parts[1]) \
					and is_finite(parts[2]):
				return Vector3(parts[0], parts[1],
					parts[2])
			return fallback
		for key in ["value", "offset", "size",
				"position", "grip_offset", "vec"]:
			if _has_key(v, key):
				return _vec3(_lookup(v, key),
					fallback, depth + 1)
	return fallback
static func _color(v: Variant, fallback: Color,
		depth: int = 0) -> Color:
	if depth > 4:
		return fallback
	if v is Color and is_finite(v.r) \
			and is_finite(v.g) and is_finite(v.b) \
			and is_finite(v.a):
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var text := _clean_title(v)
		if text != "":
			return Color.from_string(text, fallback)
		return fallback
	if v is Vector3 and _finite_vec(v):
		return Color(clampf(v.x, 0.0, 1.0),
			clampf(v.y, 0.0, 1.0),
			clampf(v.z, 0.0, 1.0))
	if v is Vector4 and is_finite(v.x) \
			and is_finite(v.y) and is_finite(v.z) \
			and is_finite(v.w):
		return Color(clampf(v.x, 0.0, 1.0),
			clampf(v.y, 0.0, 1.0),
			clampf(v.z, 0.0, 1.0),
			clampf(v.w, 0.0, 1.0))
	if v is Array and v.size() == 1:
		return _color(v[0], fallback, depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _color(v[1], fallback, depth + 1)
	if v is Array or v is PackedFloat32Array \
			or v is PackedFloat64Array \
			or v is PackedInt32Array \
			or v is PackedInt64Array:
		if v.size() >= 3:
			var parts := [_num(v[0], NAN),
				_num(v[1], NAN), _num(v[2], NAN)]
			if is_finite(parts[0]) \
					and is_finite(parts[1]) \
					and is_finite(parts[2]):
				var alpha := _num(v[3], 1.0) \
					if v.size() >= 4 else 1.0
				return Color(
					clampf(parts[0], 0.0, 1.0),
					clampf(parts[1], 0.0, 1.0),
					clampf(parts[2], 0.0, 1.0),
					clampf(alpha, 0.0, 1.0))
		return fallback
	if v is Dictionary:
		if _has_key(v, "r") or _has_key(v, "g") \
				or _has_key(v, "b"):
			var parts := [
				_num(_lookup(v, "r"), NAN) \
					if _has_key(v, "r") else 0.0,
				_num(_lookup(v, "g"), NAN) \
					if _has_key(v, "g") else 0.0,
				_num(_lookup(v, "b"), NAN) \
					if _has_key(v, "b") else 0.0]
			if is_finite(parts[0]) \
					and is_finite(parts[1]) \
					and is_finite(parts[2]):
				var alpha := _num(
					_lookup(v, "a",
						_lookup(v, "alpha")), 1.0)
				return Color(
					clampf(parts[0], 0.0, 1.0),
					clampf(parts[1], 0.0, 1.0),
					clampf(parts[2], 0.0, 1.0),
					clampf(alpha, 0.0, 1.0))
			return fallback
		for key in ["value", "data", "state",
				"accent", "color", "colour"]:
			if _has_key(v, key):
				return _color(_lookup(v, key),
					fallback, depth + 1)
		return fallback
	var n := _num(v, NAN)
	if is_finite(n):
		var iv := int(n)
		return Color8((iv >> 16) & 0xFF,
			(iv >> 8) & 0xFF, iv & 0xFF)
	return fallback
## Spec keys normalize (padded/StringName, lowercased)
## first-wins; junk specs read as empty.
static func _spec_dict(spec: Variant) -> Dictionary:
	var clean: Dictionary = {}
	var table := _dictv(spec,
		["style", "detailed_id", "hand", "boxes"])
	# Exact normalized keys first, then padded/cased
	# twins first-wins.
	for pass_exact in [true, false]:
		for raw_key in table:
			var key := _key_name(raw_key)
			if key == "" or clean.has(key):
				continue
			var is_exact := typeof(raw_key) in [
				TYPE_STRING, TYPE_STRING_NAME] \
				and String(raw_key) == key
			if is_exact != pass_exact:
				continue
			var value: Variant = table[raw_key]
			if value is Dictionary or value is Array:
				value = value.duplicate(true)
			clean[key] = value
	return clean


static func _title_rows(v: Variant,
		depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is Array:
		if v.size() == 1 and (v[0] is Array
				or v[0] is PackedStringArray
				or v[0] is Dictionary):
			return _title_rows(v[0], depth + 1)
		if v.size() == 2 and _key_name(v[0]) in [
				"titles", "names", "value", "data",
				"state", "items", "rows"] \
				and (v[1] is Array
					or v[1] is PackedStringArray
					or v[1] is Dictionary):
			return _title_rows(v[1], depth + 1)
		return v
	if v is PackedStringArray:
		return Array(v)
	if v is Dictionary:
		for key in ["titles", "names", "value",
				"data", "state", "record",
				"payload", "items", "rows"]:
			if _has_key(v, key):
				return _title_rows(_lookup(v, key),
					depth + 1)
		# Flag dict: titles are the keys. A keyed
		# map of titles reads its values.
		if not v.is_empty():
			var flags: bool = true
			for k in v:
				if typeof(v[k]) not in [
						TYPE_BOOL, TYPE_NIL]:
					flags = false
			return v.keys() if flags else v.values()
		var named := _clean_title(v)
		return [named] if named != "" else []
	var single := _clean_title(v)
	return [single] if single != "" else []

## A caller-var table lands bare, wrapped, or as
## pair entries; junk reads empty.
func _table_var(v: Variant) -> Dictionary:
	# A one-row pair-entry list is a table, not a
	# wrapper around its only row.
	if v is Array and not v.is_empty():
		var pairs: bool = true
		for entry in v:
			if not (entry is Array) \
					or entry.size() < 2 \
					or _key_name(entry[0]) == "":
				pairs = false
		if pairs:
			var out := {}
			for entry in v:
				_put(out, entry[0], entry[1])
			return out
	var inner: Variant = _unwrap(v,
		["catalog", "aliases", "table"])
	if inner is Dictionary:
		return inner
	if inner is Array:
		return _dictv(inner)
	return {}


func _catalog_dict() -> Dictionary:
	_catalog = _table_var(_catalog)
	return _catalog


func _aliases_dict() -> Dictionary:
	_aliases = _table_var(_aliases)
	return _aliases

func _shown_title() -> String:
	return _clean_title(shown)


func _quality_now() -> String:
	var clean := _clean_title(quality).to_lower().substr(0, 64)
	return clean if clean != "" else "ultra"


func _live_node() -> Node3D:
	var live: Variant = _node_v(node)
	return live if live != null else null


func _fade_now() -> float:
	return clampf(_num(_fade, 0.0), 0.0, 1.0)


func _grip_now() -> Vector3:
	return _vec3(grip_offset, Vector3(0, -0.56, 0))


func _catalog_key(title: Variant) -> String:
	var clean := _clean_title(title).to_lower()
	if clean == "":
		return ""
	for key in _catalog_dict():
		if _clean_title(key).to_lower() == clean:
			return _clean_title(key)
	return ""


func _alias_key(title: Variant) -> String:
	var clean := _clean_title(title).to_lower()
	if clean == "":
		return ""
	for key in _aliases_dict():
		if _clean_title(key).to_lower() == clean:
			return _clean_title(key)
	return ""
func _init() -> void:
	for title in EXAMPLE_CATALOG:
		_catalog[title] = (EXAMPLE_CATALOG[title] as Dictionary) \
			.duplicate(true)


## Register (or replace) one catalog title. Spec keys, all
## optional: style (String), detailed_id (String), hand
## ("L"/"R"), boxes (Array of [size, offset, colour] arrays
## or {"size":..., "offset":..., "color":...} dicts).
func register(title: Variant, spec: Variant = {}) -> void:
	var clean := _clean_title(title)
	if clean == "":
		return
	var existing := _catalog_key(clean)
	if existing != "" and existing != clean:
		_catalog_dict().erase(existing)
	_catalog_dict()[clean] = _spec_dict(spec)


func register_alias(alias: Variant, canonical: Variant,
		overrides: Variant = {}) -> void:
	var clean_alias := _clean_title(alias)
	var clean_target := _clean_title(canonical)
	if clean_alias == "" or clean_target == "" \
			or clean_alias.to_lower() == clean_target.to_lower():
		return
	var existing := _alias_key(clean_alias)
	if existing != "" and existing != clean_alias:
		_aliases_dict().erase(existing)
	_aliases_dict()[clean_alias] = {"target": clean_target,
		"overrides": _spec_dict(overrides)}


func register_family(canonical: Variant,
		titles: Variant) -> void:
	for title in _title_rows(titles):
		if _clean_title(title) != "":
			register_alias(title, canonical)
## Canonical title an alias chain lands on, or the title
## itself when it is registered or unknown. A cycle
## returns the original title (unknown, so it punches).
func resolve_title(title: Variant) -> String:
	var seen := {}
	var current := _clean_title(title)
	while _catalog_key(current) == "" \
			and _alias_key(current) != "":
		var key := _alias_key(current)
		if seen.has(key.to_lower()):
			return _clean_title(title)
		seen[key.to_lower()] = true
		var entry: Variant = _aliases_dict().get(key, {})
		var entry_table := _dictv(entry,
			["target", "overrides"])
		if not entry_table.is_empty():
			entry = entry_table
		current = _clean_title(_lookup(entry, "target", entry))
		if current == "":
			return _clean_title(title)
	var found := _catalog_key(current)
	return found if found != "" else current


func has_title(title: Variant) -> bool:
	return _catalog_dict().has(resolve_title(title))


func catalog_titles() -> Array:
	var titles: Array = []
	for key in _catalog_dict():
		var clean := _clean_title(key)
		if clean != "":
			titles.append(clean)
	titles.sort()
	return titles


func alias_titles() -> Array:
	var titles: Array = []
	for key in _aliases_dict():
		var clean := _clean_title(key)
		if clean != "":
			titles.append(clean)
	titles.sort()
	return titles


## Spec for a title with alias overrides merged over the
## family spec, nearest alias winning. {} when unknown
## or the alias chain cycles.
func _spec_for(title: Variant) -> Dictionary:
	var chain: Array = []
	var seen := {}
	var current := _clean_title(title)
	while _catalog_key(current) == "" \
			and _alias_key(current) != "":
		var key := _alias_key(current)
		if seen.has(key.to_lower()):
			return {}
		seen[key.to_lower()] = true
		var entry: Variant = _aliases_dict().get(key, {})
		var entry_table := _dictv(entry,
			["target", "overrides"])
		if not entry_table.is_empty():
			entry = entry_table
		chain.append(_spec_dict(_lookup(entry, "overrides", {})))
		current = _clean_title(_lookup(entry, "target", entry))
		if current == "":
			return {}
	var found := _catalog_key(current)
	if found == "":
		return {}
	var spec := _spec_dict(_catalog_dict().get(found, {}))
	for i in range(chain.size() - 1, -1, -1):
		for key in chain[i]:
			spec[key] = chain[i][key]
	return spec
func style_for(title: Variant) -> String:
	return _clean_text(_lookup(_spec_for(title), "style",
		"punch"), "punch").to_lower()


func detailed_id(title: Variant) -> String:
	return _clean_text(_lookup(_spec_for(title),
		"detailed_id", ""), "")


func hand_side(title: Variant) -> String:
	var hand := _clean_text(_lookup(_spec_for(title),
		"hand", ""), "").to_upper()
	if hand == "L" or hand == "R":
		return hand
	return "L" if style_for(title) == "bow" else "R"


## Junk seams are inert: a wrong-arity or junk builder
## keeps the previous seam, an explicit invalid
## Callable clears it.
func set_detailed_builder(builder: Variant) -> void:
	var fn := _callable_v(builder, 2)
	if fn.is_valid():
		detailed_builder = fn
	elif typeof(_unwrap(builder,
			["value", "callable", "builder"])) \
			== TYPE_CALLABLE and not _unwrap(builder,
			["value", "callable", "builder"]).is_valid():
		detailed_builder = Callable()


func set_material_maker(maker: Variant) -> void:
	var fn := _callable_v(maker, 1)
	if fn.is_valid():
		material_maker = fn
	elif typeof(_unwrap(maker,
			["value", "callable", "maker"])) \
			== TYPE_CALLABLE and not _unwrap(maker,
			["value", "callable", "maker"]).is_valid():
		material_maker = Callable()


func set_quality(q: Variant) -> void:
	var clean := _clean_title(q).to_lower().substr(0, 64)
	if clean == "" or clean == _quality_now():
		quality = _quality_now()
		return
	quality = clean
	shown = ""  # force rebuild at the new tier on next show


func set_fade(fade: Variant) -> void:
	fade = _unwrap(fade, ["value", "fade"])
	if typeof(fade) == TYPE_FLOAT and is_inf(fade):
		_fade = 1.0 if fade > 0.0 else 0.0
		_apply_fade()
		return
	var value := _num(fade, NAN)
	if is_nan(value):
		_fade = _fade_now()
		return
	_fade = clampf(value, 0.0, 1.0)
	_apply_fade()


func fade() -> float:
	return _fade_now()


func clear() -> void:
	var live := _live_node()
	if live != null:
		live.queue_free()
	node = null
	shown = ""
## Show title in the hand under joint_root (the node carrying
## ArmL/ArmR). Same title already shown is a no-op. Returns
## the held node, or null for fists / unknown / no arm.
func show(joint_root: Variant, title: Variant) -> Variant:
	var clean := _clean_title(title)
	if clean == _shown_title():
		var live := _live_node()
		if live != null or node == null \
				or typeof(node) != TYPE_OBJECT:
			return live
	clear()
	shown = clean
	if clean == "" or clean.to_lower() == "fists":
		return null
	joint_root = _node_v(joint_root)
	if joint_root == null:
		return null
	var arm := joint_root.get_node_or_null(
		"Arm" + hand_side(clean)) as Node3D
	if arm == null:
		return null
	# Jointed rigs: parent to the Hand so the weapon follows
	# elbow bend. Primitive rigs keep the arm placement.
	var grip: Node3D = arm
	var offset := _grip_now()
	var elbow := arm.get_node_or_null("Elbow") as Node3D
	if elbow != null:
		var hand := elbow.get_node_or_null("Hand") as Node3D
		if hand != null:
			grip = hand
			offset -= elbow.position + hand.position
	if not _finite_vec(offset):
		offset = Vector3(0, -0.56, 0)
	var id := detailed_id(clean)
	var builder_fn := _callable_v(detailed_builder, 2)
	if id != "" and builder_fn.is_valid():
		var built: Variant = _node_v(
			builder_fn.call(id, _quality_now()))
		if built != null \
				and built.get_parent() == null \
				and built != joint_root and built != grip:
			node = built
			# Detailed meshes are authored grip-at-origin;
			# same grip spot, now under the Hand.
			node.position = offset
			grip.add_child(node)
	if _live_node() == null:
		var rows := _box_rows(_lookup(_spec_for(clean),
			"boxes", []))
		if not rows.is_empty():
			node = Node3D.new()
			node.name = "Held_" + clean.replace(" ", "_")
			node.position = offset
			grip.add_child(node)
			for part in rows:
				node.add_child(_box_part(part))
	_apply_fade()
	return _live_node()


static func _vec_like(v: Variant,
		depth: int = 0) -> bool:
	if depth > 4:
		return false
	if v is Vector3 or v is Vector3i or v is Vector2 \
			or v is Vector2i:
		return true
	if v is Array and v.size() == 1:
		return _vec_like(v[0], depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _vec_like(v[1], depth + 1)
	if v is Array or v is PackedFloat32Array \
			or v is PackedFloat64Array \
			or v is PackedInt32Array \
			or v is PackedInt64Array:
		return v.size() >= 2 \
			and is_finite(_num(v[0], NAN)) \
			and is_finite(_num(v[1], NAN))
	if v is Dictionary:
		if is_finite(_num(_lookup(v, "x"), NAN)) \
				and is_finite(_num(_lookup(v, "y"),
					NAN)):
			return true
		for key in ["value", "offset", "size",
				"position", "vec"]:
			if _has_key(v, key):
				return _vec_like(_lookup(v, key),
					depth + 1)
	return false


static func _color_like(v: Variant,
		depth: int = 0) -> bool:
	if depth > 4:
		return false
	if v == null or v is Color or v is Vector3 \
			or v is Vector4 or v is String \
			or v is StringName:
		return true
	if v is Array and v.size() == 1:
		return _color_like(v[0], depth + 1)
	if v is Array and v.size() == 2 \
			and _key_name(v[0]) != "":
		return _color_like(v[1], depth + 1)
	if v is Array or v is PackedFloat32Array \
			or v is PackedFloat64Array \
			or v is PackedInt32Array \
			or v is PackedInt64Array:
		return v.size() >= 3 \
			and is_finite(_num(v[0], NAN)) \
			and is_finite(_num(v[1], NAN)) \
			and is_finite(_num(v[2], NAN))
	if v is Dictionary:
		if is_finite(_num(_lookup(v, "r"), NAN)):
			return true
		for key in ["value", "color", "colour"]:
			if _has_key(v, key):
				return _color_like(_lookup(v, key),
					depth + 1)
	return false
## One box dict, one [size, offset, colour] part, or a
## list of parts. A single part may spell its vectors as
## arrays/dicts and its colour as a name/array/dict; a
## list of three parts never reads as one part because a
## part row is not vec-like.
static func _box_rows(raw: Variant,
		depth: int = 0) -> Array:
	if depth > 4:
		return []
	if raw is Dictionary:
		for key in ["boxes", "parts", "value",
				"data", "state", "record",
				"payload", "items", "rows"]:
			if _has_key(raw, key):
				var inner: Variant = _lookup(raw, key)
				if inner is Array \
						or inner is Dictionary:
					return _box_rows(inner,
						depth + 1)
		# Keyed parts: values are the parts, unless
		# this dict is one box itself.
		if not raw.is_empty() \
				and not _has_key(raw, "size") \
				and not _has_key(raw, "offset") \
				and not _has_key(raw, "color") \
				and not _has_key(raw, "colour"):
			var keyed: bool = true
			for k in raw:
				if not (raw[k] is Dictionary
						or raw[k] is Array):
					keyed = false
			if keyed:
				return raw.values()
		return [raw]
	if raw is Array:
		if raw.size() == 3 and _vec_like(raw[0]) \
				and _vec_like(raw[1]) \
				and _color_like(raw[2]):
			return [raw]
		# Pair entries: [name, part] rows read the
		# parts; size/offset/color rows are one box.
		var entries: bool = not raw.is_empty()
		for entry in raw:
			if not (entry is Array) \
					or entry.size() != 2 \
					or _key_name(entry[0]) == "" \
					or _key_name(entry[0]) in [
						"size", "offset", "color",
						"colour"] \
					or not (entry[1] is Dictionary
						or entry[1] is Array):
				entries = false
		if entries:
			var parts: Array = []
			for entry in raw:
				parts.append(entry[1])
			return parts
		var pair_box: bool = not raw.is_empty()
		for entry in raw:
			if not (entry is Array) \
					or entry.size() < 2 \
					or _key_name(entry[0]) not in [
						"size", "offset", "color",
						"colour"]:
				pair_box = false
		if pair_box:
			return [_dictv(raw,
				["size", "offset", "color",
					"colour"])]
		if raw.size() == 1 and (raw[0] is Array
				or raw[0] is Dictionary):
			return _box_rows(raw[0], depth + 1)
		return raw
	return []

func _box_part(part: Variant) -> MeshInstance3D:
	var raw_size: Variant = null
	var raw_offset: Variant = null
	var raw_color: Variant = null
	var part_dict := _dictv(part,
		["size", "offset", "color", "colour"])
	if not part_dict.is_empty():
		part = part_dict
	if part is Array:
		if part.size() >= 1:
			raw_size = part[0]
		if part.size() >= 2:
			raw_offset = part[1]
		if part.size() >= 3:
			raw_color = part[2]
	elif part is Dictionary:
		raw_size = _lookup(part, "size", null)
		raw_offset = _lookup(part, "offset", null)
		raw_color = _lookup(part, "color", null)
		if raw_color == null:
			raw_color = _lookup(part, "colour", null)
	var raw_vec := _vec3(raw_size, Vector3(0.1, 0.1, 0.1))
	var size := Vector3(clampf(absf(raw_vec.x), 0.001, 10.0),
		clampf(absf(raw_vec.y), 0.001, 10.0),
		clampf(absf(raw_vec.z), 0.001, 10.0))
	var offset := _vec3(raw_offset, Vector3.ZERO) \
		.limit_length(10.0)
	var color := _color(raw_color, METAL)
	var mesh_node := MeshInstance3D.new()
	mesh_node.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := BoxMesh.new()
	box.size = size
	mesh_node.mesh = box
	mesh_node.position = offset
	mesh_node.material_override = _material_for(color)
	return mesh_node


func _material_for(color: Variant) -> Material:
	var clean := _color(color, METAL)
	var maker_fn := _callable_v(material_maker, 1)
	if maker_fn.is_valid():
		var made: Variant = _unwrap(
			maker_fn.call(clean),
			["value", "material"])
		if typeof(made) == TYPE_OBJECT \
				and is_instance_valid(made) and made is Material:
			return made
	var material := StandardMaterial3D.new()
	material.albedo_color = clean
	return material


func _apply_fade() -> void:
	var live := _live_node()
	if live == null:
		return
	var fade_value := _fade_now()
	var stack: Array = [live]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mesh := n as MeshInstance3D
			mesh.transparency = fade_value
			if fade_value > 0.0:
				if not mesh.has_meta("held_orig_mat"):
					mesh.set_meta("held_orig_mat",
						mesh.material_override)
					mesh.set_meta("held_orig_shadow",
						mesh.cast_shadow)
					var orig: Material = mesh.material_override
					if orig is BaseMaterial3D:
						var dup := (orig as BaseMaterial3D) \
							.duplicate() as BaseMaterial3D
						dup.transparency = \
							BaseMaterial3D.TRANSPARENCY_ALPHA
						dup.albedo_color.a = 1.0 - fade_value
						mesh.material_override = dup
				mesh.cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif mesh.has_meta("held_orig_mat"):
				var orig_meta: Variant = mesh.get_meta(
					"held_orig_mat")
				mesh.material_override = orig_meta \
					if orig_meta == null \
					or (typeof(orig_meta) == TYPE_OBJECT
						and is_instance_valid(orig_meta)
						and orig_meta is Material) else null
				mesh.cast_shadow = clampi(int(_num(mesh.get_meta(
					"held_orig_shadow",
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON),
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON)),
					0, 3)
				mesh.remove_meta("held_orig_mat")
				mesh.remove_meta("held_orig_shadow")
		for child in n.get_children():
			stack.append(child)
