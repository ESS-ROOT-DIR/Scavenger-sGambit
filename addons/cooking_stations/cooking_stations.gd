extends RefCounted
## Cooking stations at the hut (Micheal 2026-12-19):
## a grill, a tiki cauldron for elixirs, and a brick
## oven for meals, standing in an arc outside the hut
## door as Action stations. Recipes are NOT gated by
## the forge/furnace: a new scavenger who checks the
## farm out gets to work with herbs, berries, bread,
## Chub and swift mint from day one. The forge stays
## the forge (rods, iron work); cooking lives here.
##
## Caller owns panels and economy. This module owns
## where the stations stand, what they look like, which
## station a recipe kind belongs to, and the fire/bubble
## idle animation. One preload line installs it.

const Textures := preload("res://addons/skins/textures.gd")

const ORDER := ["grill", "cauldron", "oven"]
const TITLES := {"grill": "Grill", "cauldron": "Tiki Cauldron",
	"oven": "Brick Oven"}
const ICONS := {"grill": "🔥", "cauldron": "🗿", "oven": "🧱"}
const ACTION_RANGE := 2.8
## Arc outside the hut door: far enough to clear the
## shell and interior, close enough to read as one
## cooking yard with the hut.
const DOOR_DIST := 7.6
const SPREAD := 3.4

## Which station cooks a farm recipe kind. Elixirs
## bubble in the cauldron; bread and foods bake in the
## brick oven. Unknown kinds fall back to the oven so
## a new recipe is never uncookable.
static func station_for_kind(kind: String) -> String:
	return "cauldron" if kind == "elixir" else "oven"

## Station ground spots (Vector2 xz) for a hut at
## hut_at whose door faces door_dir (normalized).
## Grill left, cauldron center, oven right, seen from
## the door looking out.
static func positions(hut_at: Vector2,
		door_dir: Vector2) -> Dictionary:
	var dir := door_dir.normalized()
	var perp := Vector2(-dir.y, dir.x)
	var center := hut_at + dir * DOOR_DIST
	return {"grill": center - perp * SPREAD,
		"cauldron": center,
		"oven": center + perp * SPREAD}

## Nearest station within ACTION_RANGE of a ground
## point, or "" when none. Pure: the farm asks every
## Action press and every prompt refresh.
static func nearest(at: Vector2, spots: Dictionary) -> String:
	var best := ""
	var bd := ACTION_RANGE
	for id in ORDER:
		if not spots.has(id):
			continue
		var d := at.distance_to(spots[id])
		if d < bd:
			bd = d
			best = id
	return best

static func prompt_for(station_id: String) -> String:
	if station_id == "":
		return ""
	return "%s Action: %s" % [str(ICONS.get(station_id, "")),
		str(TITLES.get(station_id, station_id))]

# --- visuals -------------------------------------------------------

static func _mat(kind: String, color: Color,
		scale: float = 0.5) -> StandardMaterial3D:
	return Textures.material(kind, color, scale)

static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.6
	return m

static func _mesh(parent: Node, mesh: Mesh, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = part_name
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m

static func _box(parent: Node, size: Vector3, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, mat, at, part_name)

static func _cyl(parent: Node, r_bottom: float, r_top: float,
		height: float, mat: Material, at: Vector3,
		part_name: String, segments: int = 12) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bottom
	c.top_radius = r_top
	c.height = height
	c.radial_segments = segments
	return _mesh(parent, c, mat, at, part_name)

static func _ball(parent: Node, radius: float, squash: float,
		mat: Material, at: Vector3,
		part_name: String) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 14
	s.rings = 8
	return _mesh(parent, s, mat, at, part_name)

static func _collider(root: Node3D, radius: float,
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

static func _flames(root: Node3D, at: Vector3,
		scale: float, refs: Dictionary) -> void:
	var outer := _cyl(root, 0.30 * scale, 0.02, 0.85 * scale,
		_glow(Color(1.0, 0.45, 0.08), 2.2), at, "FlameOuter", 8)
	var inner := _cyl(root, 0.17 * scale, 0.01, 0.55 * scale,
		_glow(Color(1.0, 0.8, 0.25), 2.8),
		at + Vector3(0, -0.08 * scale, 0), "FlameInner", 8)
	refs["flames"].append({"node": outer, "base": outer.scale,
		"phase": randf() * TAU})
	refs["flames"].append({"node": inner, "base": inner.scale,
		"phase": randf() * TAU})
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 0.9
	light.omni_range = 5.0
	light.position = at + Vector3(0, 0.4, 0)
	root.add_child(light)
	refs["lights"].append(light)

static func _build_grill(root: Node3D, refs: Dictionary) -> void:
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
	# A Chub on the grate, so the station reads at a glance.
	var fish := _ball(root, 0.34, 0.35,
		_mat("scale", Color(0.75, 0.55, 0.3), 0.4),
		Vector3(-0.25, 0.88, 0.05), "GrillingChub")
	fish.scale = Vector3(1.5, 1.0, 0.55)
	fish.rotation.y = 0.4
	_flames(root, Vector3(0.35, 0.55, -0.15), 0.8, refs)
	_collider(root, 1.0, 0.9)

static func _build_cauldron(root: Node3D, refs: Dictionary) -> void:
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

static func _build_oven(root: Node3D, refs: Dictionary) -> void:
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

## Build all three stations under parent. spots from
## positions(); ground_y(id, spot) -> float is the
## caller's terrain height hook. facing_yaw turns each
## station's front (+z local) toward the yard.
## Returns refs {roots, spots, flames, bubbles, lights}.
static func build(parent: Node, spots: Dictionary,
		facing_yaw: float, ground_y: Callable) -> Dictionary:
	var refs := {"roots": {}, "spots": spots, "flames": [],
		"bubbles": [], "lights": [], "brew": null}
	var yard := Node3D.new()
	yard.name = "CookingStations"
	parent.add_child(yard)
	refs["root"] = yard
	for id in ORDER:
		var spot: Vector2 = spots[id]
		var root := Node3D.new()
		root.name = "Station_" + id
		root.position = Vector3(spot.x,
			float(ground_y.call(id, spot)), spot.y)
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
	return refs

## Idle fire/bubble motion. Cheap: a handful of scale
## writes, no allocation, safe every frame.
static func animate(refs: Dictionary, t: float) -> void:
	for f in refs.get("flames", []):
		var node: MeshInstance3D = f["node"]
		if not is_instance_valid(node):
			continue
		var s := 1.0 + sin(t * 9.0 + float(f["phase"])) * 0.16
		node.scale = Vector3(s, 1.0 + sin(t * 11.0
			+ float(f["phase"])) * 0.22, s)
	for b in refs.get("bubbles", []):
		var node: MeshInstance3D = b["node"]
		if not is_instance_valid(node):
			continue
		var lift := (sin(t * 2.6 + float(b["phase"])) * 0.5 + 0.5)
		node.position.y = float(b["base_y"]) + lift * 0.09
		var s := 0.75 + lift * 0.55
		node.scale = Vector3(s, s, s)
	for light in refs.get("lights", []):
		if is_instance_valid(light):
			light.light_energy = 0.85 + sin(t * 8.0
				+ float(light.get_instance_id() % 7)) * 0.15
