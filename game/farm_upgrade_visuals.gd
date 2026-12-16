extends RefCounted
## Farm structure upgrade visuals: tiered dressing for hut, forge,
## fence, pond. Plain int tiers 0-3 per structure, cumulative
## (tier 2 includes tier 1). Out-of-range tiers clamp plainly,
## unknown keys ignored, missing keys are tier 0. Pure visual:
## what a tier costs or unlocks is main lane's call.
##
## The one call in farm.gd later:
##   var upgrades := FarmUpgradeVisuals.build(self,
##       {"hut": 1, "forge": 2, "fence": 1, "pond": 3})
##   # per frame: FarmUpgradeVisuals.animate(upgrades, t)

const Textures := preload("res://addons/skins/textures.gd")
const FarmVisuals := preload("res://game/farm_visuals.gd")

const STRUCTURES := ["hut", "forge", "fence", "pond"]
const MAX_TIER := 3

static func clamp_tier(tier: int) -> int:
	return clampi(tier, 0, MAX_TIER)

static func _mesh(parent: Node, mesh: Mesh, mat: Material,
		at: Vector3, part_name: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = part_name
	m.set_meta("part", part_name)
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
	c.radial_segments = 10
	return c

static func _ball(radius: float, squash: float = 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 12
	s.rings = 8
	return s

static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

static func _particles(parent: Node, at: Vector3, part_name: String,
		amount: int, color: Color, velocity: float,
		spread: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = part_name
	p.set_meta("part", part_name)
	p.amount = amount
	p.lifetime = 1.4
	p.position = at
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = spread
	pm.initial_velocity_min = velocity * 0.7
	pm.initial_velocity_max = velocity
	pm.gravity = Vector3(0, -2.2, 0) if part_name == "FountainJet" else Vector3(0, 0.6, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	p.process_material = pm
	var dot := SphereMesh.new()
	dot.radius = 0.05
	dot.height = 0.1
	dot.material = _glow(color, 1.4)
	p.draw_pass_1 = dot
	parent.add_child(p)
	return p

## Build upgrade dressing. tiers: {hut, forge, fence, pond} ints.
## opts: hut_at, forge_at, pond_center, pond_radius, fence_rect,
## seed. Returns {root, tiers (normalized), sway, glow}.
static func build(parent: Node, tiers: Dictionary,
		opts: Dictionary = {}) -> Dictionary:
	Textures.set_quality("ultra")
	var root := Node3D.new()
	root.name = "FarmUpgrades"
	parent.add_child(root)
	var normalized := {}
	for key in STRUCTURES:
		normalized[key] = clamp_tier(int(tiers.get(key, 0)))
	var refs := {"root": root, "tiers": normalized, "sway": [], "glow": []}
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opts.get("seed", 424242))
	var hut_at: Vector2 = opts.get("hut_at", FarmVisuals.HUT_AT)
	var forge_at: Vector2 = opts.get("forge_at", FarmVisuals.FORGE_AT)
	var pond_center: Vector3 = opts.get("pond_center", Vector3(-18, 0.1, -14))
	var pond_radius := float(opts.get("pond_radius", 6.0))
	var fence: Rect2 = opts.get("fence_rect", Rect2(8.8, -11.2, 6.4, 6.4))
	if normalized["hut"] > 0:
		_hut(root, refs, hut_at, normalized["hut"])
	if normalized["forge"] > 0:
		_forge(root, refs, rng, forge_at, normalized["forge"])
	if normalized["fence"] > 0:
		_fence(root, refs, fence, normalized["fence"])
	if normalized["pond"] > 0:
		_pond(root, refs, rng, pond_center, pond_radius, normalized["pond"])
	return refs

## Banner sway + glow pulse. Safe on tier-0 refs.
static func animate(refs: Dictionary, t: float) -> void:
	for node in refs.get("sway", []):
		var phase := float(node.get_meta("sway_phase", 0.0))
		node.rotation.z = sin(t * 1.9 + phase) * 0.07
	for node in refs.get("glow", []):
		var mat := (node as MeshInstance3D).material_override as StandardMaterial3D
		if mat:
			mat.emission_energy_multiplier = 1.5 + sin(t * 2.6) * 0.45

static func _local(at: Vector2, facing: float, offset: Vector2) -> Vector3:
	var p: Vector2 = at + offset.rotated(-facing)
	return Vector3(p.x, 0, p.y)

static func _hut(root: Node3D, refs: Dictionary, at: Vector2, tier: int) -> void:
	var facing := FarmVisuals.facing_toward(at, Vector2.ZERO)
	var plank := Textures.material("plank", Color(0.62, 0.46, 0.3), 0.8)
	var bark := Textures.material("bark", Color(0.42, 0.3, 0.18), 0.8)
	var thatch := Textures.material("thatch", Color(0.78, 0.62, 0.34), 0.8)
	# Tier 1: porch deck, posts, awning, flower boxes.
	var deck := _mesh(root, _box(Vector3(4.6, 0.22, 2.2)), plank,
		_local(at, facing, Vector2(0, 4.1)) + Vector3(0, 0.11, 0), "HutPorch")
	deck.rotation.y = facing
	for side in [-2.0, 2.0]:
		_mesh(root, _cone(0.09, 0.07, 2.5), bark,
			_local(at, facing, Vector2(side, 5.0)) + Vector3(0, 1.25, 0),
			"HutPorchPost")
	var awning := _mesh(root, _box(Vector3(4.8, 0.1, 2.4)), thatch,
		_local(at, facing, Vector2(0, 4.2)) + Vector3(0, 2.65, 0), "HutAwning")
	awning.rotation.y = facing
	awning.rotation.x = 0.18
	for side in [-2.4, 2.4]:
		var box_at := _local(at, facing, Vector2(side, 3.45))
		var flower_box := _mesh(root, _box(Vector3(1.1, 0.3, 0.35)), plank,
			box_at + Vector3(0, 1.15, 0), "HutFlowerBox")
		flower_box.rotation.y = facing
		for i in 3:
			_mesh(root, _ball(0.13),
				Textures.material("cloth", Color(0.95, 0.55, 0.65), 0.8),
				box_at + Vector3(-0.3 + float(i) * 0.3, 1.42, 0), "HutFlower")
	if tier < 2:
		return
	# Tier 2: stone chimney with smoke, warm windows.
	var stone := Textures.material("stone", Color(0.58, 0.56, 0.52), 0.8)
	var chimney_at := _local(at, facing, Vector2(-2.6, -1.8))
	_mesh(root, _box(Vector3(0.9, 5.6, 0.9)), stone,
		chimney_at + Vector3(0, 2.8, 0), "HutChimney")
	_mesh(root, _box(Vector3(1.15, 0.25, 1.15)), stone,
		chimney_at + Vector3(0, 5.7, 0), "HutChimneyCap")
	_particles(root, chimney_at + Vector3(0, 5.9, 0), "HutSmoke",
		26, Color(0.82, 0.84, 0.88), 0.9, 14.0)
	for side in [-2.4, 2.4]:
		var win := _mesh(root, _box(Vector3(0.85, 0.95, 0.08)),
			_glow(Color(1.0, 0.78, 0.42), 1.5),
			_local(at, facing, Vector2(side, 3.36)) + Vector3(0, 1.95, 0),
			"HutWindow")
		win.rotation.y = facing
		refs["glow"].append(win)
	if tier < 3:
		return
	# Tier 3: banner over the door, gold roof trim, porch lanterns.
	var banner := _mesh(root, _box(Vector3(1.0, 1.5, 0.05)),
		Textures.material("cloth", Color(0.55, 0.25, 0.65), 0.8),
		_local(at, facing, Vector2(0, 3.55)) + Vector3(0, 2.9, 0), "HutBanner")
	banner.rotation.y = facing
	banner.set_meta("sway_phase", 0.7)
	refs["sway"].append(banner)
	var gold := Textures.material("metal", Color(0.92, 0.72, 0.28), 0.8)
	var trim := _mesh(root, _box(Vector3(7.7, 0.18, 7.7)), gold,
		Vector3(at.x, 3.78, at.y), "HutRoofTrim")
	trim.rotation.y = facing
	for side in [-2.0, 2.0]:
		var lamp := _mesh(root, _ball(0.15), _glow(Color(1.0, 0.8, 0.45), 1.8),
			_local(at, facing, Vector2(side, 5.0)) + Vector3(0, 2.3, 0),
			"HutLantern")
		refs["glow"].append(lamp)

static func _forge(root: Node3D, refs: Dictionary,
		rng: RandomNumberGenerator, at: Vector2, tier: int) -> void:
	var facing := FarmVisuals.facing_toward(at, Vector2.ZERO)
	var metal := Textures.material("metal", Color(0.42, 0.44, 0.5), 0.8)
	var plank := Textures.material("plank", Color(0.55, 0.4, 0.25), 0.8)
	# Tier 1: anvil, coal pile, tool rack.
	var anvil_at := _local(at, facing, Vector2(2.6, 4.4))
	_mesh(root, _cone(0.34, 0.42, 0.55),
		Textures.material("bark", Color(0.4, 0.28, 0.16), 0.8),
		anvil_at + Vector3(0, 0.28, 0), "AnvilStump")
	var anvil := _mesh(root, _box(Vector3(1.0, 0.32, 0.42)), metal,
		anvil_at + Vector3(0, 0.72, 0), "Anvil")
	anvil.rotation.y = facing + 0.4
	var coal := Textures.material("stone", Color(0.13, 0.13, 0.15), 0.8)
	for i in 7:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.0, 0.55)
		_mesh(root, _ball(rng.randf_range(0.16, 0.3), 0.8), coal,
			_local(at, facing, Vector2(-3.4, 4.2))
			+ Vector3(cos(a) * d, 0.18, sin(a) * d), "CoalPile")
	var rack := _mesh(root, _box(Vector3(1.6, 1.2, 0.12)), plank,
		_local(at, facing, Vector2(-4.3, 1.5)) + Vector3(0, 1.0, 0), "ToolRack")
	rack.rotation.y = facing + PI * 0.5
	for i in 3:
		var tool := _mesh(root, _box(Vector3(0.09, 0.85, 0.06)), metal,
			_local(at, facing, Vector2(-4.42, 1.0 + float(i) * 0.5))
			+ Vector3(0, 1.0, 0), "Tool")
		tool.rotation.y = facing + PI * 0.5
	if tier < 2:
		return
	# Tier 2: bellows, quench barrel, chimney band.
	var bellows_at := _local(at, facing, Vector2(4.5, 0.8))
	var bellows := _mesh(root, _cone(0.55, 0.18, 1.1),
		Textures.material("cloth", Color(0.62, 0.4, 0.24), 0.8),
		bellows_at + Vector3(0, 0.75, 0), "Bellows")
	bellows.rotation.z = PI * 0.5
	bellows.rotation.y = facing
	var barrel_at := _local(at, facing, Vector2(3.8, 4.6))
	_mesh(root, _cone(0.42, 0.36, 0.95), plank,
		barrel_at + Vector3(0, 0.48, 0), "QuenchBarrel")
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.35, 0.55, 0.75, 0.8)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.metallic = 0.4
	water_mat.roughness = 0.15
	_mesh(root, _cone(0.38, 0.38, 0.05), water_mat,
		barrel_at + Vector3(0, 0.96, 0), "QuenchWater")
	var band := _mesh(root, _cone(0.85, 0.85, 0.3), metal,
		_local(at, facing, Vector2(-3.2, -2.4)) + Vector3(0, 4.9, 0),
		"ForgeChimneyBand")
	band.rotation.y = facing
	if tier < 3:
		return
	# Tier 3: ember core, rune ring, spark fountain.
	var core := _mesh(root, _ball(0.42), _glow(Color(1.0, 0.5, 0.16), 2.0),
		_local(at, facing, Vector2(1.6, 2.6)) + Vector3(0, 1.15, 0), "EmberCore")
	refs["glow"].append(core)
	var stone := Textures.material("stone", Color(0.5, 0.48, 0.55), 0.8)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var rune := _mesh(root, _box(Vector3(0.34, 0.55, 0.2)), stone,
			_local(at, facing, Vector2(1.6 + cos(a) * 1.5, 2.6 + sin(a) * 1.5))
			+ Vector3(0, 0.28, 0), "RuneStone")
		rune.rotation.y = -a
	_particles(root, _local(at, facing, Vector2(1.6, 2.6)) + Vector3(0, 1.3, 0),
		"ForgeSparks", 40, Color(1.0, 0.62, 0.2), 1.8, 22.0)

static func _fence(root: Node3D, refs: Dictionary, fence: Rect2, tier: int) -> void:
	var plank := Textures.material("plank", Color(0.66, 0.5, 0.32), 0.8)
	var bark := Textures.material("bark", Color(0.45, 0.33, 0.2), 0.8)
	var corners := [fence.position, Vector2(fence.end.x, fence.position.y),
		fence.end, Vector2(fence.position.x, fence.end.y)]
	# Tier 1: two rails per side between the posts.
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var mid := (a + b) * 0.5
		var len := a.distance_to(b)
		for h in [0.45, 0.85]:
			var size := Vector3(len, 0.09, 0.07) if absf(b.x - a.x) > absf(b.y - a.y) else Vector3(0.07, 0.09, len)
			_mesh(root, _box(size), plank, Vector3(mid.x, h, mid.y), "FenceRail")
	if tier < 2:
		return
	# Tier 2: gate arch on the front side, gate panel ajar.
	var gate_x := (fence.position.x + fence.end.x) * 0.5
	for side in [-0.85, 0.85]:
		_mesh(root, _cone(0.11, 0.09, 2.3), bark,
			Vector3(gate_x + side, 1.15, fence.end.y), "GatePost")
	_mesh(root, _box(Vector3(2.1, 0.16, 0.14)), plank,
		Vector3(gate_x, 2.35, fence.end.y), "GateLintel")
	var gate := _mesh(root, _box(Vector3(1.5, 1.0, 0.07)), plank,
		Vector3(gate_x - 0.35, 0.62, fence.end.y + 0.35), "GatePanel")
	gate.rotation.y = 0.55
	if tier < 3:
		return
	# Tier 3: stone corner pillars with lantern caps.
	var stone := Textures.material("stone", Color(0.6, 0.58, 0.54), 0.8)
	for corner in corners:
		_mesh(root, _box(Vector3(0.42, 1.5, 0.42)), stone,
			Vector3(corner.x, 0.75, corner.y), "FencePillar")
		var cap := _mesh(root, _ball(0.16), _glow(Color(1.0, 0.8, 0.45), 1.6),
			Vector3(corner.x, 1.68, corner.y), "FenceLantern")
		refs["glow"].append(cap)

static func _pond(root: Node3D, refs: Dictionary,
		rng: RandomNumberGenerator, center: Vector3, radius: float,
		tier: int) -> void:
	# Smooth river stones and cattails only, never brickwork.
	var stone := Textures.material("stone", Color(0.56, 0.55, 0.5), 0.7)
	var leaf := Textures.material("leaf", Color(0.32, 0.64, 0.34), 0.8)
	# Tier 1: stepping stones across, cattail clusters.
	for i in 4:
		var f := float(i) / 3.0
		var at := center + Vector3(lerpf(-radius * 0.7, radius * 0.7, f),
			0.02, sin(f * PI) * radius * 0.25)
		var step := _mesh(root, _ball(0.55, 0.32), stone, at, "SteppingStone")
		step.scale = Vector3(1.25, 1.0, 0.9)
		step.rotation.y = rng.randf() * TAU
	for i in 5:
		var a := rng.randf() * TAU
		var base := center + Vector3(cos(a) * (radius - 0.4), 0,
			sin(a) * (radius - 0.4))
		for j in 3:
			var h := rng.randf_range(1.1, 1.6)
			var at := base + Vector3(rng.randf_range(-0.3, 0.3), 0,
				rng.randf_range(-0.3, 0.3))
			_mesh(root, _cone(0.03, 0.015, h), leaf,
				at + Vector3(0, h * 0.5, 0), "CattailStem")
			_mesh(root, _cone(0.07, 0.07, 0.34),
				Textures.material("bark", Color(0.42, 0.26, 0.12), 0.8),
				at + Vector3(0, h + 0.1, 0), "CattailHead")
	if tier < 2:
		return
	# Tier 2: plank jetty with posts, moored rowboat.
	var plank := Textures.material("plank", Color(0.6, 0.45, 0.28), 0.8)
	var jetty_at := center + Vector3(radius * 0.55, 0.32, radius * 0.35)
	var jetty := _mesh(root, _box(Vector3(3.6, 0.14, 1.2)), plank,
		jetty_at, "Jetty")
	jetty.rotation.y = 0.6
	for dx in [-1.6, 1.6]:
		for dz in [-0.45, 0.45]:
			var off := Vector3(dx, 0, dz).rotated(Vector3.UP, 0.6)
			_mesh(root, _cone(0.08, 0.08, 0.8),
				Textures.material("bark", Color(0.42, 0.3, 0.18), 0.8),
				jetty_at + off + Vector3(0, -0.3, 0), "JettyPost")
	var boat := Node3D.new()
	boat.name = "Rowboat"
	boat.set_meta("part", "Rowboat")
	boat.position = center + Vector3(radius * 0.3, 0.12, radius * 0.62)
	boat.rotation.y = -0.5
	root.add_child(boat)
	var hull := _mesh(boat, _ball(0.85, 0.42), plank, Vector3.ZERO, "BoatHull")
	hull.scale = Vector3(1.7, 1.0, 0.75)
	_mesh(boat, _box(Vector3(1.5, 0.1, 0.85)),
		Textures.material("dirt", Color(0.3, 0.2, 0.12), 0.8),
		Vector3(0, 0.22, 0), "BoatSeat")
	boat.set_meta("sway_phase", 1.9)
	refs["sway"].append(boat)
	if tier < 3:
		return
	# Tier 3: smooth-stone fountain with jet, koi statues.
	_mesh(root, _ball(0.9, 0.55), stone, center + Vector3(0, 0.25, 0),
		"FountainBase")
	_mesh(root, _cone(0.22, 0.34, 1.1), stone,
		center + Vector3(0, 0.95, 0), "FountainStem")
	_mesh(root, _ball(0.62, 0.3), stone, center + Vector3(0, 1.55, 0),
		"FountainBowl")
	_particles(root, center + Vector3(0, 1.75, 0), "FountainJet",
		90, Color(0.75, 0.88, 1.0), 2.6, 16.0)
	var koi_mat := Textures.material("stone", Color(0.72, 0.6, 0.5), 0.7)
	for side in [-1.0, 1.0]:
		var koi := _mesh(root, _ball(0.4, 0.7), koi_mat,
			center + Vector3(side * (radius + 0.9), 0.45, radius * 0.3),
			"KoiStatue")
		koi.scale = Vector3(0.7, 1.0, 1.5)
		koi.rotation.y = side * 0.7
		var fin := _mesh(root, _cone(0.02, 0.22, 0.5), koi_mat,
			center + Vector3(side * (radius + 0.9), 0.95, radius * 0.3 - 0.55),
			"KoiFin")
		fin.rotation.x = -0.7
