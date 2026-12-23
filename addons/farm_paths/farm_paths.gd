extends RefCounted
## Farm paths (Micheal 2026-12-19): a paved road coming
## in from off screen, running behind the shop and
## behind the house, with a dirt driveway splitting
## off it; the mailbox stands at that corner. Stone
## paths run straight from the spawn/driveway side to
## the tiki hut cooking yard, dirt pathing under the
## stones, and a dirt path breaks off curved to the
## dock. Round 142: the shop path is dirt only,
## no stones, branched east to the shop door and
## built only when shop_path true (the shop unlock
## toggle). The second fenced area, when triggered
## (gift_field_path true), brings a dirt path from
## the center line to its gate and on to the other
## fenced area's gate.
##
## Caller owns terrain and anchors. This module owns the
## routes, what they look like, and the clearance test
## dressing/scatter use so nothing grows in the road.
## Visual only: no collision, walk over all of it.
## One preload line installs it.

const Textures := preload("res://addons/skins/textures.gd")

const ROAD_WIDTH := 4.2
const DRIVE_WIDTH := 3.0
const DIRT_WIDTH := 1.7
# Two stones wide with gaps between and each side
# (Micheal 2026-12-19: currently one wide, make 2/3):
# a wide stepping path, grass in the seams.
const STONE_WIDTH := 2.7
const STONE_SPACING := 1.55
const LIFT := 0.07 ## above terrain, under feet: no z-fight
const EDGE := 40.0 ## farm half-size: road runs off screen

## Routes from the caller's anchors (Vector2 xz):
## {hut, forge, mailbox, spawn, tiki, dock, shop_path,
## gift_field_path, field_gates}
## where dock is the pier landing and forge is the
## shop building. Returns id -> {points, width, kind}
## with points sampled smooth, ready to ribbon or measure.
static func routes(anchors: Dictionary) -> Dictionary:
	var hut: Vector2 = anchors["hut"]
	var forge: Vector2 = anchors["forge"]
	var mailbox: Vector2 = anchors["mailbox"]
	var spawn: Vector2 = anchors["spawn"]
	var tiki: Vector2 = anchors["tiki"]
	var dock: Vector2 = anchors["dock"]
	# Paved road: in from off screen, straight behind
	# the house and the furnace (both front-row anchors
	# share a line; the road runs behind that line,
	# clear of their rear ramps), out the other side.
	var road_z := maxf(hut.y, forge.y) + 12.0
	var road := _sample([
		Vector2(-EDGE - 2.0, road_z),
		Vector2(hut.x, road_z),
		Vector2(mailbox.x, road_z),
		Vector2(forge.x, road_z),
		Vector2(EDGE + 2.0, road_z),
	], 1.4)
	# Driveway: dirt, splits off the road and runs
	# straight in line with the stone path, meeting it
	# near the mailbox (Micheal 2026-12-19 alignment:
	# one line road -> driveway -> stones -> tiki, the
	# mailbox stands beside the driveway, not in it).
	# It starts at the paved border and just touches
	# it (Micheal 2026-12-20): no dirt ribbon reaches
	# into the highway.
	# Junction where driveway hands over to stones,
	# just behind spawn. The mailbox no longer sets
	# it: round 131 moved the box to the road corner.
	var junction := spawn.y + 5.5
	var drive := _sample([
		Vector2(tiki.x, road_z - ROAD_WIDTH * 0.5),
		Vector2(tiki.x, junction + 4.5),
		Vector2(tiki.x, junction),
	], 1.2)
	# Stone path: straight up the center line the tiki
	# cauldron sits on, from the driveway side through
	# spawn to the cooking yard edge. Straight means
	# straight: every point shares the tiki x.
	var stone: Array = []
	var stone_from := junction
	var stone_to := tiki.y + 2.2
	var rows := maxi(2, int(ceil(
		(stone_from - stone_to) / STONE_SPACING)))
	for i in rows + 1:
		stone.append(Vector2(tiki.x, lerpf(
			stone_from, stone_to, float(i) / float(rows))))
	# Dirt path: breaks off the stone path, curves west
	# and north down to the dock landing.
	var branch := Vector2(tiki.x, spawn.y - 10.0)
	var dirt := _sample([
		branch,
		Vector2(tiki.x - 4.5, branch.y - 0.5),
		Vector2(dock.x + 3.5, branch.y - 4.0),
		Vector2(dock.x + 1.6, dock.y + 3.0),
		Vector2(dock.x + 0.6, dock.y),
	], 1.1)
	var out := {
		"road": {"points": road, "width": ROAD_WIDTH,
			"kind": "paved"},
		# Dirt driveway off the road (Micheal
		# 2026-12-19): only the back road is paved.
		"driveway": {"points": drive, "width": DRIVE_WIDTH,
			"kind": "dirt"},
		"stone": {"points": stone, "width": STONE_WIDTH,
			"kind": "stone"},
		"dirt": {"points": dirt, "width": DIRT_WIDTH,
			"kind": "dirt"},
	}
	if bool(anchors.get("shop_path", false)):
		# Shop path: dirt only, no stones (Micheal
		# round 142), branched east off the center
		# line to the shop door (door faces farm
		# center, 4.6m out).
		var door_dir := (Vector2.ZERO - forge).normalized()
		var door := forge + door_dir * 4.6
		var from := Vector2(tiki.x, door.y)
		var shop := _sample([
			from,
			from.lerp(door, 0.35) + Vector2(0, 0.7),
			from.lerp(door, 0.7) + Vector2(0, 0.4),
			door,
		], 1.1)
		out["shop"] = {"points": shop,
			"width": DIRT_WIDTH, "kind": "dirt"}
	if bool(anchors.get("gift_field_path", false)) \
			and anchors.get("field_gates", []).size() == 2:
		# Second fenced area triggered: dirt path
		# off the center stone line to its gate,
		# then on east to the other field's gate.
		var gates: Array = anchors["field_gates"]
		var gift_gate: Vector2 = gates[0]
		var first_gate: Vector2 = gates[1]
		var fields := _sample([
			Vector2(tiki.x, gift_gate.y),
			Vector2(gift_gate.x * 0.45, gift_gate.y + 1.1),
			gift_gate,
			gift_gate.lerp(first_gate, 0.5)
				+ Vector2(0, 0.8),
			first_gate,
		], 1.1)
		out["fields"] = {"points": fields,
			"width": DIRT_WIDTH, "kind": "dirt"}
	return out

