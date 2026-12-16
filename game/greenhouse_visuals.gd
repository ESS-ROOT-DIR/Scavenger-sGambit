extends RefCounted
## Greenhouse visuals: glass panels, frame, planter rows inside,
## condensation and lamp glow. Locked state is a ghost outline
## on a foundation slab, like the PC desk slot: promised space,
## nothing glowing. Built state is the real thing. Plain string
## state; unknown falls back to locked. Pure visual, headless-safe.
##
## The one call in farm.gd later:
##   var greenhouse := GreenhouseVisuals.build(self,
##       {"state": "built" if meta.has_greenhouse else "locked",
##        "at": greenhouse_pos})
##   # per frame: GreenhouseVisuals.animate(greenhouse, t)

const Textures := preload("res://addons/skins/textures.gd")

const STATES := ["locked", "built"]
const SIZE := Vector3(7.0, 3.6, 5.0)

static func normalize_state(state: String) -> String:
	return state if state in STATES else "locked"

static func bounds(at: Vector3 = Vector3.ZERO) -> Dictionary:
	return {"center": at + Vector3(0, SIZE.y * 0.5, 0), "size": SIZE}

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
	s.radial_segments = 10
	s.rings = 6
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

static func _glass(alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.92, 0.95, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic = 0.35
	mat.roughness = 0.12
	return mat

## Build the greenhouse. opts: state, at, seed.
## Returns {root, state, glow, condensation, sway, bounds}.
static func build(parent: Node, opts: Dictionary = {}) -> Dictionary:
	Textures.set_quality("best")
	var state := normalize_state(str(opts.get("state", "locked")))
	var at: Vector3 = opts.get("at", Vector3.ZERO)
	var root := Node3D.new()
	root.name = "Greenhouse"
	root.position = at
	parent.add_child(root)
	var refs := {"root": root, "state": state, "glow": null,
		"condensation": null, "sway": [], "bounds": bounds(at)}
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opts.get("seed", 13579))
	_foundation(root, state)
	if state == "locked":
		_ghost(root)
	else:
		_built(root, refs, rng)
	return refs

## Lamp glow pulse, condensation shimmer, sprout sway.
## Deterministic in t; safe on the locked ghost.
static func animate(refs: Dictionary, t: float) -> void:
	var glow: MeshInstance3D = refs.get("glow")
	if glow:
		var mat := glow.material_override as StandardMaterial3D
		if mat:
			mat.emission_energy_multiplier = 1.6 + sin(t * 2.4) * 0.35
	var condensation: MeshInstance3D = refs.get("condensation")
	if condensation:
		var mat := condensation.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color.a = 0.34 + sin(t * 1.3) * 0.1
	for node in refs.get("sway", []):
		var phase := float(node.get_meta("sway_phase", 0.0))
		node.rotation.z = sin(t * 1.7 + phase) * 0.05

static func _foundation(root: Node3D, state: String) -> void:
	var stone := Textures.material("stone", Color(0.6, 0.58, 0.54), 0.8)
	_mesh(root, _box(Vector3(SIZE.x + 0.5, 0.22, SIZE.z + 0.5)), stone,
		Vector3(0, 0.11, 0), "Foundation")
	if state == "locked":
		# Corner stakes and string line marking the promised plot.
		var bark := Textures.material("bark", Color(0.45, 0.33, 0.2), 0.8)
		for dx in [-1.0, 1.0]:
			for dz in [-1.0, 1.0]:
				_mesh(root, _cone(0.06, 0.04, 0.8), bark,
					Vector3(dx * SIZE.x * 0.5, 0.4, dz * SIZE.z * 0.5),
					"CornerStake")

