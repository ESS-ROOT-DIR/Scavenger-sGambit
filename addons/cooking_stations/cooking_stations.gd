class_name CookingStationsToolkit
extends RefCounted
## Cooking yard: a grill, a cauldron, and a brick
## oven in an arc under a grass-roof hut, sitting
## logs in front, torches at the edges. Action
## stations; recipes are not gated by any forge,
## cooking lives here from day one.
##
## Caller owns panels and economy. This module
## owns where the stations stand, what they look
## like, which station a recipe kind belongs to,
## and the fire/bubble idle animation. Titles,
## icons, kind routing, spread, and range are
## caller vars with shipped defaults.
## Install: one preload line; delete to uninstall.
## Kinds/stations/keys normalize (padded/StringName
## match clean); junk reads defaults, numbers cap.

## Round 144: entry points and caller vars take
## Variant (typed args script-errored on junk and
## aborted the caller), bool is not spread/
## range/yaw/time, junk tables/colors read shipped,
## Vector3/int spots land,
## wrong-arity hooks inert.
## Round 183: string/container spread, bow, range,
## yaw, time, and flame numerics land; wrapped
## kind/station/tables/parent/spots/hooks/refs and
## array/dict/string vector and color shapes land;
## bool is not a number, junk still shipped/inert.
var order: Variant = ["grill", "cauldron", "oven"]
var titles: Variant = {"grill": "Grill",
	"cauldron": "Tiki Cauldron", "oven": "Brick Oven"}
var icons: Variant = {"grill": "🔥", "cauldron": "🗿",
	"oven": "🧱"}
var action_range: Variant = 2.8
## Arc under the hut roof: cauldron centerpiece,
## grill and oven flanking a step toward the yard
## front, all inside the roof footprint.
var spread: Variant = 3.4
var arc_bow: Variant = 0.8
var kind_to_station: Variant = {"elixir": "cauldron"}
var default_station: Variant = "oven"
var prompt_action_word: Variant = "Action"

## Which station cooks a recipe kind, from the
## caller kind_to_station table. Unknown kinds
## fall back to default_station so a new recipe
## is never uncookable.
const MAX_POS := 1000000.0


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
		for key in ["value", "count", "n", "amount", "spread",
				"range", "bow", "yaw", "time",
				"phase", "speed", "lean", "base_y"]:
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
		for key in ["value", "name", "id", "kind", "station",
				"title", "text", "word"]:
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
static func _clean(v: Variant) -> String:
	return _textv(v)


static func _clean_list(v: Variant) -> Array:
	var out: Array = []
	for item in _listv(v):
		var s := _clean(item)
		if s != "" and s not in out:
			out.append(s)
	return out


static func _num(v: Variant, fallback: float,
		lo: float, hi: float) -> float:
	var value := _numv(v)
	if is_nan(value):
		return fallback
	return clampf(value, lo, hi)


static func _table_get(table: Variant,
		key: String) -> Variant:
	table = _tablev(table, ["table", "spots",
		"titles", "icons", "value"])
	if table is Dictionary:
		return _fetch(table, key)
	return null


## Ground vectors land as Vector2/3 (int too), channel
## arrays, x/y or x/z dicts, comma text, or wrapped.
static func _vec_or_null(v: Variant,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Vector2 or v is Vector2i:
		return Vector2(_num(v.x, 0.0, -MAX_POS, MAX_POS),
			_num(v.y, 0.0, -MAX_POS, MAX_POS))
	if v is Vector3 or v is Vector3i:
		return Vector2(_num(v.x, 0.0, -MAX_POS, MAX_POS),
			_num(v.z, 0.0, -MAX_POS, MAX_POS))
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _vec_or_null(Array(v), depth + 1)
	if v is Array:
		if v.size() == 1:
			return _vec_or_null(v[0], depth + 1)
		if v.size() == 2:
			return Vector2(
				_num(v[0], 0.0, -MAX_POS, MAX_POS),
				_num(v[1], 0.0, -MAX_POS, MAX_POS))
		if v.size() == 3:
			return Vector2(
				_num(v[0], 0.0, -MAX_POS, MAX_POS),
				_num(v[2], 0.0, -MAX_POS, MAX_POS))
		return null
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).strip_edges() \
			.trim_prefix("(").trim_suffix(")") \
			.split(",")
		if parts.size() in [2, 3] \
				and _numv(parts[0]) == _numv(parts[0]):
			return _vec_or_null(Array(parts),
				depth + 1)
		return null
	if v is Dictionary:
		for key in ["spot", "pos", "position", "value"]:
			if _has_key(v, key):
				return _vec_or_null(_fetch(v, key),
					depth + 1)
		if _has_key(v, "x"):
			var y_key := "z" if _has_key(v, "z") else "y"
			return Vector2(
				_num(_fetch(v, "x"), 0.0,
					-MAX_POS, MAX_POS),
				_num(_fetch(v, y_key), 0.0,
					-MAX_POS, MAX_POS))
		if v.size() == 1:
			return _vec_or_null(v.values()[0],
				depth + 1)
	return null


