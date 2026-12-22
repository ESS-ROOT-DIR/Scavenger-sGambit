extends SceneTree
## Farm paths (Micheal 2026-12-19): paved road from off
## screen behind furnace and house, driveway splitting
## off up to the mailbox, stone path straight to the
## tiki hut, dirt path breaking off curved to the dock.
const Paths := preload("res://addons/farm_paths/farm_paths.gd")
const Layout := preload("res://game/farm_layout.gd")
const Stations := preload(
	"res://addons/cooking_stations/cooking_stations.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func min_dist(p: Vector2, pts: Array) -> float:
	var best := 1e9
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab)
			/ maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best

func _init() -> void:
	var hut := Layout.hut_at()
	var forge := Layout.forge_at()
	var yard := Layout.tiki_at()
	var tiki: Vector2 = Stations.positions(yard,
		(Layout.SPAWN_AT - yard).normalized())["cauldron"]
	var layout := Layout.build(4242, 8)
	var dock: Vector2 = layout["pier"]["landing"]
	var anchors := {"hut": hut, "forge": forge,
		"mailbox": Layout.MAILBOX_AT, "spawn": Layout.SPAWN_AT,
		"tiki": tiki, "dock": dock}
	var r := Paths.routes(anchors)
	var road: Array = r["road"]["points"]
	var drive: Array = r["driveway"]["points"]
	var stone: Array = r["stone"]["points"]
	var dirt: Array = r["dirt"]["points"]
	check("four routes, paved stone dirt kinds",
		r.size() == 4 and r["road"]["kind"] == "paved"
		and r["driveway"]["kind"] == "dirt"
		and r["stone"]["kind"] == "stone"
		and r["dirt"]["kind"] == "dirt", r.keys())
	check("road comes from off screen both ends",
		absf(road[0].x) > Layout.SIZE * 0.5
		and absf(road[road.size() - 1].x) > Layout.SIZE * 0.5,
		[road[0], road[road.size() - 1]])
	var behind := road.all(func(p: Vector2) -> bool:
		return p.y > hut.y + 10.0 and p.y > forge.y + 10.0)
	check("road runs behind house and furnace",
		hut == Vector2(-15, 12) and behind
		and min_dist(hut, road) > 10.0
		and min_dist(forge, road) > 10.0,
		[min_dist(hut, road), min_dist(forge, road)])
	check("road clear of the plot fences",
		min_dist(Layout.FIELD2_AT, road) > 6.0
		and min_dist(Layout.FIELD_AT, road) > 6.0,
		min_dist(Layout.FIELD2_AT, road))
	check("driveway aligned stone line meets stones by mailbox",
		absf(min_dist(drive[0], road)
			- Paths.ROAD_WIDTH * 0.5) < 0.05
		and drive.all(func(p: Vector2) -> bool:
			return absf(p.x - tiki.x) < 0.01)
		and drive[drive.size() - 1].distance_to(
			stone[0]) < 0.6
		and absf(Layout.MAILBOX_AT.x - tiki.x) > 2.0,
		[drive[0], drive[drive.size() - 1], stone[0]])
	check("driveway up to mailbox clear of both buildings",
		min_dist(forge, drive) > 8.0
		and min_dist(hut, drive) > 8.0,
		[min_dist(forge, drive), min_dist(hut, drive)])
	var straight := stone.all(func(p: Vector2) -> bool:
		return absf(p.x - tiki.x) < 0.01)
	check("stone path straight on the tiki line",
		straight and stone.size() > 15, stone.size())
	check("stone path spawn to tiki yard",
		min_dist(Layout.SPAWN_AT, stone) < 1.0
		and stone[stone.size() - 1].distance_to(tiki) < 3.0
		and stone[0].y > Layout.SPAWN_AT.y,
		[stone[0], stone[stone.size() - 1], tiki])
	check("dirt path breaks off the stone path",
		absf(dirt[0].x - tiki.x) < 0.01
		and min_dist(dirt[0], stone) < 0.6, dirt[0])
	# Curved means it bows off the straight line from
	# branch to dock, not a ruler shot.
	var bow := 0.0
	for p in dirt:
		bow = maxf(bow, min_dist(p, [dirt[0], dirt[dirt.size() - 1]]))
	check("dirt path curved to the dock landing",
		bow > 1.5
		and dirt[dirt.size() - 1].distance_to(dock) < 1.0,
		[bow, dirt[dirt.size() - 1], dock])
	# Clearance: on a route is not clear, open grass is.
	check("clearance refuses the road and stone line",
		not Paths.clear_of_paths(road[10], r)
		and not Paths.clear_of_paths(stone[5], r)
		and not Paths.clear_of_paths(dirt[8], r))
	check("clearance allows open grass",
		Paths.clear_of_paths(Vector2(-30, 16), r)
		and Paths.clear_of_paths(Vector2(-8, 18), r))
	# Routes follow anchors, not hard-coded ground:
	# move the front row and the back road follows.
	var moved := anchors.duplicate()
	moved["hut"] = hut + Vector2(0, 5)
	moved["forge"] = forge + Vector2(0, 5)
	var road2: Array = Paths.routes(moved)["road"]["points"]
	var back1 := 0.0
	var back2 := 0.0
	for p in road:
		if absf(p.x - hut.x) < 3.0:
			back1 = p.y
	for p in road2:
		if absf(p.x - hut.x) < 3.0:
			back2 = p.y
	check("back road follows the front-row anchors",
		absf((back2 - back1) - 5.0) < 0.6, [back1, back2])
	# Stone path two wide with gaps (Micheal: currently
	# one wide, make 2/3): route wider than the old
	# one-stone 1.6, rows spaced past a stone diameter
	# so grass shows between rows and each side.
	var min_gap := 1e9
	for i in stone.size() - 1:
		min_gap = minf(min_gap,
			stone[i].distance_to(stone[i + 1]))
	check("stone path wider than one stone",
		float(r["stone"]["width"]) > 2.4,
		r["stone"]["width"])
	check("stone path gaps between rows",
		min_gap > 1.4, min_gap)
	check("dirt road to mailbox, road stays paved",
		r["driveway"]["kind"] == "dirt"
		and r["road"]["kind"] == "paved")
	# Built visuals on sloped ground: named parts, dashes,
	# stones, ribbon vertices ride the height callable,
	# and nothing collides.
	var host := Node3D.new()
	root.add_child(host)
	var refs := Paths.build(host, anchors,
		func(p: Vector2) -> float: return p.x * 0.1)
	var proot: Node3D = refs["root"]
	var dashes := 0
	var stones := 0
	var bodies := 0
	for child in proot.get_children():
		if str(child.name).begins_with("RoadDash"):
			dashes += 1
		if str(child.name).begins_with("Stone") \
				and not "Dirt" in str(child.name):
			stones += 1
		if child is StaticBody3D:
			bodies += 1
	check("built road driveway dirt edges dashes stones",
		proot.has_node("PavedRoad") and proot.has_node("Driveway")
		and proot.has_node("DrivewayCore")
		and proot.has_node("DirtDockPath")
		and proot.has_node("RoadEdgeL")
		and proot.has_node("RoadEdgeR")
		and dashes > 10 and stones == stone.size() * 2,
		[dashes, stones])
	check("paths carry no collision", bodies == 0, bodies)
	var road_mesh: MeshInstance3D = proot.get_node("PavedRoad")
	var arrays := road_mesh.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var lo := 1e9
	var hi := -1e9
	for v in verts:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tri := (verts[idx[1]] - verts[idx[0]]).cross(
		verts[idx[2]] - verts[idx[0]])
	check("ribbon winding faces up, not culled", tri.y < 0.0, tri)
	check("ribbon rides terrain height",
		hi - lo > 3.0 and verts.size() == road.size() * 2,
		[lo, hi, verts.size()])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