static func _frame_edges(root: Node3D, mat: Material, part: String) -> void:
	var hw := SIZE.x * 0.5
	var hd := SIZE.z * 0.5
	var wall_h := 2.3
	for dx in [-hw, hw]:
		for dz in [-hd, hd]:
			_mesh(root, _box(Vector3(0.14, wall_h, 0.14)), mat,
				Vector3(dx, wall_h * 0.5 + 0.2, dz), part)
	for dz in [-hd, hd]:
		_mesh(root, _box(Vector3(SIZE.x, 0.12, 0.12)), mat,
			Vector3(0, wall_h + 0.2, dz), part)
	for dx in [-hw, hw]:
		_mesh(root, _box(Vector3(0.12, 0.12, SIZE.z)), mat,
			Vector3(dx, wall_h + 0.2, 0), part)
	# Ridge beam and roof ribs.
	_mesh(root, _box(Vector3(SIZE.x, 0.14, 0.14)), mat,
		Vector3(0, SIZE.y, 0), part)
	for i in 5:
		var x := lerpf(-hw, hw, float(i) / 4.0)
		for side in [-1.0, 1.0]:
			var rib := _mesh(root, _box(Vector3(0.1, 0.1, 2.95)), mat,
				Vector3(x, (wall_h + 0.2 + SIZE.y) * 0.5,
					side * hd * 0.5), part)
			rib.rotation.x = side * atan2(SIZE.y - wall_h - 0.2, hd)

static func _ghost(root: Node3D) -> void:
	var ghost := StandardMaterial3D.new()
	ghost.albedo_color = Color(0.75, 0.9, 0.85, 0.28)
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_frame_edges(root, ghost, "GhostFrame")
	var hw := SIZE.x * 0.5
	var hd := SIZE.z * 0.5
	_mesh(root, _box(Vector3(SIZE.x, 2.3, 0.05)), ghost,
		Vector3(0, 1.35, -hd), "GhostPanel")
	_mesh(root, _box(Vector3(SIZE.x, 2.3, 0.05)), ghost,
		Vector3(0, 1.35, hd), "GhostPanel")
	_mesh(root, _box(Vector3(0.05, 2.3, SIZE.z)), ghost,
		Vector3(-hw, 1.35, 0), "GhostPanel")
	_mesh(root, _box(Vector3(0.05, 2.3, SIZE.z)), ghost,
		Vector3(hw, 1.35, 0), "GhostPanel")