## True when a ground point clears every route by its
## half width plus margin. Dressing and scatter ask this
## so grass tufts and trees never grow in the road.
static func clear_of_paths(p: Vector2, route_map: Dictionary,
		margin: float = 0.4) -> bool:
	for id in route_map:
		var route: Dictionary = route_map[id]
		var reach := float(route["width"]) * 0.5 + margin
		var pts: Array = route["points"]
		for i in pts.size() - 1:
			if _seg_dist(p, pts[i], pts[i + 1]) < reach:
				return false
	return true

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := 0.0
	if ab.length_squared() > 0.0001:
		t = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Catmull-Rom through control points, resampled every
## step meters so ribbons hug terrain and curves read
## curved, not faceted.
static func _sample(ctrl: Array, step: float) -> Array:
	var out: Array = []
	for i in ctrl.size() - 1:
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(i + 2, ctrl.size() - 1)]
		var n := maxi(1, int(ceil(p1.distance_to(p2) / step)))
		for k in n:
			var t := float(k) / float(n)
			out.append(_catmull(p0, p1, p2, p3, t))
	out.append(ctrl[ctrl.size() - 1])
	return out

static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2,
		p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)

# --- visuals -------------------------------------------------------

## Build every route under one root. height_fn(Vector2)
## returns terrain height. Returns {root, routes}.
static func build(parent: Node, anchors: Dictionary,
		height_fn: Callable) -> Dictionary:
	var route_map := routes(anchors)
	var root := Node3D.new()
	root.name = "FarmPaths"
	parent.add_child(root)
	var asphalt := Textures.material("ground",
		Color(0.23, 0.24, 0.27), 0.9)
	var line := Textures.material("stone",
		Color(0.92, 0.9, 0.82), 0.5)
	var dash := Textures.material("stone",
		Color(0.95, 0.78, 0.3), 0.5)
	var dirt_mat := Textures.material("dirt",
		Color(0.6, 0.46, 0.29), 0.8)
	var dirt_core := Textures.material("dirt",
		Color(0.5, 0.37, 0.22), 0.8)
	var cobble := Textures.material("cobble",
		Color(0.66, 0.64, 0.58), 0.7)
	_ribbon(root, route_map["road"], asphalt, height_fn,
		"PavedRoad", 0.0)
	_edge_lines(root, route_map["road"], line, height_fn)
	_center_dashes(root, route_map["road"], dash, height_fn)
	_ribbon(root, route_map["driveway"], dirt_mat, height_fn,
		"Driveway", 0.0)
	var drive_core := {"points": route_map["driveway"]["points"],
		"width": DRIVE_WIDTH * 0.55}
	_ribbon(root, drive_core, dirt_core, height_fn,
		"DrivewayCore", 0.015)
	_ribbon(root, route_map["dirt"], dirt_mat, height_fn,
		"DirtDockPath", 0.0)
	var core := {"points": route_map["dirt"]["points"],
		"width": DIRT_WIDTH * 0.55}
	_ribbon(root, core, dirt_core, height_fn,
		"DirtDockCore", 0.015)
	# Dirt pathing under the stone texture (Micheal
	# round 131): a worn dirt bed wider than the
	# stones, darker core down the middle, stones on
	# top. Tiki path only; shop path is dirt alone.
	_stone_bed(root, route_map["stone"], dirt_mat,
		dirt_core, height_fn, "StonePath")
	_stones(root, route_map["stone"], cobble, height_fn,
		"Stone")
	if route_map.has("shop"):
		_dirt_ribbon(root, route_map["shop"], dirt_mat,
			dirt_core, height_fn, "ShopPath")
	if route_map.has("fields"):
		_dirt_ribbon(root, route_map["fields"], dirt_mat,
			dirt_core, height_fn, "FieldPath")
	return {"root": root, "routes": route_map}