static func _is_vec(v: Variant) -> bool:
	return _vec_or_null(v) != null


static func _vec2(v: Variant) -> Vector2:
	var parsed: Variant = _vec_or_null(v)
	return parsed if parsed is Vector2 else Vector2.ZERO


static func _vec3_or_null(v: Variant) -> Variant:
	if v is Vector3 or v is Vector3i:
		return Vector3(_num(v.x, 0.0, -MAX_POS, MAX_POS),
			_num(v.y, 0.0, -MAX_POS, MAX_POS),
			_num(v.z, 0.0, -MAX_POS, MAX_POS))
	if v is Array and v.size() == 3:
		return Vector3(
			_num(v[0], 0.0, -MAX_POS, MAX_POS),
			_num(v[1], 0.0, -MAX_POS, MAX_POS),
			_num(v[2], 0.0, -MAX_POS, MAX_POS))
	if v is Dictionary and _has_key(v, "x"):
		return Vector3(
			_num(_fetch(v, "x"), 0.0, -MAX_POS, MAX_POS),
			_num(_fetch(v, "y"), 0.0, -MAX_POS, MAX_POS),
			_num(_fetch(v, "z"), 0.0, -MAX_POS, MAX_POS))
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).strip_edges() \
			.trim_prefix("(").trim_suffix(")") \
			.split(",")
		if parts.size() == 3:
			return _vec3_or_null(Array(parts))
	if v is Array and v.size() == 1:
		return _vec3_or_null(v[0])
	return null


static func _chan(v: Variant, fallback := 0.0) -> float:
	var value := _numv(v)
	if not is_finite(value):
		return fallback
	return clampf(value, 0.0, 1.0)
## Colors land as Color, named/hex/comma text,
## channel arrays, or keyed channels; junk channels
## read zero (alpha one), junk shapes shipped.
static func _colorv(raw: Variant,
		fallback: Color) -> Color:
	if raw is Color:
		var c: Color = raw
		return Color(_chan(c.r), _chan(c.g),
			_chan(c.b), _chan(c.a, 1.0))
	if typeof(raw) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(raw).strip_edges()
		if "," in s:
			var parts := s.trim_prefix("(") \
				.trim_suffix(")").split(",")
			if parts.size() in [3, 4]:
				return _colorv(Array(parts), fallback)
			return fallback
		return Color.from_string(s, fallback)
	if raw is PackedFloat64Array \
			or raw is PackedFloat32Array \
			or raw is PackedInt64Array \
			or raw is PackedInt32Array:
		return _colorv(Array(raw), fallback)
	if raw is Array:
		if raw.size() == 1:
			return _colorv(raw[0], fallback)
		if raw.size() in [3, 4]:
			return Color(_chan(_numv(raw[0])),
				_chan(_numv(raw[1])),
				_chan(_numv(raw[2])),
				_chan(_numv(raw[3]), 1.0)
				if raw.size() == 4 else 1.0)
		return fallback
	if raw is Dictionary:
		for key in ["color", "value"]:
			if _has_key(raw, key):
				return _colorv(_fetch(raw, key),
					fallback)
		if _has_key(raw, "r") or _has_key(raw, "red"):
			return Color(
				_chan(_numv(_fetch(raw, "r",
					_fetch(raw, "red")))),
				_chan(_numv(_fetch(raw, "g",
					_fetch(raw, "green")))),
				_chan(_numv(_fetch(raw, "b",
					_fetch(raw, "blue")))),
				_chan(_numv(_fetch(raw, "a",
					_fetch(raw, "alpha", 1.0))), 1.0))
	return fallback