static func _built(root: Node3D, refs: Dictionary,
		rng: RandomNumberGenerator) -> void:
	var frame := Textures.material("metal", Color(0.32, 0.42, 0.38), 0.8)
	_frame_edges(root, frame, "Frame")
	var hw := SIZE.x * 0.5
	var hd := SIZE.z * 0.5
	var glass := _glass(0.3)
	# Wall panels between frame posts.
	for i in 4:
		var x := lerpf(-hw + 0.9, hw - 0.9, float(i) / 3.0)
		_mesh(root, _box(Vector3(1.62, 2.25, 0.04)), glass,
			Vector3(x, 1.35, -hd), "GlassPanel")
		if i != 1:
			_mesh(root, _box(Vector3(1.62, 2.25, 0.04)), glass,
				Vector3(x, 1.35, hd), "GlassPanel")
	for i in 3:
		var z := lerpf(-hd + 0.85, hd - 0.85, float(i) / 2.0)
		_mesh(root, _box(Vector3(0.04, 2.25, 1.55)), glass,
			Vector3(-hw, 1.35, z), "GlassPanel")
		_mesh(root, _box(Vector3(0.04, 2.25, 1.55)), glass,
			Vector3(hw, 1.35, z), "GlassPanel")
	# Pitched glass roof, two slopes.
	var slope := atan2(SIZE.y - 2.5, hd)
	for side in [-1.0, 1.0]:
		var roof := _mesh(root, _box(Vector3(SIZE.x, 0.04, 2.95)), glass,
			Vector3(0, (2.5 + SIZE.y) * 0.5, side * hd * 0.5), "RoofPanel")
		roof.rotation.x = side * slope
	# Door on the front where a panel was skipped.
	var door_x := lerpf(-hw + 0.9, hw - 0.9, 1.0 / 3.0)
	_mesh(root, _box(Vector3(1.1, 2.15, 0.07)), frame,
		Vector3(door_x, 1.28, hd), "DoorFrame")
	_mesh(root, _box(Vector3(0.92, 1.95, 0.05)), _glass(0.42),
		Vector3(door_x, 1.28, hd + 0.02), "DoorGlass")
	_mesh(root, _ball(0.07),
		Textures.material("metal", Color(0.85, 0.7, 0.3), 0.8),
		Vector3(door_x + 0.36, 1.25, hd + 0.1), "DoorKnob")
	# Condensation sheet inside the back glass, shimmered by animate.
	var condensation_mat := StandardMaterial3D.new()
	condensation_mat.albedo_color = Color(0.9, 0.97, 1.0, 0.34)
	condensation_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	condensation_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	refs["condensation"] = _mesh(root,
		_box(Vector3(SIZE.x - 0.4, 1.5, 0.03)), condensation_mat,
		Vector3(0, 1.15, -hd + 0.09), "Condensation")
	for i in 14:
		_mesh(root, _ball(rng.randf_range(0.035, 0.07), 1.3),
			condensation_mat,
			Vector3(rng.randf_range(-hw + 0.4, hw - 0.4),
				rng.randf_range(0.5, 2.2), -hd + 0.13),
			"CondensationDrop")
	# Planter rows: two benches, four boxes each, sprouting crops.
	var plank := Textures.material("plank", Color(0.58, 0.43, 0.27), 0.8)
	var soil := Textures.material("dirt", Color(0.3, 0.2, 0.12), 0.8)
	var leaf_colors := [Color(0.35, 0.75, 0.38), Color(0.55, 0.85, 0.4),
		Color(0.25, 0.62, 0.45), Color(0.7, 0.85, 0.35)]
	for row in [-1.25, 1.25]:
		_mesh(root, _box(Vector3(5.6, 0.12, 1.15)), plank,
			Vector3(0, 0.78, row), "PlanterBench")
		for dx in [-2.6, 2.6]:
			_mesh(root, _box(Vector3(0.14, 0.78, 1.0)), plank,
				Vector3(dx, 0.39, row), "PlanterLeg")
		for i in 4:
			var x := lerpf(-2.1, 2.1, float(i) / 3.0)
			_mesh(root, _box(Vector3(1.15, 0.34, 0.95)), plank,
				Vector3(x, 1.0, row), "PlanterBox")
			_mesh(root, _box(Vector3(1.05, 0.08, 0.85)), soil,
				Vector3(x, 1.2, row), "PlanterSoil")
			for j in 3:
				var sprout := Node3D.new()
				sprout.name = "Sprout"
				sprout.set_meta("part", "Sprout")
				sprout.position = Vector3(x - 0.32 + float(j) * 0.32,
					1.24, row + rng.randf_range(-0.2, 0.2))
				root.add_child(sprout)
				var leaf := Textures.material("leaf",
					leaf_colors[(i + j) % 4], 0.8)
				_mesh(sprout, _cone(0.035, 0.02, 0.42), leaf,
					Vector3(0, 0.21, 0), "SproutStem")
				_mesh(sprout, _ball(0.17, 0.8), leaf,
					Vector3(0, 0.52, 0), "SproutCanopy")
				sprout.set_meta("sway_phase", rng.randf() * TAU)
				refs["sway"].append(sprout)
	# Grow lamp under the ridge: the glow animate pulses.
	_mesh(root, _cone(0.03, 0.03, 0.55), frame,
		Vector3(0, SIZE.y - 0.3, 0), "LampStem")
	refs["glow"] = _mesh(root, _box(Vector3(2.6, 0.09, 0.3)),
		_glow(Color(1.0, 0.85, 0.55), 1.6),
		Vector3(0, SIZE.y - 0.62, 0), "GrowLamp")
	# Mist particles drifting over the rows.
	var mist := GPUParticles3D.new()
	mist.name = "Mist"
	mist.set_meta("part", "Mist")
	mist.amount = 36
	mist.lifetime = 2.6
	mist.position = Vector3(0, 1.7, 0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.08
	pm.initial_velocity_max = 0.2
	pm.gravity = Vector3.ZERO
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(2.8, 0.2, 1.6)
	mist.process_material = pm
	var dot := SphereMesh.new()
	dot.radius = 0.09
	dot.height = 0.18
	var dot_mat := StandardMaterial3D.new()
	dot_mat.albedo_color = Color(0.92, 0.98, 1.0, 0.35)
	dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot.material = dot_mat
	mist.draw_pass_1 = dot
	root.add_child(mist)
