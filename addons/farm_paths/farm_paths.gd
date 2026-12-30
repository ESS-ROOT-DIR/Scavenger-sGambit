class_name FarmPathsToolkit
extends RefCounted
## Homestead paths: a paved road coming in from
## off screen, running behind the house and the
## workshop, with a driveway splitting off it up
## to the mailbox. Stone paths run straight from
## the spawn/driveway side to the cooking yard,
## and a dirt path breaks off that, curved, to
## the dock.
##
## Caller owns terrain and anchors {house,
## workshop, mailbox, spawn, yard, dock}. This
## module owns the routes, what they look like,
## and the clearance test dressing/scatter use so
## nothing grows in the road. Widths and offsets
## are caller vars with shipped defaults. Visual
## only: no collision, walk over all of it.
## Install: one preload line; delete to uninstall.
## Anchor keys normalize (padded/StringName match
## clean); junk reads defaults, numbers/counts cap.
## Round 145: entry points and caller vars take
## Variant (typed args script-errored on junk and
## aborted the caller), bool is not a width
## or margin, Vector3/int anchors and route points
## land, padded route keys hit exact-first, a lone
## point route still blocks its ground,
## wrong-arity hooks inert.
## Round 184: string/container widths, edge, offset,
## spacing, lift, margin, and height returns land;
## wrapped/keyed anchors and route maps, array/
## string/dict anchor and point shapes, single/
## wrapped points, wrapped parent/hooks/materials
## land; bool is not a number, junk still shipped/
## refused.

var road_width: Variant = 4.2
var drive_width: Variant = 3.0
var dirt_width: Variant = 1.7
# Two stones wide with gaps between and each side
# a wide stepping path, grass in the seams.
var stone_width: Variant = 2.7
var stone_spacing: Variant = 1.55
var lift: Variant = 0.07 ## above terrain, under feet: no z-fight
var edge: Variant = 40.0 ## half-size: road runs off screen
var road_offset: Variant = 12.0 ## behind the front-row line

## Routes from the caller's anchors (Vector2 xz):
## {house, workshop, mailbox, spawn, yard, dock};
## missing or junk anchors return {}. dock is
## the pier landing. Returns id -> {points, width, kind}
## with points sampled smooth, ready to ribbon or measure.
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
		for key in ["value", "count", "n", "amount", "width",
				"margin", "spacing", "offset",
				"edge", "lift", "height"]:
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
		for key in ["value", "name", "kind", "id"]:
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
		for key in ["points", "routes", "items", "value"]:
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
	table = _tablev(table, ["anchors", "routes",
		"route", "table", "value"])
	if table is Dictionary:
		return _fetch(table, key.to_lower())
	return null


## Ground vectors land as Vector2/3 (int too), channel
## arrays, x/y or x/z dicts, comma text, or wrapped.
## Non-finite channels refuse: a NAN anchor is junk.
static func _vec_or_null(v: Variant,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Vector2 or v is Vector2i:
		if is_finite(float(v.x)) \
				and is_finite(float(v.y)):
			return Vector2(clampf(float(v.x),
					-MAX_POS, MAX_POS),
				clampf(float(v.y), -MAX_POS, MAX_POS))
		return null
	if v is Vector3 or v is Vector3i:
		if is_finite(float(v.x)) \
				and is_finite(float(v.z)):
			return Vector2(clampf(float(v.x),
					-MAX_POS, MAX_POS),
				clampf(float(v.z), -MAX_POS, MAX_POS))
		return null
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _vec_or_null(Array(v), depth + 1)
	if v is Array:
		if v.size() == 1:
			return _vec_or_null(v[0], depth + 1)
		if v.size() in [2, 3]:
			var x := _numv(v[0])
			var z := _numv(v[1] if v.size() == 2
				else v[2])
			if is_finite(x) and is_finite(z):
				return Vector2(clampf(x, -MAX_POS,
						MAX_POS),
					clampf(z, -MAX_POS, MAX_POS))
		return null
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).strip_edges() \
			.trim_prefix("(").trim_suffix(")") \
			.split(",")
		if parts.size() in [2, 3]:
			return _vec_or_null(Array(parts),
				depth + 1)
		return null
	if v is Dictionary:
		for key in ["spot", "pos", "position",
				"anchor", "point", "value"]:
			if _has_key(v, key):
				return _vec_or_null(_fetch(v, key),
					depth + 1)
		if _has_key(v, "x"):
			var z_key := "z" if _has_key(v, "z") \
				else "y"
			var x := _numv(_fetch(v, "x"))
			var z := _numv(_fetch(v, z_key))
			if is_finite(x) and is_finite(z):
				return Vector2(clampf(x, -MAX_POS,
						MAX_POS),
					clampf(z, -MAX_POS, MAX_POS))
			return null
		if v.size() == 1:
			return _vec_or_null(v.values()[0],
				depth + 1)
	return null