static func _color(c: Variant,
		fallback := Color.WHITE) -> Color:
	return _colorv(c, fallback)


static func _fn(raw: Variant, want: int) -> Callable:
	raw = _unwrap(raw, ["callable", "fn", "value",
		"hook"])
	return raw if typeof(raw) == TYPE_CALLABLE \
		and raw.is_valid() \
		and raw.get_argument_count() == want \
		else Callable()


## Animate entries land as a list, a single entry
## dict, or a wrapped list.
static func _entries(v: Variant) -> Array:
	if v is Array:
		if v.size() == 1 and v[0] is Array:
			return v[0]
		return v
	if v is Dictionary:
		if _has_key(v, "node"):
			return [v]
		for key in ["flames", "bubbles", "lights",
				"value"]:
			if _has_key(v, key):
				return _entries(_fetch(v, key))
		if v.size() == 1:
			return _entries(v.values()[0])
	return []
func _order() -> Array:
	if order is Array or order is Dictionary \
			or typeof(order) in [TYPE_STRING,
				TYPE_STRING_NAME]:
		var cleaned := _clean_list(order)
		return cleaned if not cleaned.is_empty() \
			or order is Array \
			else ["grill", "cauldron", "oven"]
	return ["grill", "cauldron", "oven"]


func _ground(ground_y: Variant, id: String,
		spot: Vector2) -> float:
	var fn := _fn(ground_y, 2)
	if fn.is_valid():
		return _num(fn.call(id, spot), 0.0,
			-MAX_POS, MAX_POS)
	return 0.0


func station_for_kind(kind: Variant) -> String:
	var raw_table: Variant = _tablev(kind_to_station,
		["table", "value"])
	var table: Variant = raw_table \
		if raw_table is Dictionary \
		else {"elixir": "cauldron"}
	var routed := _clean(_table_get(table, _clean(kind)))
	if routed != "":
		return routed
	var fallback := _clean(default_station)
	return fallback if fallback != "" else "oven"

## Station ground spots (Vector2 xz) for a yard
## centered at yard_at whose front faces facing_dir
## (toward spawn; zero falls back to -z). Cauldron
## on the anchor,
## grill left and oven right seen from the front.
func positions(yard_at: Variant,
		facing_dir: Variant) -> Dictionary:
	yard_at = _vec2(yard_at)
	var dir := _vec2(facing_dir).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(0, -1)
	var perp := Vector2(-dir.y, dir.x)
	var clean_spread := _num(spread, 3.4, 0.0, 1000.0)
	var clean_bow := _num(arc_bow, 0.8, -1000.0, 1000.0)
	return {"grill": yard_at + perp * clean_spread
			+ dir * clean_bow,
		"cauldron": yard_at,
		"oven": yard_at - perp * clean_spread
			+ dir * clean_bow}

## Nearest station within action_range of a ground
## point, or "" when none. Pure: the farm asks every
## Action press and every prompt refresh.
func nearest(at: Variant, spots: Variant) -> String:
	var point: Vector2 = _vec2(at) if _is_vec(at) \
		else Vector2.ZERO
	var best := ""
	var bd := _num(action_range, 2.8, 0.0, 1000.0)
	for id in _order():
		var spot: Variant = _table_get(spots, id)
		if not _is_vec(spot):
			continue
		var d := point.distance_to(_vec2(spot))
		if d < bd:
			bd = d
			best = id
	return best

func prompt_for(station_id: Variant) -> String:
	var id := _clean(station_id)
	if id == "":
		return ""
	var raw_titles: Variant = _tablev(titles,
		["titles", "table", "value"])
	var title_table: Variant = raw_titles \
		if raw_titles is Dictionary \
		else {"grill": "Grill",
			"cauldron": "Tiki Cauldron", "oven": "Brick Oven"}
	var raw_icons: Variant = _tablev(icons,
		["icons", "table", "value"])
	var icon_table: Variant = raw_icons \
		if raw_icons is Dictionary \
		else {"grill": "🔥",
			"cauldron": "🗿", "oven": "🧱"}
	var title := _clean(_table_get(title_table, id))
	var word := _clean(prompt_action_word)
	return "%s %s: %s" % [_clean(_table_get(icon_table, id)),
		word if word != "" else "Action",
		title if title != "" else id]

