extends RefCounted
## Farm path caller adapter (round one hundred
## sixty-seven alignment slice seven): the catalog
## farm_paths kit is generic (house/workshop/yard
## anchors, four routes, plain materials). The game
## tweaks stay here, exact as shipped: hut/forge/
## tiki anchors, the driveway junction behind spawn
## (round one hundred thirty-one moved the mailbox
## to the road corner, so the junction no longer
## reads the mailbox), dirt-only shop path behind
## the shop toggle, second-field dirt path behind
## the gift toggle, dirt bed under the tiki stones,
## textured materials. Routes compute once per
## _build_paths and cache in path_refs; clearance
## reads the cached map directly, no per-frame or
## per-scatter re-parse.
const FarmPaths := preload(
	"res://addons/farm_paths/farm_paths.gd")
const Textures := preload(
	"res://addons/skins/textures.gd")

const ROAD_WIDTH := 4.2
const DRIVE_WIDTH := 3.0
const DIRT_WIDTH := 1.7
const STONE_WIDTH := 2.7
const STONE_SPACING := 1.55

static func _kit() -> RefCounted:
	var kit = FarmPaths.new()
	kit.material_fn = func(kind: String,
			color: Color, scale: float) -> Material:
		return Textures.material(kind, color, scale)
	return kit

## Shipped anchors in, full shipped route map out:
## {hut, forge, mailbox, spawn, tiki, dock,
## shop_path, gift_field_path, field_gates}.
static func routes(anchors: Dictionary) -> Dictionary:
	var kit = _kit()
	var spawn: Vector2 = anchors["spawn"]
	var tiki: Vector2 = anchors["tiki"]
	var forge: Vector2 = anchors["forge"]
	# Catalog junction reads mailbox.y + 1.5; shipped
	# junction is spawn.y + 5.5. The road only reads
	# mailbox.x, so the anchor y carries the junction.
	var mailbox: Vector2 = anchors["mailbox"]
	var out: Dictionary = kit.routes({
		"house": anchors["hut"],
		"workshop": forge,
		"mailbox": Vector2(mailbox.x, spawn.y + 4.0),
		"spawn": spawn,
		"yard": tiki,
		"dock": anchors["dock"]})
	if out.is_empty():
		return out
	if bool(anchors.get("shop_path", false)):
		# Shop path: dirt only, no stones (Micheal
		# round 142), branched east off the center
		# line to the shop door (door faces farm
		# center, 4.6m out).
		var door_dir := (Vector2.ZERO - forge).normalized()
		var door := forge + door_dir * 4.6
		var from := Vector2(tiki.x, door.y)
		var shop: Array = kit._sample([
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
		var fields: Array = kit._sample([
			Vector2(tiki.x, gift_gate.y),
			Vector2(gift_gate.x * 0.45,
				gift_gate.y + 1.1),
			gift_gate,
			gift_gate.lerp(first_gate, 0.5)
				+ Vector2(0, 0.8),
			first_gate,
		], 1.1)
		out["fields"] = {"points": fields,
			"width": DIRT_WIDTH, "kind": "dirt"}
	return out

## True when a ground point clears every cached route
## by its half width plus margin. Direct map walk,
## same math and cost as shipped.
static func clear_of_paths(p: Vector2,
		route_map: Dictionary,
		margin: float = 0.4) -> bool:
	for id in route_map:
		var route: Dictionary = route_map[id]
		var reach := float(route["width"]) * 0.5 + margin
		var pts: Array = route["points"]
		for i in pts.size() - 1:
			if _seg_dist(p, pts[i], pts[i + 1]) < reach:
				return false
	return true

static func _seg_dist(p: Vector2, a: Vector2,
		b: Vector2) -> float:
	var ab := b - a
	var t := 0.0
	if ab.length_squared() > 0.0001:
		t = clampf((p - a).dot(ab)
			/ ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Build every shipped route under one root.
## height_fn(Vector2) returns terrain height.
## Returns {root, routes} with the full route map
## (shop/fields included) for cached clearance.
static func build(parent: Node, anchors: Dictionary,
		height_fn: Callable) -> Dictionary:
	var kit = _kit()
	var route_map := routes(anchors)
	var spawn: Vector2 = anchors["spawn"]
	var mailbox: Vector2 = anchors["mailbox"]
	var refs: Dictionary = kit.build(parent, {
		"house": anchors["hut"],
		"workshop": anchors["forge"],
		"mailbox": Vector2(mailbox.x, spawn.y + 4.0),
		"spawn": spawn,
		"yard": anchors["tiki"],
		"dock": anchors["dock"]}, height_fn)
	var root_node: Node3D = refs.get("root")
	if root_node == null:
		return {"root": root_node, "routes": route_map}
	# Shipped node names stand.
	var branch := root_node.get_node_or_null(
		"DirtBranchPath")
	if branch:
		branch.name = "DirtDockPath"
	var branch_core := root_node.get_node_or_null(
		"DirtBranchCore")
	if branch_core:
		branch_core.name = "DirtDockCore"
	var dirt_mat := Textures.material("dirt",
		Color(0.6, 0.46, 0.29), 0.8)
	var dirt_core := Textures.material("dirt",
		Color(0.5, 0.37, 0.22), 0.8)
	# Dirt pathing under the stone texture (Micheal
	# round 131): worn dirt bed wider than the
	# stones, darker core, stones on top. Tiki path
	# only; shop path is dirt alone.
	var stone_route: Dictionary = route_map["stone"]
	var bed := {"points": stone_route["points"],
		"width": STONE_WIDTH + 0.7}
	kit._ribbon(root_node, bed, dirt_mat, height_fn,
		"StonePathDirt", -0.02)
	var core := {"points": stone_route["points"],
		"width": STONE_WIDTH * 0.55}
	kit._ribbon(root_node, core, dirt_core, height_fn,
		"StonePathDirtCore", -0.005)
	# Bed under the stones in child order too, as
	# shipped: move both ahead of the first stone.
	var first_stone := -1
	for i in root_node.get_child_count():
		if str(root_node.get_child(i).name) \
				.begins_with("Stone") \
				and not "Dirt" in str(
					root_node.get_child(i).name):
			first_stone = i
			break
	if first_stone >= 0:
		var bed_node := root_node.get_node(
			"StonePathDirt")
		var core_node := root_node.get_node(
			"StonePathDirtCore")
		root_node.move_child(bed_node, first_stone)
		root_node.move_child(core_node, first_stone + 1)
	if route_map.has("shop"):
		_dirt_ribbon(kit, root_node, route_map["shop"],
			dirt_mat, dirt_core, height_fn, "ShopPath")
	if route_map.has("fields"):
		_dirt_ribbon(kit, root_node, route_map["fields"],
			dirt_mat, dirt_core, height_fn, "FieldPath")
	return {"root": root_node, "routes": route_map}

static func _dirt_ribbon(kit: RefCounted,
		parent: Node, route: Dictionary,
		dirt_mat: Material, dirt_core: Material,
		height_fn: Callable, part_name: String) -> void:
	kit._ribbon(parent, route, dirt_mat, height_fn,
		part_name, 0.0)
	var core := {"points": route["points"],
		"width": float(route["width"]) * 0.55}
	kit._ribbon(parent, core, dirt_core, height_fn,
		part_name + "Core", 0.015)