static func _finite_vec2(v: Variant) -> bool:
	return _vec_or_null(v) != null


static func _vec2(v: Variant) -> Vector2:
	var parsed: Variant = _vec_or_null(v)
	return parsed if parsed is Vector2 \
		else Vector2.ZERO


static func _fn(raw: Variant, want: int) -> Callable:
	raw = _unwrap(raw, ["callable", "fn", "value",
		"hook", "height_fn", "material_fn"])
	return raw if typeof(raw) == TYPE_CALLABLE \
		and raw.is_valid() \
		and raw.get_argument_count() == want \
		else Callable()


func _height(height_fn: Variant, p: Vector2) -> float:
	var fn := _fn(height_fn, 1)
	if fn.is_valid():
		return _num(fn.call(p), 0.0, -MAX_POS, MAX_POS)
	return 0.0


## Route points land as a list, a wrapped/keyed
## list, or a lone point still blocking its ground.
static func _points(v: Variant) -> Array:
	if _finite_vec2(v):
		return [_vec2(v)]
	var out: Array = []
	for pt in _listv(v):
		if _finite_vec2(pt):
			out.append(_vec2(pt))
		if out.size() >= 20000:
			break
	return out


## A route map lands bare, wrapped, keyed, or as a
## list of route entries.
static func _route_entries(v: Variant) -> Array:
	if v is Array:
		var entries: Array = []
		for item in v:
			var entry: Variant = _tablev(item,
				["route", "value", "table"])
			if entry is Dictionary \
					and (_has_key(entry, "points")
						or _has_key(entry, "width")):
				entries.append(entry)
		if not entries.is_empty():
			return entries
	var table: Variant = _tablev(v,
		["routes", "route_map", "table", "value"])
	if table is Dictionary:
		if _has_key(table, "points") \
				or _has_key(table, "width"):
			return [table]
		var out: Array = []
		for id in table:
			var entry: Variant = _tablev(table[id],
				["route", "value", "table"])
			if entry is Dictionary:
				out.append(entry)
		return out
	return []