# --- visuals -------------------------------------------------------

## Caller material hook: material_fn(kind, color, scale)
## -> Material. Unwired, a plain albedo material stands
## in, so the addon runs in a blank project.
var material_fn: Variant = Callable()

func _plain_mat(color: Variant) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = _color(color)
	m.roughness = 0.85
	return m

func _caller_mat(kind: Variant, color: Variant,
		scale: Variant) -> Material:
	var fn := _fn(material_fn, 3)
	if fn.is_valid():
		var made: Variant = _unwrap(fn.call(_clean(kind),
			_color(color), _num(scale, 0.5, 0.0, 1000.0)),
			["material", "value"])
		if made is Material:
			return made
	return _plain_mat(_color(color))

func _mat(kind: Variant, color: Variant,
		scale: Variant = 0.5) -> Material:
	return _caller_mat(kind, color, scale)

func _glow(color: Variant, energy: Variant) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	color = _color(color)
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = _num(energy, 1.0, 0.0, 100.0)
	m.roughness = 0.6
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m

func _mesh(parent: Node, mesh: Mesh, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = part_name
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m

func _box(parent: Node, size: Vector3, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, mat, at, part_name)

func _cyl(parent: Node, r_bottom: float, r_top: float,
		height: float, mat: Material, at: Vector3,
		part_name: String, segments: int = 12) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bottom
	c.top_radius = r_top
	c.height = height
	c.radial_segments = segments
	return _mesh(parent, c, mat, at, part_name)

func _ball(parent: Node, radius: float, squash: float,
		mat: Material, at: Vector3,
		part_name: String) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 14
	s.rings = 8
	return _mesh(parent, s, mat, at, part_name)

func _collider(root: Node3D, radius: float,
		height: float) -> void:
	var body := StaticBody3D.new()
	body.name = "StationBody"
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	col.position.y = height * 0.5
	body.add_child(col)
	root.add_child(body)

## layered teardrop tongues, red core in the center,
## yellow heart, orange outer, side tongues leaning
## and licking. Animate flickers each tongue on its
## own phase and speed, sway and stretch uneven.
var flame_core: Variant = Color(0.92, 0.12, 0.04)
var flame_heart: Variant = Color(1.0, 0.82, 0.28, 0.55)
var flame_outer: Variant = Color(1.0, 0.42, 0.06, 0.62)
func _flames(root: Node3D, at: Vector3,
		scale: float, refs: Dictionary) -> void:
	var outer := _color(flame_outer, Color(1.0, 0.42, 0.06, 0.62))
	var heart := _color(flame_heart, Color(1.0, 0.82, 0.28, 0.55))
	var core := _color(flame_core, Color(0.92, 0.12, 0.04))
	var tongues := [
		# name, radius, height, offset, color, energy, lean
		["FlameOuter", 0.30, 0.92, Vector3(0, 0.02, 0),
			outer, 1.1, 0.0],
		["FlameTongueL", 0.16, 0.72, Vector3(-0.14, -0.06, 0.03),
			Color(1.0, 0.32, 0.04, 0.85), 1.2, 0.22],
		["FlameTongueR", 0.15, 0.78, Vector3(0.14, -0.04, -0.02),
			Color(1.0, 0.38, 0.05, 0.85), 1.2, -0.20],
		["FlameInner", 0.18, 0.62, Vector3(0, -0.08, 0),
			heart, 1.4, 0.0],
		["FlameCore", 0.13, 0.52, Vector3(0, -0.16, 0),
			core, 1.7, 0.0],
	]
	for spec in tongues:
		var node := _cyl(root, float(spec[1]) * scale, 0.015,
			float(spec[2]) * scale,
			_glow(spec[4], float(spec[5])),
			at + (spec[3] as Vector3) * scale, str(spec[0]), 9)
		node.rotation.z = float(spec[6])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		refs["flames"].append({"node": node, "base": node.scale,
			"base_pos": node.position,
			"lean": float(spec[6]),
			"phase": randf() * TAU,
			"speed": randf_range(9.0, 15.0)})
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 0.9
	light.omni_range = 5.0
	light.position = at + Vector3(0, 0.4, 0)
	root.add_child(light)
	refs["lights"].append(light)

func _build_grill(root: Node3D, refs: Dictionary) -> void:
	var iron := _mat("metal", Color(0.16, 0.16, 0.18), 0.4)
	var stone := _mat("stone", Color(0.5, 0.48, 0.45), 0.6)
	# Stone ring hearth, iron grate on legs, live coals.
	for i in 9:
		var a := TAU * float(i) / 9.0
		_ball(root, 0.24, 0.7, stone,
			Vector3(sin(a) * 0.95, 0.14, cos(a) * 0.95),
			"HearthStone%d" % i)
	_cyl(root, 0.8, 0.85, 0.22, _glow(Color(0.9, 0.3, 0.05), 1.4),
		Vector3(0, 0.22, 0), "Coals", 14)
	for sx in [-0.7, 0.7]:
		for sz in [-0.45, 0.45]:
			_box(root, Vector3(0.09, 0.75, 0.09), iron,
				Vector3(sx, 0.38, sz), "GrillLeg")
	for i in 7:
		_box(root, Vector3(1.7, 0.05, 0.07), iron,
			Vector3(0, 0.78, -0.45 + float(i) * 0.15),
			"GrateBar%d" % i)
	_box(root, Vector3(1.7, 0.07, 0.09), iron,
		Vector3(0, 0.76, -0.52), "GrateRailBack")
	_box(root, Vector3(1.7, 0.07, 0.09), iron,
		Vector3(0, 0.76, 0.52), "GrateRailFront")
	# A fish on the grate, so the station reads at a glance.
	var fish := _ball(root, 0.34, 0.35,
		_mat("scale", Color(0.75, 0.55, 0.3), 0.4),
		Vector3(-0.25, 0.88, 0.05), "GrillingFish")
	fish.scale = Vector3(1.5, 1.0, 0.55)
	fish.rotation.y = 0.4
	_flames(root, Vector3(0.35, 0.55, -0.15), 0.8, refs)
	_collider(root, 1.0, 0.9)

func _build_cauldron(root: Node3D, refs: Dictionary) -> void:
	var iron := _mat("metal", Color(0.13, 0.13, 0.15), 0.4)
	var bark := _mat("bark", Color(0.42, 0.3, 0.18), 0.6)
	var plank := _mat("plank", Color(0.55, 0.38, 0.22), 0.6)
	# Tripod over fire, big black pot, green brew bubbling.
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.5
		var leg := _cyl(root, 0.06, 0.045, 2.0, bark,
			Vector3(sin(a) * 0.55, 0.95, cos(a) * 0.55),
			"TripodLeg%d" % i, 7)
		leg.rotation.z = sin(a) * 0.32
		leg.rotation.x = -cos(a) * 0.32
	_ball(root, 0.78, 0.82, iron, Vector3(0, 1.05, 0), "CauldronPot")
	_cyl(root, 0.68, 0.72, 0.16, iron, Vector3(0, 1.52, 0),
		"CauldronRim", 16)
	var brew := _cyl(root, 0.62, 0.62, 0.06,
		_glow(Color(0.25, 0.95, 0.35), 1.6),
		Vector3(0, 1.63, 0), "BrewSurface", 16)
	refs["brew"] = brew
	for i in 6:
		var a := TAU * float(i) / 6.0
		var bubble := _ball(root, 0.09, 0.8,
			_glow(Color(0.45, 1.0, 0.5), 2.0),
			Vector3(sin(a) * 0.38, 1.69, cos(a) * 0.38),
			"BrewBubble%d" % i)
		refs["bubbles"].append({"node": bubble,
			"base_y": 1.69, "phase": float(i) * 1.1})
	_flames(root, Vector3(0, 0.42, 0), 1.0, refs)
	# Tiki post beside the pot: carved face, painted bands.
	var post := Node3D.new()
	post.name = "TikiPost"
	post.position = Vector3(1.25, 0, -0.35)
	root.add_child(post)
	_cyl(post, 0.26, 0.22, 3.1, plank, Vector3(0, 1.55, 0),
		"TikiPole", 9)
	_box(post, Vector3(0.78, 1.05, 0.34),
		_mat("cloth", Color(0.8, 0.42, 0.18), 0.5),
		Vector3(0, 2.62, 0.08), "TikiFace")
	for sx in [-0.16, 0.16]:
		_ball(post, 0.085, 1.0, _glow(Color(0.2, 0.95, 0.9), 2.4),
			Vector3(sx * 1.25, 2.82, 0.28), "TikiEye")
	_box(post, Vector3(0.4, 0.09, 0.06),
		_glow(Color(1.0, 0.35, 0.15), 1.8),
		Vector3(0, 2.4, 0.28), "TikiMouth")
	for i in 3:
		_cyl(post, 0.27, 0.27, 0.12,
			_mat("cloth", [Color(0.85, 0.25, 0.2),
				Color(0.95, 0.75, 0.2),
				Color(0.2, 0.7, 0.65)][i], 0.5),
			Vector3(0, 1.85 - float(i) * 0.26, 0),
			"TikiBand%d" % i, 9)
	_collider(root, 0.95, 1.7)

func _build_oven(root: Node3D, refs: Dictionary) -> void:
	var brick := _mat("brick", Color(0.72, 0.36, 0.26), 0.55)
	var stone := _mat("stone", Color(0.55, 0.52, 0.48), 0.6)
	var dark := _mat("stone", Color(0.1, 0.09, 0.09), 0.5)
	# Brick base, domed oven, arched mouth with fire inside,
	# chimney, loaves cooling on the stone shelf.
	_box(root, Vector3(2.0, 0.85, 1.7), brick,
		Vector3(0, 0.43, 0), "OvenBase")
	_box(root, Vector3(2.3, 0.16, 2.0), stone,
		Vector3(0, 0.93, 0), "OvenShelf")
	var dome := _ball(root, 1.02, 0.92, brick,
		Vector3(0, 1.35, -0.12), "OvenDome")
	dome.scale = Vector3(1.0, 1.0, 0.92)
	_box(root, Vector3(0.85, 0.95, 0.3), dark,
		Vector3(0, 1.32, 0.72), "OvenMouth")
	_cyl(root, 0.43, 0.43, 0.3, dark,
		Vector3(0, 1.8, 0.72), "OvenArch", 12).rotation.x = PI * 0.5
	_flames(root, Vector3(0, 1.18, 0.78), 0.85, refs)
	_cyl(root, 0.2, 0.24, 0.9, brick,
		Vector3(0.55, 2.35, -0.45), "OvenChimney", 9)
	_box(root, Vector3(0.56, 0.14, 0.56), stone,
		Vector3(0.55, 2.85, -0.45), "ChimneyCap")
	for i in 3:
		var loaf := _ball(root, 0.2, 0.62,
			_mat("cloth", Color(0.85, 0.62, 0.32), 0.4),
			Vector3(-0.75 + float(i) * 0.42, 1.1, 0.82),
			"CoolingLoaf%d" % i)
		loaf.scale = Vector3(1.35, 1.0, 0.8)
	_collider(root, 1.15, 1.6)

## grass thatch roof on four posts, sitting logs in
## front of the cauldron, torches burning at the yard
## edges. Local +z is the yard front. Posts collide,
## roof and torches do not; walk in under it.
func _build_tiki_hut(yard: Node3D, center: Variant,
		facing_yaw: Variant, ground_y: Variant,
		refs: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "TikiHut"
	center = _vec2(center)
	root.position = Vector3(center.x,
		_ground(ground_y, "cauldron", center), center.y)
	root.rotation.y = _num(facing_yaw, 0.0, -MAX_POS, MAX_POS)
	yard.add_child(root)
	refs["hut"] = root
	var bark := _mat("bark", Color(0.42, 0.3, 0.18), 0.6)
	var plank := _mat("plank", Color(0.55, 0.38, 0.22), 0.6)
	var grass := _mat("thatch", Color(0.52, 0.6, 0.28), 0.9)
	var grass_dark := _mat("thatch", Color(0.4, 0.48, 0.2), 0.9)
	# Four posts and the beams they carry.
	var body := StaticBody3D.new()
	body.name = "TikiPostBody"
	root.add_child(body)
	for sx in [-4.6, 4.6]:
		for sz in [-2.6, 2.6]:
			_cyl(root, 0.16, 0.13, 3.4, bark,
				Vector3(sx, 1.7, sz), "TikiPost", 8)
			var col := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = 0.22
			shape.height = 3.4
			col.shape = shape
			col.position = Vector3(sx, 1.7, sz)
			body.add_child(col)
	for sz in [-2.6, 2.6]:
		_box(root, Vector3(9.8, 0.18, 0.18), plank,
			Vector3(0, 3.35, sz), "TikiBeam")
	for sx in [-4.6, 4.6]:
		_box(root, Vector3(0.18, 0.18, 5.6), plank,
			Vector3(sx, 3.35, 0), "TikiBeamSide")
	# Grass roof: wide thatch skirt, steep cone over it,
	# oval so it covers the arc without swallowing the
	# yard. Crest ball and hanging beads on the front.
	var skirt := _cyl(root, 6.7, 5.6, 0.8, grass_dark,
		Vector3(0, 3.7, 0), "GrassRoofSkirt", 12)
	skirt.scale = Vector3(1.0, 1.0, 0.64)
	var roof := _cyl(root, 5.9, 0.35, 2.3, grass,
		Vector3(0, 4.9, 0), "GrassRoof", 12)
	roof.scale = Vector3(1.0, 1.0, 0.64)
	_ball(root, 0.34, 0.9, plank, Vector3(0, 6.15, 0),
		"RoofCrest")
	for i in 7:
		var x := -3.6 + float(i) * 1.2
		_ball(root, 0.11, 1.0,
			_glow(Color(1.0, 0.75, 0.35), 1.6),
			Vector3(x, 3.05 - absf(x) * 0.03, 2.75),
			"FrontBead%d" % i)
	# Sitting logs in front, angled toward the cauldron,
	# stump seats between them.
	for sx in [-2.3, 2.3]:
		var log := _cyl(root, 0.27, 0.27, 2.3, bark,
			Vector3(sx, 0.34, 3.15), "SittingLog", 9)
		log.rotation.z = PI * 0.5
		log.rotation.y = -signf(sx) * 0.35
		for lx in [-0.85, 0.85]:
			_cyl(root, 0.2, 0.24, 0.3, plank,
				Vector3(sx + lx, 0.15, 3.15), "LogLeg", 8)
	for i in 3:
		_cyl(root, 0.34, 0.38, 0.45, plank,
			Vector3(-1.1 + float(i) * 1.1, 0.22, 3.6),
			"StumpSeat%d" % i, 9)
	# Torches at the four yard edges, flames and light
	# riding the same animate refs as the stations.
	var torch_i := 0
	for sx in [-5.3, 5.3]:
		for sz in [-3.3, 3.3]:
			var torch := Node3D.new()
			torch.name = "Torch%d" % torch_i
			torch.position = Vector3(sx, 0, sz)
			root.add_child(torch)
			_cyl(torch, 0.07, 0.05, 1.7, bark,
				Vector3(0, 0.85, 0), "TorchPole", 7)
			_cyl(torch, 0.16, 0.1, 0.34,
				_mat("cloth", Color(0.5, 0.32, 0.16), 0.6),
				Vector3(0, 1.82, 0), "TorchWrap", 8)
			_flames(torch, Vector3(0, 2.15, 0), 0.7, refs)
			torch_i += 1

## Build all three stations under parent. spots from
## positions(); ground_y(id, spot) -> float is the
## caller's terrain height hook. facing_yaw turns each
## station's front (+z local) toward the yard.
## Returns refs {roots, spots, flames, bubbles, lights}.
func build(parent: Variant, spots: Variant,
		facing_yaw: Variant, ground_y: Variant) -> Dictionary:
	parent = _unwrap(parent, ["parent", "node", "value"])
	if not is_instance_valid(parent) or not parent is Node:
		return {}
	spots = _tablev(spots, ["spots", "value", "table"])
	var spot_table: Dictionary = spots \
		if spots is Dictionary else {}
	var refs := {"roots": {}, "spots": spot_table, "flames": [],
		"bubbles": [], "lights": [], "brew": null}
	var yard := Node3D.new()
	yard.name = "CookingStations"
	parent.add_child(yard)
	refs["root"] = yard
	facing_yaw = _num(facing_yaw, 0.0, -MAX_POS, MAX_POS)
	for id in _order():
		var raw_spot: Variant = _table_get(spot_table, id)
		if not _is_vec(raw_spot):
			continue
		var spot := _vec2(raw_spot)
		var root := Node3D.new()
		root.name = "Station_" + id
		root.position = Vector3(spot.x,
			_ground(ground_y, id, spot), spot.y)
		root.rotation.y = facing_yaw
		yard.add_child(root)
		match id:
			"grill":
				_build_grill(root, refs)
			"cauldron":
				_build_cauldron(root, refs)
			"oven":
				_build_oven(root, refs)
		refs["roots"][id] = root
	if _is_vec(_table_get(spot_table, "cauldron")):
		_build_tiki_hut(yard,
			_vec2(_table_get(spot_table, "cauldron")),
			facing_yaw, ground_y, refs)
	return refs

## Idle fire/bubble motion. Cheap: a handful of scale
## writes, no allocation, safe every frame.
func animate(refs: Variant, t: Variant) -> void:
	refs = _tablev(refs, ["refs", "value", "table"])
	if not refs is Dictionary:
		return
	t = _num(t, 0.0, -MAX_POS, MAX_POS)
	for f in _entries(_fetch(refs, "flames", [])):
		if not f is Dictionary:
			continue
		var raw_node: Variant = _unwrap(
			_fetch(f, "node"), ["node", "value"])
		if not is_instance_valid(raw_node) \
				or not raw_node is MeshInstance3D:
			continue
		var node: MeshInstance3D = raw_node
		# Irregular flicker: layered sines at tongue
		# speed, stretch up, pinch in, sway the tip.
		# Fire licks, it does not breathe like a lamp.
		var ph := _num(_fetch(f, "phase"), 0.0,
			-MAX_POS, MAX_POS)
		var sp := _num(_fetch(f, "speed"), 11.0,
			0.0, 1000.0)
		var flick := sin(t * sp + ph) * 0.55 \
			+ sin(t * sp * 2.37 + ph * 1.7) * 0.30 \
			+ sin(t * sp * 0.43 + ph * 0.6) * 0.15
		var stretch := 1.0 + flick * 0.20
		var pinch := 1.0 - flick * 0.10
		node.scale = Vector3(pinch, stretch, pinch)
		node.rotation.z = _num(_fetch(f, "lean"), 0.0,
			-10.0, 10.0) \
			+ sin(t * sp * 0.71 + ph) * 0.13
		node.rotation.x = sin(t * sp * 0.57 + ph * 2.1) * 0.08
		var parsed_base: Variant = _vec3_or_null(
			_fetch(f, "base_pos"))
		var base_pos: Vector3 = parsed_base \
			if parsed_base is Vector3 else node.position
		base_pos = Vector3(
			_num(base_pos.x, node.position.x, -MAX_POS, MAX_POS),
			_num(base_pos.y, node.position.y, -MAX_POS, MAX_POS),
			_num(base_pos.z, node.position.z, -MAX_POS, MAX_POS))
		node.position = base_pos + Vector3(
			sin(t * sp * 0.83 + ph) * 0.018,
			flick * 0.022, 0)
	for b in _entries(_fetch(refs, "bubbles", [])):
		if not b is Dictionary:
			continue
		var raw_bubble: Variant = _unwrap(
			_fetch(b, "node"), ["node", "value"])
		if not is_instance_valid(raw_bubble) \
				or not raw_bubble is MeshInstance3D:
			continue
		var node: MeshInstance3D = raw_bubble
		var lift := (sin(t * 2.6 + _num(_fetch(b, "phase"),
			0.0, -MAX_POS, MAX_POS)) * 0.5 + 0.5)
		node.position.y = _num(_fetch(b, "base_y"),
			node.position.y, -MAX_POS, MAX_POS) + lift * 0.09
		var s := 0.75 + lift * 0.55
		node.scale = Vector3(s, s, s)
	for raw_light in _entries(_fetch(refs, "lights", [])):
		var light: Variant = _unwrap(raw_light,
			["light", "node", "value"])
		if is_instance_valid(light) and light is OmniLight3D:
			var lp := float(light.get_instance_id() % 7)
			light.light_energy = 0.88 + sin(t * 11.0 + lp) * 0.10 \
				+ sin(t * 23.7 + lp * 1.9) * 0.06
