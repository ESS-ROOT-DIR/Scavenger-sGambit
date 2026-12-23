extends RefCounted
## High-def world detail, performance bounded.
## Ground matte overlay: ONE MultiMesh of grass tuft cones,
## seeded, biome tinted, cast_shadow off. 600 instances,
## 1 draw. Node detail: extra canopy layer + root flare for
## trees, facet shards + crystal for rocks, +2 meshes/node
## bounded by 110 nodes.

const Textures := preload("res://addons/skins/textures.gd")
const TUFTS := 1200
static var _mesh_cache := {}
static func _cyl(key: String, top: float, bottom: float, height: float, segments: int = 64) -> CylinderMesh:
	if not _mesh_cache.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = top; mesh.bottom_radius = bottom; mesh.height = height; mesh.radial_segments = segments
		_mesh_cache[key] = mesh
	return _mesh_cache[key]
static func _prism(key: String, size: Vector3) -> PrismMesh:
	if not _mesh_cache.has(key):
		var mesh := PrismMesh.new(); mesh.size = size; _mesh_cache[key] = mesh
	return _mesh_cache[key]

static func ground_overlay(terrain: RefCounted, biome: String,
		seed_v: int) -> MultiMeshInstance3D:
	var state := ground_overlay_begin(terrain, biome, seed_v)
	while not ground_overlay_step(state, 1 << 30):
		pass
	return state["inst"]

## Resumable overlay build: the transition places tufts in
## budgeted slices behind the cover. The seeded RNG and the
## placed/tries counters live in the state, so chunking
## changes pacing only, never which tufts land where. The
## instance is not added to the world until the caller sees
## the step return true, so unplaced identity transforms
## never render.
static func ground_overlay_begin(terrain: RefCounted,
		biome: String, seed_v: int) -> Dictionary:
	var tint: Color = {"meadow": Color(0.35, 0.6, 0.25),
		"forest": Color(0.25, 0.5, 0.25),
		"desert": Color(0.7, 0.6, 0.35),
		"snow": Color(0.85, 0.9, 0.95),
		"ruin": Color(0.4, 0.55, 0.35),
		"wastes": Color(0.55, 0.45, 0.35),
		"sanctum": Color(0.7, 0.8, 0.9)}.get(biome,
			Color(0.35, 0.6, 0.25))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.01
	cone.bottom_radius = 0.16
	cone.height = 0.42
	cone.radial_segments = 5
	cone.material = Textures.material("leaf", tint, 0.9)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = TUFTS
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v ^ 0x6A55
	var inst := MultiMeshInstance3D.new()
	inst.name = "GroundMatte"
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.custom_aabb = AABB(Vector3(-58, -2, -58),
		Vector3(116, 12, 116))
	return {"terrain": terrain, "mm": mm, "inst": inst,
		"rng": rng, "placed": 0, "tries": 0}

## Place up to max_tries tuft attempts; true when complete.
static func ground_overlay_step(state: Dictionary,
		max_tries: int) -> bool:
	var terrain: RefCounted = state["terrain"]
	var mm: MultiMesh = state["mm"]
	var rng: RandomNumberGenerator = state["rng"]
	var placed: int = int(state["placed"])
	var tries: int = int(state["tries"])
	var slice_tries := 0
	while placed < TUFTS and tries < TUFTS * 4 \
			and slice_tries < max_tries:
		tries += 1
		slice_tries += 1
		var x := rng.randf_range(-56.0, 56.0)
		var z := rng.randf_range(-56.0, 56.0)
		if terrain and terrain.slope_at(x, z) > 0.9:
			continue
		var y: float = terrain.height_at(x, z) if terrain else 0.0
		var s := rng.randf_range(0.7, 1.6)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) \
			.scaled(Vector3(s, s * rng.randf_range(0.8, 1.4), s))
		mm.set_instance_transform(placed,
			Transform3D(basis, Vector3(x, y + 0.18, z)))
		placed += 1
	state["placed"] = placed
	state["tries"] = tries
	if placed >= TUFTS or tries >= TUFTS * 4:
		mm.instance_count = placed
		return true
	return false

## +2 meshes: canopy mid layer + root flare, biome tinted.
static func tree_detail(node: Node3D, tint: Dictionary) -> void:
	var mid := MeshInstance3D.new()
	mid.mesh = _cyl("tree_mid", 0.04, 0.9, 2.0)
	mid.position.y = 3.9
	mid.material_override = Textures.material("leaf",
		(tint["canopy"] as Color).lightened(0.12), 0.9)
	mid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mid)
	var flare := MeshInstance3D.new()
	flare.mesh = _cyl("tree_flare", 0.2, 0.42, 0.35)
	flare.position.y = 0.16
	flare.material_override = Textures.material("bark",
		(tint["trunk"] as Color).darkened(0.15), 0.8)
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(flare)

## +2 meshes: facet shard + crystal glint.
static func rock_detail(node: Node3D, tint: Dictionary,
		kind: String) -> void:
	var shard := MeshInstance3D.new()
	shard.mesh = _prism("rock_shard", Vector3(0.5, 0.9, 0.5))
	shard.position = Vector3(0.45, 0.4, 0.2)
	shard.rotation_degrees = Vector3(12, 30, -18)
	shard.material_override = Textures.material("stone",
		(tint.get("rock", Color(0.5, 0.5, 0.52)) as Color).lightened(0.1), 0.7)
	shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(shard)
	var crystal := MeshInstance3D.new()
	crystal.mesh = _cyl("rock_crystal", 0.01, 0.09, 0.5, 6)
	crystal.position = Vector3(-0.3, 0.75, -0.15)
	crystal.rotation_degrees.z = 20.0
	var cmat := Textures.material("stone",
		Color(0.85, 0.7, 0.56) if kind == "iron" else Color(0.6, 0.65, 0.7), 0.4)
	cmat.emission_enabled = true
	cmat.emission = Color(0.85, 0.7, 0.56) if kind == "iron" \
		else Color(0.5, 0.6, 0.7)
	cmat.emission_energy_multiplier = 0.25
	crystal.material_override = cmat
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(crystal)