func routes(anchors: Variant) -> Dictionary:
	for key in ["house", "workshop", "mailbox",
			"spawn", "yard", "dock"]:
		if not _finite_vec2(_table_get(anchors, key)):
			return {}
	var house := _vec2(_table_get(anchors, "house"))
	var workshop := _vec2(_table_get(anchors, "workshop"))
	var mailbox := _vec2(_table_get(anchors, "mailbox"))
	var spawn := _vec2(_table_get(anchors, "spawn"))
	var yard := _vec2(_table_get(anchors, "yard"))
	var dock := _vec2(_table_get(anchors, "dock"))
	var clean_edge := _num(edge, 40.0, 0.0, 10000.0)
	var clean_offset := _num(road_offset, 12.0, -1000.0, 1000.0)
	var clean_road_w := _num(road_width, 4.2, 0.0, 100.0)
	var clean_drive_w := _num(drive_width, 3.0, 0.0, 100.0)
	var clean_dirt_w := _num(dirt_width, 1.7, 0.0, 100.0)
	var clean_stone_w := _num(stone_width, 2.7, 0.0, 100.0)
	var clean_spacing := _num(stone_spacing, 1.55, 0.1, 100.0)
	# Paved road: in from off screen, straight behind
	# the house and the workshop (both front-row anchors
	# share a line; the road runs behind that line,
	# clear of their rear ramps), out the other side.
	var road_z := maxf(house.y, workshop.y) + clean_offset
	var road := _sample([
		Vector2(-clean_edge - 2.0, road_z),
		Vector2(house.x, road_z),
		Vector2(mailbox.x, road_z),
		Vector2(workshop.x, road_z),
		Vector2(clean_edge + 2.0, road_z),
	], 1.4)
	# Driveway: dirt, splits off the road and runs
	# straight in line with the stone path, meeting it
	# one line road -> driveway -> stones -> yard, the
	# mailbox stands beside the driveway, not in it).
	# It starts at the paved border and just touches
	# into the highway.
	var drive := _sample([
		Vector2(yard.x, road_z - clean_road_w * 0.5),
		Vector2(yard.x, mailbox.y + 6.0),
		Vector2(yard.x, mailbox.y + 1.5),
	], 1.2)
	# Stone path: straight up the center line the yard
	# anchor sits on, from the driveway side through
	# spawn to the yard edge. Straight means straight:
	# every point shares the yard x.
	var stone: Array = []
	var stone_from := mailbox.y + 1.5
	var stone_to := yard.y + 2.2
	var rows := clampi(int(ceil(
		(stone_from - stone_to) / clean_spacing)), 2, 10000)
	for i in rows + 1:
		stone.append(Vector2(yard.x, lerpf(
			stone_from, stone_to, float(i) / float(rows))))
	# Dirt path: breaks off the stone path, curves west
	# and north down to the dock landing.
	var branch := Vector2(yard.x, spawn.y - 10.0)
	var dirt := _sample([
		branch,
		Vector2(yard.x - 4.5, branch.y - 0.5),
		Vector2(dock.x + 3.5, branch.y - 4.0),
		Vector2(dock.x + 1.6, dock.y + 3.0),
		Vector2(dock.x + 0.6, dock.y),
	], 1.1)
	return {
		"road": {"points": road, "width": clean_road_w,
			"kind": "paved"},
		# only the back road is paved.
		"driveway": {"points": drive, "width": clean_drive_w,
			"kind": "dirt"},
		"stone": {"points": stone, "width": clean_stone_w,
			"kind": "stone"},
		"dirt": {"points": dirt, "width": clean_dirt_w,
			"kind": "dirt"},
	}

## True when a ground point clears every route by its
## half width plus margin. Dressing and scatter ask this
## so grass tufts and trees never grow in the road.
func clear_of_paths(p: Variant, route_map: Variant,
		margin: Variant = 0.4) -> bool:
	if not _finite_vec2(p):
		return false
	var at: Vector2 = _vec2(p)
	var clean_margin := _num(margin, 0.4, 0.0, 1000.0)
	for route in _route_entries(route_map):
		var raw_w := _numv(_table_get(route, "width"))
		if not is_finite(raw_w):
			continue
		var reach := clampf(raw_w, 0.0, 100.0) * 0.5 \
			+ clean_margin
		var pts := _points(_table_get(route, "points"))
		if pts.size() == 1 \
				and at.distance_to(pts[0]) < reach:
			return false
		for i in pts.size() - 1:
			if _seg_dist(at, pts[i], pts[i + 1]) < reach:
				return false
	return true
func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	p = _vec2(p)
	a = _vec2(a)
	b = _vec2(b)
	var ab := b - a
	var t := 0.0
	if ab.length_squared() > 0.0001:
		t = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Catmull-Rom through control points, resampled every
## step meters so ribbons hug terrain and curves read
## curved, not faceted.
func _sample(ctrl: Array, step: float) -> Array:
	var out: Array = []
	var clean_ctrl: Array = []
	for pt in ctrl:
		if _finite_vec2(pt):
			clean_ctrl.append(_vec2(pt))
	ctrl = clean_ctrl
	if ctrl.is_empty():
		return out
	step = _num(step, 1.4, 0.1, 100.0)
	for i in ctrl.size() - 1:
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(i + 2, ctrl.size() - 1)]
		var n := clampi(int(ceil(
			p1.distance_to(p2) / step)), 1, 10000)
		for k in n:
			var t := float(k) / float(n)
			out.append(_catmull(p0, p1, p2, p3, t))
	out.append(ctrl[ctrl.size() - 1])
	return out

