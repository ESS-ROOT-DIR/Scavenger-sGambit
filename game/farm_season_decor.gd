extends RefCounted
## Seasonal farm decor: one decor set per season, plain string
## input matching season_clock names (spring/summer/autumn/
## winter), no coupling to the clock. Unknown season falls back
## plainly: an empty root, no decor, no crash. Same conventions
## as farm_visuals: explicit Textures kinds, deterministic seed,
## builder returns refs, animate helper runs the motion.
##
## The one call in farm.gd later:
##   var decor := FarmSeasonDecor.build(self, season)
##   # per frame: FarmSeasonDecor.animate(decor, t)

const Textures := preload("res://addons/skins/textures.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")

const SEASONS := ["spring", "summer", "autumn", "winter"]

static func _mesh(parent: Node, mesh: Mesh, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = part_name
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m

static func _cone(r_bottom: float, r_top: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bottom
	c.top_radius = r_top
	c.height = height
	c.radial_segments = 8
	return c

static func _ball(radius: float, squash: float = 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 10
	s.rings = 6
	return s

static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func _sway(refs: Dictionary, node: Node3D, phase: float,
		amp: float = 0.05) -> void:
	node.set_meta("sway_phase", phase)
	node.set_meta("sway_amp", amp)
	refs["sway"].append(node)

## Build one season's decor set. opts: hut_at, forge_at,
## pond_center, fence_rect, seed. Returns {root, season, sway}.
static func build(parent: Node, season: String,
		opts: Dictionary = {}) -> Dictionary:
	Textures.set_quality("best")
	var root := Node3D.new()
	root.name = "SeasonDecor"
	parent.add_child(root)
	var refs := {"root": root, "season": season, "sway": []}
	if season not in SEASONS:
		refs["season"] = ""
		return refs
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opts.get("seed", 20261215))
	var hut_at: Vector2 = opts.get("hut_at", FarmVisuals.HUT_AT)
	var forge_at: Vector2 = opts.get("forge_at", FarmVisuals.FORGE_AT)
	var fence: Rect2 = opts.get("fence_rect", Rect2(8.8, -11.2, 6.4, 6.4))
	match season:
		"spring":
			_spring(root, refs, rng, hut_at, fence)
		"summer":
			_summer(root, refs, rng, fence)
		"autumn":
			_autumn(root, refs, rng, forge_at, fence)
		"winter":
			_winter(root, refs, rng, hut_at, forge_at, fence)
	return refs

## Sway/flutter everything the builder registered. Deterministic
## in t; safe on the plain fallback refs.
static func animate(refs: Dictionary, t: float) -> void:
	for node in refs.get("sway", []):
		var phase := float(node.get_meta("sway_phase", 0.0))
		var amp := float(node.get_meta("sway_amp", 0.05))
		node.rotation.z = sin(t * 1.8 + phase) * amp
		node.rotation.x = cos(t * 1.4 + phase) * amp * 0.6

static func _spring(root: Node3D, refs: Dictionary,
		rng: RandomNumberGenerator, hut_at: Vector2, fence: Rect2) -> void:
	var bark := Textures.material("bark", Color(0.42, 0.3, 0.2), 0.8)
	var blossom := Textures.material("leaf", Color(0.98, 0.72, 0.82), 0.8)
	var blossom_deep := Textures.material("leaf", Color(0.95, 0.55, 0.72), 0.8)
	# Two blossom trees flanking the hut approach.
	for side in [-1.0, 1.0]:
		var at := Vector3(hut_at.x + side * 6.5, 0, hut_at.y - 5.0)
		var tree := Node3D.new()
		tree.name = "BlossomTree"
		tree.position = at
		root.add_child(tree)
		_mesh(tree, _cone(0.28, 0.16, 2.6), bark, Vector3(0, 1.3, 0), "Trunk")
		_mesh(tree, _ball(1.5, 0.8), blossom, Vector3(0, 3.4, 0), "Canopy")
		_mesh(tree, _ball(1.0, 0.8), blossom_deep,
			Vector3(0.9 * side, 2.9, 0.4), "CanopySide")
		_mesh(tree, _ball(0.9, 0.8), blossom,
			Vector3(-0.8 * side, 3.0, -0.5), "CanopySide")
		_sway(refs, tree, side * 1.3, 0.02)
	# Bunting across the plot fence front: two posts, sagging flags.
	var flag_colors := [Color(0.95, 0.5, 0.6), Color(0.55, 0.85, 0.95),
		Color(0.98, 0.85, 0.4), Color(0.65, 0.9, 0.55)]
	var a := Vector3(fence.position.x, 0, fence.end.y + 0.6)
	var b := Vector3(fence.end.x, 0, fence.end.y + 0.6)
	for post_at in [a, b]:
		_mesh(root, _cone(0.06, 0.05, 2.4), bark,
			post_at + Vector3(0, 1.2, 0), "BuntingPost")
	for i in 9:
		var f := float(i + 1) / 10.0
		var at := a.lerp(b, f)
		at.y = 2.35 - sin(f * PI) * 0.45
		var flag := _mesh(root, _box(Vector3(0.34, 0.42, 0.03)),
			Textures.material("cloth", flag_colors[i % 4], 0.8), at, "Flag")
		_sway(refs, flag, float(i) * 0.8, 0.18)
	# Flower patches along the fence.
	for i in 10:
		var at := Vector3(rng.randf_range(fence.position.x, fence.end.x),
			0, fence.end.y + rng.randf_range(0.9, 1.4))
		_mesh(root, _cone(0.03, 0.02, 0.4),
			Textures.material("leaf", Color(0.3, 0.7, 0.35), 0.8),
			at + Vector3(0, 0.2, 0), "FlowerStem")
		_mesh(root, _ball(0.11),
			Textures.material("cloth", flag_colors[i % 4], 0.8),
			at + Vector3(0, 0.45, 0), "Flower")

static func _summer(root: Node3D, refs: Dictionary,
		rng: RandomNumberGenerator, fence: Rect2) -> void:
	var bark := Textures.material("bark", Color(0.45, 0.33, 0.2), 0.8)
	# Shade sail over the plot fence corner: 4 posts, cloth top.
	var sail_at := Vector3(fence.end.x + 2.6, 0, fence.position.y + 1.0)
	for dx in [-1.6, 1.6]:
		for dz in [-1.6, 1.6]:
			_mesh(root, _cone(0.07, 0.06, 2.8), bark,
				sail_at + Vector3(dx, 1.4, dz), "ShadePost")
	var sail := _mesh(root, _box(Vector3(3.8, 0.06, 3.8)),
		Textures.material("cloth", Color(0.96, 0.9, 0.78), 0.8),
		sail_at + Vector3(0, 2.85, 0), "ShadeSail")
	sail.rotation.z = 0.06
	_sway(refs, sail, 0.5, 0.015)
	# Sunflowers along the fence back.
	var stem_mat := Textures.material("leaf", Color(0.28, 0.62, 0.28), 0.8)
	var petal := Textures.material("cloth", Color(0.98, 0.78, 0.18), 0.8)
	var center_mat := Textures.material("dirt", Color(0.35, 0.22, 0.1), 0.8)
	for i in 5:
		var at := Vector3(fence.position.x + float(i) * 1.6, 0,
			fence.position.y - 0.8)
		var flower := Node3D.new()
		flower.name = "Sunflower"
		flower.position = at
		root.add_child(flower)
		var h := rng.randf_range(1.7, 2.2)
		_mesh(flower, _cone(0.045, 0.03, h), stem_mat,
			Vector3(0, h * 0.5, 0), "Stem")
		var head := _mesh(flower, _cone(0.34, 0.34, 0.1), petal,
			Vector3(0, h + 0.15, 0), "Petals")
		head.rotation.x = PI * 0.5 - 0.35
		var disc := _mesh(flower, _cone(0.2, 0.2, 0.12), center_mat,
			Vector3(0, h + 0.18, 0.05), "Disc")
		disc.rotation.x = PI * 0.5 - 0.35
		_sway(refs, flower, float(i) * 1.1, 0.05)
	# Watering cans by the gate.
	var metal := Textures.material("metal", Color(0.45, 0.6, 0.65), 0.8)
	for i in 2:
		var at := Vector3(fence.position.x - 0.8, 0,
			fence.end.y - 0.5 - float(i) * 0.9)
		_mesh(root, _cone(0.26, 0.2, 0.45), metal,
			at + Vector3(0, 0.23, 0), "WateringCan")
		var spout := _mesh(root, _cone(0.05, 0.09, 0.5), metal,
			at + Vector3(0.32, 0.3, 0), "Spout")
		spout.rotation.z = -0.9

static func _autumn(root: Node3D, refs: Dictionary,
		rng: RandomNumberGenerator, forge_at: Vector2, fence: Rect2) -> void:
	var straw := Textures.material("thatch", Color(0.85, 0.68, 0.32), 0.8)
	var plank := Textures.material("plank", Color(0.58, 0.42, 0.26), 0.8)
	# Hay bales stacked by the forge.
	var bale_spots := [Vector3(forge_at.x - 6.0, 0.55, forge_at.y - 3.0),
		Vector3(forge_at.x - 4.7, 0.55, forge_at.y - 3.2),
		Vector3(forge_at.x - 5.35, 1.55, forge_at.y - 3.1)]
	for at in bale_spots:
		var bale := _mesh(root, _cone(0.55, 0.55, 1.1), straw, at, "HayBale")
		bale.rotation.z = PI * 0.5
		bale.rotation.y = rng.randf_range(-0.2, 0.2)
	# Pumpkin pile at the fence corner.
	var pumpkin := Textures.material("cloth", Color(0.92, 0.5, 0.14), 0.8)
	var stem_mat := Textures.material("bark", Color(0.35, 0.45, 0.2), 0.8)
	for i in 6:
		var at := Vector3(fence.end.x + rng.randf_range(0.6, 1.8), 0.3,
			fence.end.y - rng.randf_range(0.0, 1.4))
		var r := rng.randf_range(0.28, 0.45)
		at.y = r * 0.75
		_mesh(root, _ball(r, 0.78), pumpkin, at, "Pumpkin")
		_mesh(root, _cone(0.05, 0.03, 0.18), stem_mat,
			at + Vector3(0, r * 0.8, 0), "PumpkinStem")
	# Apple crates.
	for i in 2:
		var at := Vector3(fence.position.x - 1.2, 0.3,
			fence.position.y + 1.0 + float(i) * 1.1)
		_mesh(root, _box(Vector3(0.9, 0.6, 0.9)), plank, at, "Crate")
		for j in 4:
			_mesh(root, _ball(0.13),
				Textures.material("cloth", Color(0.85, 0.22, 0.18), 0.8),
				at + Vector3(-0.2 + float(j % 2) * 0.4, 0.38,
					-0.2 + float(j / 2) * 0.4), "Apple")
	# Scarecrow watching the plots.
	var crow := Node3D.new()
	crow.name = "Scarecrow"
	crow.position = Vector3(fence.position.x - 1.6, 0,
		(fence.position.y + fence.end.y) * 0.5)
	root.add_child(crow)
	_mesh(crow, _cone(0.06, 0.05, 2.4),
		Textures.material("bark", Color(0.42, 0.3, 0.18), 0.8),
		Vector3(0, 1.2, 0), "Post")
	var arm := _mesh(crow, _cone(0.045, 0.045, 1.7),
		Textures.material("bark", Color(0.42, 0.3, 0.18), 0.8),
		Vector3(0, 1.85, 0), "Arms")
	arm.rotation.z = PI * 0.5
	_mesh(crow, _cone(0.42, 0.18, 1.0),
		Textures.material("cloth", Color(0.55, 0.42, 0.62), 0.8),
		Vector3(0, 1.45, 0), "Body")
	_mesh(crow, _ball(0.26),
		Textures.material("cloth", Color(0.9, 0.8, 0.62), 0.8),
		Vector3(0, 2.25, 0), "Head")
	_mesh(crow, _cone(0.42, 0.42, 0.06), straw, Vector3(0, 2.48, 0), "HatBrim")
	_mesh(crow, _cone(0.24, 0.16, 0.3), straw, Vector3(0, 2.62, 0), "HatTop")
	_sway(refs, crow, 2.2, 0.025)

static func _winter(root: Node3D, refs: Dictionary,
		rng: RandomNumberGenerator, hut_at: Vector2, forge_at: Vector2,
		fence: Rect2) -> void:
	var snow := Textures.material("snow", Color(0.95, 0.97, 1.0), 0.8)
	var leaf := Textures.material("leaf", Color(0.18, 0.45, 0.24), 0.8)
	var berry := Textures.material("cloth", Color(0.85, 0.2, 0.22), 0.8)
	# Wreaths on hut and forge doors.
	for anchor in [hut_at, forge_at]:
		var facing := FarmVisuals.facing_toward(anchor, Vector2.ZERO)
		var at2: Vector2 = anchor + FarmVisuals.door_dir(facing) * 3.45
		var torus := TorusMesh.new()
		torus.inner_radius = 0.34
		torus.outer_radius = 0.52
		torus.rings = 16
		torus.ring_segments = 8
		var wreath := _mesh(root, torus, leaf,
			Vector3(at2.x, 2.1, at2.y), "Wreath")
		wreath.rotation.y = facing
		for i in 6:
			var a := TAU * float(i) / 6.0
			var local := Vector3(cos(a) * 0.43, sin(a) * 0.43, 0.1)
			var berry_node := _mesh(wreath, _ball(0.06), berry, local, "Berry")
			berry_node.position = local
	# Two snowmen, one by the plots, one by the hut.
	var carrot := Textures.material("cloth", Color(0.95, 0.5, 0.15), 0.8)
	var coal := Textures.material("stone", Color(0.12, 0.12, 0.14), 0.8)
	var bark := Textures.material("bark", Color(0.4, 0.28, 0.16), 0.8)
	var spots := [Vector3(fence.end.x + 1.8, 0, fence.end.y + 1.2),
		Vector3(hut_at.x + 5.5, 0, hut_at.y - 4.0)]
	for at in spots:
		var man := Node3D.new()
		man.name = "Snowman"
		man.position = at
		root.add_child(man)
		_mesh(man, _ball(0.62, 0.9), snow, Vector3(0, 0.55, 0), "Base")
		_mesh(man, _ball(0.45, 0.9), snow, Vector3(0, 1.35, 0), "Belly")
		_mesh(man, _ball(0.32), snow, Vector3(0, 2.05, 0), "Head")
		var nose := _mesh(man, _cone(0.07, 0.01, 0.42), carrot,
			Vector3(0, 2.05, 0.42), "Carrot")
		nose.rotation.x = PI * 0.5
		for side in [-1.0, 1.0]:
			_mesh(man, _ball(0.045), coal,
				Vector3(side * 0.11, 2.16, 0.29), "Eye")
			var arm := _mesh(man, _cone(0.035, 0.015, 0.85), bark,
				Vector3(side * 0.62, 1.55, 0), "Arm")
			arm.rotation.z = side * -1.0
		_mesh(man, _ball(0.05), coal, Vector3(0, 1.45, 0.43), "Button")
		_mesh(man, _ball(0.05), coal, Vector3(0, 1.25, 0.45), "Button")
	# Icicles along the fence front rail.
	var ice_mat := StandardMaterial3D.new()
	ice_mat.albedo_color = Color(0.85, 0.93, 1.0, 0.8)
	ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice_mat.metallic = 0.25
	ice_mat.roughness = 0.2
	for i in 12:
		var x := lerpf(fence.position.x, fence.end.x, float(i) / 11.0)
		var len := rng.randf_range(0.25, 0.55)
		_mesh(root, _cone(0.001, 0.05, len), ice_mat,
			Vector3(x, 1.0 - len * 0.5, fence.end.y), "Icicle")