## Dirt path: worn ribbon plus darker core, no
## stones. Shop and field paths share it.
static func _dirt_ribbon(parent: Node, route: Dictionary,
		dirt_mat: Material, dirt_core: Material,
		height_fn: Callable, part_name: String) -> void:
	_ribbon(parent, route, dirt_mat, height_fn,
		part_name, 0.0)
	var core := {"points": route["points"],
		"width": float(route["width"]) * 0.55}
	_ribbon(parent, core, dirt_core, height_fn,
		part_name + "Core", 0.015)

static func _stone_bed(parent: Node, route: Dictionary,
		dirt_mat: Material, dirt_core: Material,
		height_fn: Callable, part_name: String) -> void:
	var bed := {"points": route["points"],
		"width": STONE_WIDTH + 0.7}
	_ribbon(parent, bed, dirt_mat, height_fn,
		part_name + "Dirt", -0.02)
	var core := {"points": route["points"],
		"width": STONE_WIDTH * 0.55}
	_ribbon(parent, core, dirt_core, height_fn,
		part_name + "DirtCore", -0.005)

static func _ribbon(parent: Node, route: Dictionary,
		mat: Material, height_fn: Callable, part_name: String,
		extra_lift: float) -> MeshInstance3D:
	var pts: Array = route["points"]
	var half := float(route["width"]) * 0.5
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
			verts.append(Vector3(q.x,
				float(height_fn.call(q)) + LIFT + extra_lift, q.y))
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

static func _dir_at(pts: Array, i: int) -> Vector2:
	var a: Vector2 = pts[maxi(i - 1, 0)]
	var b: Vector2 = pts[mini(i + 1, pts.size() - 1)]
	var d := b - a
	return d.normalized() if d.length() > 0.001 else Vector2(0, -1)

static func _edge_lines(parent: Node, route: Dictionary,
		mat: Material, height_fn: Callable) -> void:
	var pts: Array = route["points"]
	var half := float(route["width"]) * 0.5 - 0.28
	for s in [-1.0, 1.0]:
		var shifted: Array = []
		for i in pts.size():
			var dir := _dir_at(pts, i)
			shifted.append(pts[i] + Vector2(-dir.y, dir.x) * half * s)
		_ribbon(parent, {"points": shifted, "width": 0.18},
			mat, height_fn,
			"RoadEdgeL" if s < 0.0 else "RoadEdgeR", 0.02)

static func _center_dashes(parent: Node, route: Dictionary,
		mat: Material, height_fn: Callable) -> void:
	var pts: Array = route["points"]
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
## same farm every load.
static func _stones(parent: Node, route: Dictionary,
		mat: Material, height_fn: Callable,
		prefix: String) -> void:
	var pts: Array = route["points"]
	for i in pts.size():
		var p: Vector2 = pts[i]
		var dir := _dir_at(pts, i)
		var perp := Vector2(-dir.y, dir.x)
		var wob := sin(float(i) * 12.9898) * 0.5
		var shift := 0.22 if i % 2 == 0 else -0.22
		for side in [-1.0, 1.0]:
			var at: Vector2 = p + perp * (shift
				+ side * 0.72 + wob * 0.08) \
				+ dir * (wob * 0.1 * side)
			var disc := CylinderMesh.new()
			disc.top_radius = 0.62 + wob * 0.05 * side
			disc.bottom_radius = disc.top_radius + 0.06
			disc.height = 0.1
			disc.radial_segments = 9
			var m := MeshInstance3D.new()
			m.name = "%s%d_%d" % [prefix, i, 0 if side < 0.0 else 1]
			m.mesh = disc
			m.material_override = mat
			m.position = Vector3(at.x,
				float(height_fn.call(at)) + 0.05, at.y)
			m.rotation.y = wob * 1.7 + side
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(m)