func _catmull(p0: Vector2, p1: Vector2, p2: Vector2,
		p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)

# --- visuals -------------------------------------------------------

## Caller material hook: material_fn(kind, color, scale)
## -> Material. Unwired, a plain albedo material stands
## in, so the addon runs in a blank project.
var material_fn: Variant = Callable()

func _plain_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m

func _caller_mat(kind: Variant, color: Variant,
		scale: Variant) -> Material:
	color = _unwrap(color, ["color", "value"])
	var clean_color: Color = color if color is Color \
		else Color(0.6, 0.46, 0.29)
	var fn := _fn(material_fn, 3)
	if fn.is_valid():
		var made: Variant = _unwrap(fn.call(
			_clean(kind), clean_color,
			_num(scale, 0.5, 0.0, 1000.0)),
			["material", "value"])
		if made is Material:
			return made
	return _plain_mat(clean_color)

## Build every route under one root. height_fn(Vector2)
## returns terrain height. Returns {root, routes}.
func build(parent: Variant, anchors: Variant,
		height_fn: Variant = Callable()) -> Dictionary:
	parent = _unwrap(parent, ["parent", "node",
		"value"])
	if not parent is Node \
			or not is_instance_valid(parent):
		return {}
	var route_map := routes(anchors)
	var root := Node3D.new()
	root.name = "FarmPaths"
	parent.add_child(root)
	if route_map.is_empty():
		return {"root": root, "routes": route_map}
	var asphalt := _caller_mat("ground",
		Color(0.23, 0.24, 0.27), 0.9)
	var line := _caller_mat("stone",
		Color(0.92, 0.9, 0.82), 0.5)
	var dash := _caller_mat("stone",
		Color(0.95, 0.78, 0.3), 0.5)
	var dirt_mat := _caller_mat("dirt",
		Color(0.6, 0.46, 0.29), 0.8)
	var dirt_core := _caller_mat("dirt",
		Color(0.5, 0.37, 0.22), 0.8)
	var cobble := _caller_mat("cobble",
		Color(0.66, 0.64, 0.58), 0.7)
	_ribbon(root, route_map["road"], asphalt, height_fn,
		"PavedRoad", 0.0)
	_edge_lines(root, route_map["road"], line, height_fn)
	_center_dashes(root, route_map["road"], dash, height_fn)
	_ribbon(root, route_map["driveway"], dirt_mat, height_fn,
		"Driveway", 0.0)
	var drive_core := {"points": route_map["driveway"]["points"],
		"width": float(route_map["driveway"]["width"]) * 0.55}
	_ribbon(root, drive_core, dirt_core, height_fn,
		"DrivewayCore", 0.015)
	_ribbon(root, route_map["dirt"], dirt_mat, height_fn,
		"DirtBranchPath", 0.0)
	var core := {"points": route_map["dirt"]["points"],
		"width": float(route_map["dirt"]["width"]) * 0.55}
	_ribbon(root, core, dirt_core, height_fn,
		"DirtBranchCore", 0.015)
	_stones(root, route_map["stone"], cobble, height_fn)
	return {"root": root, "routes": route_map}

func _ribbon(parent: Node, route: Dictionary,
		mat: Material, height_fn: Variant, part_name: String,
		extra_lift: Variant) -> MeshInstance3D:
	var pts: Array = []
	var raw_pts: Variant = route.get("points", [])
	if raw_pts is Array:
		for pt in raw_pts:
			if _finite_vec2(pt):
				pts.append(_vec2(pt))
	var half := _num(route.get("width"), 0.0, 0.0, 100.0) * 0.5
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var dist := 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var dir := _dir_at(pts, i)
		var side := Vector2(-dir.y, dir.x)
		if i > 0:
			dist += p.distance_to(pts[i - 1])
		for s in [-1.0, 1.0]:
			var q: Vector2 = p + side * half * s
			verts.append(Vector3(q.x, _height(height_fn, q)
				+ _num(lift, 0.07, -10.0, 10.0)
				+ _num(extra_lift, 0.0, -10.0, 10.0), q.y))
			normals.append(Vector3.UP)
			uvs.append(Vector2(s * 0.5 + 0.5, dist * 0.25))
		if i > 0:
			var a := (i - 1) * 2
			# Godot front faces wind clockwise seen from
			# above; the naive order faces down and the
			# whole ribbon culls (eyes-on shot caught it).
			idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := MeshInstance3D.new()
	m.name = part_name
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func _dir_at(pts: Array, i: int) -> Vector2:
	var a: Vector2 = pts[maxi(i - 1, 0)]
	var b: Vector2 = pts[mini(i + 1, pts.size() - 1)]
	var d := b - a
	return d.normalized() if d.length() > 0.001 else Vector2(0, -1)

func _edge_lines(parent: Node, route: Dictionary,
		mat: Material, height_fn: Variant) -> void:
	var pts: Array = []
	var raw_pts: Variant = route.get("points", [])
	if raw_pts is Array:
		for pt in raw_pts:
			if _finite_vec2(pt):
				pts.append(_vec2(pt))
	var half := _num(route.get("width"), 0.0, 0.0, 100.0) \
		* 0.5 - 0.28
	for s in [-1.0, 1.0]:
		var shifted: Array = []
		for i in pts.size():
			var dir := _dir_at(pts, i)
			shifted.append(pts[i] + Vector2(-dir.y, dir.x) * half * s)
		_ribbon(parent, {"points": shifted, "width": 0.18},
			mat, height_fn,
			"RoadEdgeL" if s < 0.0 else "RoadEdgeR", 0.02)

func _center_dashes(parent: Node, route: Dictionary,
		mat: Material, height_fn: Variant) -> void:
	var pts: Array = []
	var raw_pts: Variant = route.get("points", [])
	if raw_pts is Array:
		for pt in raw_pts:
			if _finite_vec2(pt):
				pts.append(_vec2(pt))
	var dist := 0.0
	var made := 0
	for i in pts.size() - 1:
		var seg: float = pts[i].distance_to(pts[i + 1])
		dist += seg
		if dist < 3.2:
			continue
		dist = 0.0
		var p: Vector2 = pts[i]
		var dir := _dir_at(pts, i)
		var dash_route := {"points": [p - dir * 0.7, p + dir * 0.7],
			"width": 0.24}
		_ribbon(parent, dash_route, mat, height_fn,
			"RoadDash%d" % made, 0.02)
		made += 1

## Stepping stones, two wide: wide cobble discs in
## pairs either side of the center line, gaps between
## the pair, between rows, and grass each side.
## Deterministic wobble by index so the path is the
## same homestead every load.
func _stones(parent: Node, route: Dictionary,
		mat: Material, height_fn: Variant) -> void:
	var pts: Array = []
	var raw_pts: Variant = route.get("points", [])
	if raw_pts is Array:
		for pt in raw_pts:
			if _finite_vec2(pt):
				pts.append(_vec2(pt))
	for i in pts.size():
		var p: Vector2 = pts[i]
		var wob := sin(float(i) * 12.9898) * 0.5
		var shift := 0.22 if i % 2 == 0 else -0.22
		for side in [-1.0, 1.0]:
			var at := Vector2(p.x + shift + side * 0.72
				+ wob * 0.08, p.y + wob * 0.1 * side)
			var disc := CylinderMesh.new()
			disc.top_radius = 0.62 + wob * 0.05 * side
			disc.bottom_radius = disc.top_radius + 0.06
			disc.height = 0.1
			disc.radial_segments = 9
			var m := MeshInstance3D.new()
			m.name = "Stone%d_%d" % [i, 0 if side < 0.0 else 1]
			m.mesh = disc
			m.material_override = mat
			m.position = Vector3(at.x,
				_height(height_fn, at) + 0.05, at.y)
			m.rotation.y = wob * 1.7 + side
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(m)
