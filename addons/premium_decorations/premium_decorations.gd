extends RefCounted
## Premium decorations (Micheal 2026-12-22, bought the
## first four): super sexy farm props, layered painted
## color, gold trim, real light where it glows. One
## builder per catalog id, ground origin, front +Z.
## Farm owns placement/touch/persistence; this owns art.
## animate(root, t) breathes lights, sparkles, gems.

const HEIGHTS := {
	"stone_lantern": 1.9, "flower_arch": 3.1,
	"koi_statue": 1.7, "crystal_garden": 1.9,
	"golden_scarecrow": 2.6, "vine_gem_gate": 3.3}
const FOOTPRINT := {
	"stone_lantern": 0.75, "flower_arch": 1.7,
	"koi_statue": 1.15, "crystal_garden": 1.1,
	"golden_scarecrow": 0.95, "vine_gem_gate": 1.8}

const STONE := Color(0.52, 0.54, 0.58)
const STONE_DARK := Color(0.36, 0.38, 0.43)
const GOLD := Color(0.95, 0.72, 0.25)
const BARK := Color(0.42, 0.29, 0.17)
const LEAF := Color(0.24, 0.55, 0.26)
const LEAF_LIGHT := Color(0.38, 0.72, 0.34)
const MOSS := Color(0.32, 0.62, 0.30)

static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "PremiumDecor_" + id
	match id:
		"stone_lantern": _lantern(root)
		"flower_arch": _arch(root)
		"koi_statue": _koi(root)
		"crystal_garden": _crystal(root)
		"golden_scarecrow": _scarecrow(root)
		"vine_gem_gate": _gate(root)
	return root

static func animate(root: Node, t: float) -> void:
	if root == null:
		return
	for node in root.find_children("*", "", true, false):
		var n := str(node.name)
		if n.begins_with("FlickerLight") \
				and node is OmniLight3D:
			(node as OmniLight3D).light_energy = \
				1.15 + sin(t * 7.0) * 0.12 \
				+ sin(t * 13.7) * 0.06
		elif n.begins_with("Sparkle") and node is Node3D:
			var base: Vector3 = node.get_meta("base_scale")
			var s := 0.75 + 0.45 * absf(sin(
				t * 2.2 + float(node.get_meta("phase"))))
			(node as Node3D).scale = base * s
		elif n.begins_with("Bob") and node is Node3D:
			(node as Node3D).position.y = \
				float(node.get_meta("base_y")) \
				+ sin(t * 1.8
					+ float(node.get_meta("phase"))) * 0.05
		elif n.begins_with("Sway") and node is Node3D:
			(node as Node3D).rotation.z = sin(
				t * 1.4 + float(node.get_meta("phase"))) * 0.05

# --- small part helpers -----------------------------------

static func _mat(color: Color, rough := 0.75,
		glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

static func _add(parent: Node3D, mesh: Mesh,
		color: Color, pos: Vector3,
		rot := Vector3.ZERO, glow := 0.0,
		part := "Part") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = mesh
	mi.material_override = _mat(color, 0.7, glow)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func _box(parent: Node3D, size: Vector3,
		color: Color, pos: Vector3,
		rot := Vector3.ZERO, glow := 0.0,
		part := "Part") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, color, pos, rot, glow, part)

static func _cyl(parent: Node3D, r_top: float,
		r_bottom: float, h: float, color: Color,
		pos: Vector3, rot := Vector3.ZERO,
		segments := 14, glow := 0.0,
		part := "Part") -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bottom
	mesh.height = h
	mesh.radial_segments = segments
	return _add(parent, mesh, color, pos, rot, glow, part)

static func _ball(parent: Node3D, r: float, color: Color,
		pos: Vector3, squash := Vector3.ONE,
		glow := 0.0, part := "Part") -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	var mi := _add(parent, mesh, color, pos,
		Vector3.ZERO, glow, part)
	mi.scale = squash
	return mi

static func _ring(parent: Node3D, radius: float,
		tube: float, color: Color, pos: Vector3,
		rot := Vector3.ZERO, glow := 0.0,
		part := "Part") -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - tube
	mesh.outer_radius = radius + tube
	mesh.rings = 24
	mesh.ring_segments = 8
	return _add(parent, mesh, color, pos, rot, glow, part)

static func _sparkle(parent: Node3D, pos: Vector3,
		color: Color, phase: float) -> void:
	var s := _ball(parent, 0.045, color, pos,
		Vector3(1, 1.8, 1), 1.6, "Sparkle")
	s.set_meta("base_scale", s.scale)
	s.set_meta("phase", phase)

static func _gem(parent: Node3D, pos: Vector3,
		color: Color, size := 0.16, phase := 0.0) -> void:
	var g := _cyl(parent, 0.01, size * 0.62, size * 1.5,
		color, pos, Vector3(PI, 0, 0), 6, 0.9, "BobGem")
	g.set_meta("base_y", pos.y)
	g.set_meta("phase", phase)
	_cyl(parent, size * 0.62, 0.01, size * 0.8, color,
		pos + Vector3(0, size * 1.1, 0), Vector3.ZERO,
		6, 0.9, "Part")

static func _blossom(parent: Node3D, pos: Vector3,
		r: float, phase: float) -> void:
	var pinks := [Color(0.98, 0.55, 0.72),
		Color(1.0, 0.78, 0.86), Color(0.94, 0.38, 0.58),
		Color(1.0, 0.92, 0.95)]
	var c: Color = pinks[int(phase * 10.0) % pinks.size()]
	var b := _ball(parent, r, c, pos,
		Vector3(1, 0.82, 1), 0.12, "SwayBlossom")
	b.set_meta("phase", phase)
	_ball(parent, r * 0.42, Color(1.0, 0.85, 0.35),
		pos + Vector3(0, r * 0.45, r * 0.55),
		Vector3.ONE, 0.25)

static func _leaf(parent: Node3D, pos: Vector3,
		phase: float) -> void:
	var l := _ball(parent, 0.11,
		LEAF_LIGHT if int(phase * 7.0) % 2 == 0 else LEAF,
		pos, Vector3(1.5, 0.35, 0.8), 0.0, "SwayLeaf")
	l.rotation.y = phase * 2.4
	l.set_meta("phase", phase)

# --- the first four ---------------------------------------

static func _lantern(root: Node3D) -> void:
	# Tiered stone base, moss in the seams.
	_cyl(root, 0.52, 0.62, 0.18, STONE_DARK,
		Vector3(0, 0.09, 0), Vector3.ZERO, 8)
	_cyl(root, 0.42, 0.5, 0.16, STONE,
		Vector3(0, 0.26, 0), Vector3(0, PI / 8.0, 0), 8)
	_ring(root, 0.44, 0.035, GOLD, Vector3(0, 0.35, 0))
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.4
		_ball(root, 0.09, MOSS, Vector3(cos(a) * 0.48,
			0.16, sin(a) * 0.48), Vector3(1.3, 0.5, 1))
	# Pillar with collars.
	_cyl(root, 0.16, 0.2, 0.62, STONE, Vector3(0, 0.65, 0),
		Vector3.ZERO, 8)
	_cyl(root, 0.26, 0.26, 0.1, STONE_DARK,
		Vector3(0, 0.42, 0), Vector3.ZERO, 8)
	_cyl(root, 0.28, 0.24, 0.12, STONE_DARK,
		Vector3(0, 0.98, 0), Vector3.ZERO, 8)
	# Firebox: corner posts, lattice, amber heart.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(0.09, 0.44, 0.09), STONE_DARK,
				Vector3(sx * 0.24, 1.26, sz * 0.24))
	_box(root, Vector3(0.4, 0.36, 0.4),
		Color(1.0, 0.68, 0.25), Vector3(0, 1.26, 0),
		Vector3.ZERO, 1.5, "GlowCore")
	for i in 4:
		var a := TAU * float(i) / 4.0
		var out := Vector3(sin(a), 0, cos(a))
		_box(root, Vector3(0.05, 0.38, 0.03), STONE_DARK,
			out * 0.27 + Vector3(0, 1.26, 0),
			Vector3(0, a, 0))
		_box(root, Vector3(0.44, 0.05, 0.03), STONE_DARK,
			out * 0.27 + Vector3(0, 1.26, 0),
			Vector3(0, a, 0))
	var light := OmniLight3D.new()
	light.name = "FlickerLight"
	light.light_color = Color(1.0, 0.72, 0.38)
	light.light_energy = 1.15
	light.omni_range = 5.5
	light.position = Vector3(0, 1.3, 0)
	root.add_child(light)
	# Sweeping roof, gold eave, finial.
	_box(root, Vector3(0.86, 0.09, 0.86), STONE_DARK,
		Vector3(0, 1.52, 0))
	_ring(root, 0.5, 0.03, GOLD, Vector3(0, 1.48, 0))
	_cyl(root, 0.06, 0.72, 0.42, Color(0.30, 0.34, 0.42),
		Vector3(0, 1.76, 0), Vector3(0, PI / 4.0, 0), 4)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_ball(root, 0.07, GOLD,
				Vector3(sx * 0.44, 1.56, sz * 0.44),
				Vector3.ONE, 0.3)
	_ball(root, 0.1, GOLD, Vector3(0, 2.02, 0),
		Vector3.ONE, 0.35)
	_cyl(root, 0.0, 0.035, 0.22, GOLD, Vector3(0, 2.16, 0),
		Vector3.ZERO, 8, 0.3)
	_sparkle(root, Vector3(0.42, 1.35, 0.3),
		Color(1.0, 0.8, 0.4), 0.7)
	_sparkle(root, Vector3(-0.4, 1.1, -0.25),
		Color(1.0, 0.8, 0.4), 2.1)

static func _arch(root: Node3D) -> void:
	# Twisted vine posts: stacked offset segments.
	for side in [-1.0, 1.0]:
		_cyl(root, 0.34, 0.44, 0.22, STONE_DARK,
			Vector3(side * 1.25, 0.11, 0), Vector3.ZERO, 8)
		_ring(root, 0.3, 0.04, GOLD,
			Vector3(side * 1.25, 0.26, 0))
		for i in 7:
			var y := 0.35 + float(i) * 0.3
			var sway := sin(float(i) * 1.15) * 0.09
			_cyl(root, 0.13, 0.16, 0.36, BARK,
				Vector3(side * 1.25 + sway, y, 0),
				Vector3(0, 0, sway * 1.6), 9)
			_ball(root, 0.1, LEAF, Vector3(
				side * 1.25 - sway * 1.6, y + 0.1, 0.14),
				Vector3(1.2, 0.6, 1))
	# Arc crown of vine segments.
	for i in 11:
		var a := PI * float(i) / 10.0
		var at := Vector3(cos(a) * 1.25,
			2.35 + sin(a) * 0.85, 0)
		_ball(root, 0.17, BARK, at, Vector3(1.25, 0.9, 0.9))
		_leaf(root, at + Vector3(0, 0.14, 0.16),
			float(i) * 0.63)
		_leaf(root, at + Vector3(0.1, 0.05, -0.16),
			float(i) * 0.63 + 1.7)
		if i % 2 == 0:
			_blossom(root, at + Vector3(0, 0.18, 0.2),
				0.15, float(i) * 0.9)
	# Blossom clusters down the posts.
	for side in [-1.0, 1.0]:
		for i in 5:
			var y := 0.8 + float(i) * 0.42
			_blossom(root, Vector3(side * 1.38, y, 0.2),
				0.13, float(i) * 1.3 + side)
			_leaf(root, Vector3(side * 1.08, y + 0.18, 0.18),
				float(i) * 1.1 - side)
	# Hanging gems + center blossom heart.
	_gem(root, Vector3(0, 2.72, 0),
		Color(0.72, 0.4, 1.0), 0.2, 0.4)
	_gem(root, Vector3(-0.72, 2.62, 0),
		Color(0.45, 0.85, 1.0), 0.13, 1.6)
	_gem(root, Vector3(0.72, 2.62, 0),
		Color(1.0, 0.55, 0.8), 0.13, 2.8)
	_blossom(root, Vector3(0, 3.32, 0.12), 0.2, 0.2)
	_sparkle(root, Vector3(0.5, 2.9, 0.35),
		Color(1.0, 0.75, 0.9), 1.2)
	_sparkle(root, Vector3(-0.9, 2.2, 0.3),
		Color(1.0, 0.75, 0.9), 2.6)

static func _koi(root: Node3D) -> void:
	# Stone basin with living-blue water and ripples.
	_cyl(root, 1.0, 1.12, 0.34, STONE_DARK,
		Vector3(0, 0.17, 0), Vector3.ZERO, 18)
	_cyl(root, 0.92, 0.92, 0.08, Color(0.16, 0.5, 0.85),
		Vector3(0, 0.36, 0), Vector3.ZERO, 24, 0.35)
	_ring(root, 0.55, 0.025, Color(0.65, 0.9, 1.0),
		Vector3(0.1, 0.42, 0.1), Vector3.ZERO, 0.5)
	_ring(root, 0.78, 0.02, Color(0.65, 0.9, 1.0),
		Vector3(0.1, 0.42, 0.1), Vector3.ZERO, 0.4)
	_ring(root, 1.02, 0.04, GOLD, Vector3(0, 0.34, 0))
	for i in 7:
		var a := TAU * float(i) / 7.0 + 0.3
		_ball(root, 0.17, STONE, Vector3(cos(a) * 1.05,
			0.18, sin(a) * 1.05), Vector3(1.2, 0.75, 1))
	# Leaping koi: arced body of tapered segments.
	var orange := Color(0.98, 0.48, 0.14)
	var cream := Color(1.0, 0.94, 0.86)
	var arc := [Vector3(-0.62, 0.5, 0), Vector3(-0.42, 0.86, 0),
		Vector3(-0.12, 1.12, 0), Vector3(0.22, 1.24, 0),
		Vector3(0.52, 1.18, 0), Vector3(0.74, 0.98, 0)]
	var radii := [0.13, 0.2, 0.26, 0.28, 0.24, 0.19]
	for i in arc.size():
		_ball(root, radii[i], orange, arc[i],
			Vector3(1.25, 0.95, 0.8))
		if i in [1, 3, 4]:
			_ball(root, radii[i] * 0.62, cream,
				arc[i] + Vector3(0.05, 0.1, 0.13),
				Vector3(1.2, 0.7, 0.6))
	# Head, eye, whiskers, mouth.
	_ball(root, 0.2, orange, Vector3(0.88, 0.86, 0),
		Vector3(1.2, 0.9, 0.85))
	for sz in [-1.0, 1.0]:
		_ball(root, 0.05, Color(0.08, 0.06, 0.05),
			Vector3(0.96, 0.94, sz * 0.15), Vector3.ONE, 0.2)
		_ball(root, 0.022, Color(1, 1, 1),
			Vector3(0.99, 0.97, sz * 0.17), Vector3.ONE, 0.6)
		_cyl(root, 0.012, 0.02, 0.34, cream,
			Vector3(1.08, 0.78, sz * 0.14),
			Vector3(sz * 0.9, 0, 1.15), 6)
	_ring(root, 0.07, 0.025, Color(0.85, 0.3, 0.2),
		Vector3(1.1, 0.82, 0), Vector3(0, 0, PI / 2.0))
	# Tail + fins, translucent-feel bright.
	var fin := Color(1.0, 0.62, 0.25)
	for sz in [-1.0, 1.0]:
		_cyl(root, 0.02, 0.2, 0.52, fin,
			Vector3(-0.82, 0.42, sz * 0.16),
			Vector3(sz * 0.55, 0, 0.75), 8, 0.25)
		_cyl(root, 0.02, 0.13, 0.36, fin,
			Vector3(0.35, 0.92, sz * 0.28),
			Vector3(sz * 1.05, 0, 0.4), 8, 0.25)
	_cyl(root, 0.02, 0.14, 0.4, fin, Vector3(0.05, 1.42, 0),
		Vector3(0, 0, -0.5), 8, 0.25)
	# Lily pads, lotus, reeds.
	for at in [Vector2(-0.55, 0.45), Vector2(0.45, -0.55),
			Vector2(-0.2, -0.68)]:
		_cyl(root, 0.2, 0.2, 0.035, LEAF,
			Vector3(at.x, 0.43, at.y), Vector3.ZERO, 14)
	_blossom(root, Vector3(-0.55, 0.56, 0.45), 0.13, 0.5)
	for i in 4:
		var x := -0.85 + float(i) * 0.12
		_cyl(root, 0.02, 0.03, 0.85, LEAF,
			Vector3(x, 0.75, -0.72), Vector3(0.08, 0, 0.06), 6)
		_cyl(root, 0.045, 0.045, 0.2, BARK,
			Vector3(x + 0.04, 1.22, -0.72), Vector3.ZERO, 8)
	_sparkle(root, Vector3(0.3, 1.55, 0.3),
		Color(0.7, 0.9, 1.0), 0.9)
	_sparkle(root, Vector3(-0.5, 1.15, 0.35),
		Color(0.7, 0.9, 1.0), 2.4)

static func _crystal(root: Node3D) -> void:
	# Dark rock bed, moss, gold veins.
	for i in 8:
		var a := TAU * float(i) / 8.0
		_ball(root, 0.3, Color(0.30, 0.28, 0.36),
			Vector3(cos(a) * 0.62, 0.14, sin(a) * 0.62),
			Vector3(1.25, 0.6, 1))
	_ball(root, 0.55, Color(0.36, 0.33, 0.44),
		Vector3(0, 0.18, 0), Vector3(1.3, 0.55, 1.3))
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.5
		_ball(root, 0.11, MOSS, Vector3(cos(a) * 0.8,
			0.1, sin(a) * 0.8), Vector3(1.4, 0.45, 1))
		_box(root, Vector3(0.3, 0.035, 0.06), GOLD,
			Vector3(cos(a) * 0.55, 0.3, sin(a) * 0.55),
			Vector3(0, -a, 0.2), 0.45)
	# Crystal cluster: tall heart, satellites leaning out.
	var shards := [
		[Vector3(0, 0.95, 0), 1.55, 0.30,
			Color(0.48, 0.22, 0.92), Vector3(0.06, 0, -0.05)],
		[Vector3(-0.42, 0.68, 0.18), 1.05, 0.22,
			Color(0.72, 0.3, 0.95), Vector3(0.15, 0, 0.34)],
		[Vector3(0.44, 0.62, 0.1), 0.95, 0.2,
			Color(0.4, 0.8, 1.0), Vector3(-0.1, 0, -0.36)],
		[Vector3(-0.3, 0.5, -0.36), 0.75, 0.17,
			Color(0.5, 0.45, 1.0), Vector3(-0.34, 0, 0.2)],
		[Vector3(0.34, 0.46, -0.34), 0.68, 0.15,
			Color(1.0, 0.45, 0.85), Vector3(-0.3, 0, -0.22)],
		[Vector3(-0.62, 0.36, -0.05), 0.5, 0.12,
			Color(0.45, 0.95, 0.9), Vector3(0, 0, 0.5)],
		[Vector3(0.64, 0.34, 0.32), 0.46, 0.11,
			Color(0.75, 0.5, 1.0), Vector3(0.3, 0, -0.48)],
		[Vector3(0.08, 0.4, 0.52), 0.55, 0.13,
			Color(0.9, 0.6, 1.0), Vector3(0.42, 0, 0.05)]]
	for s in shards:
		_cyl(root, 0.015, float(s[2]), float(s[1]), s[3],
			s[0], s[4], 6, 0.55)
		_cyl(root, float(s[2]) * 0.55, float(s[2]) * 0.8,
			0.16, GOLD, Vector3(s[0].x, 0.3, s[0].z),
			Vector3.ZERO, 6, 0.35)
	var light := OmniLight3D.new()
	light.name = "FlickerLight"
	light.light_color = Color(0.66, 0.42, 1.0)
	light.light_energy = 0.9
	light.omni_range = 4.5
	light.position = Vector3(0, 1.1, 0)
	root.add_child(light)
	_gem(root, Vector3(0, 2.0, 0),
		Color(0.8, 0.55, 1.0), 0.15, 1.1)
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.8
		_sparkle(root, Vector3(cos(a) * 0.75,
			0.7 + 0.35 * sin(float(i) * 2.1), sin(a) * 0.75),
			Color(0.85, 0.7, 1.0), float(i) * 1.05)
		_blossom(root, Vector3(cos(a) * 0.95, 0.16,
			sin(a) * 0.95), 0.09, float(i) * 0.8)

# --- the next two, same love when bought ------------------

static func _scarecrow(root: Node3D) -> void:
	_cyl(root, 0.5, 0.65, 0.2, Color(0.85, 0.68, 0.3),
		Vector3(0, 0.1, 0), Vector3.ZERO, 12)
	_cyl(root, 0.07, 0.09, 2.2, BARK, Vector3(0, 1.1, 0),
		Vector3.ZERO, 9)
	_cyl(root, 0.055, 0.055, 1.7, BARK, Vector3(0, 1.78, 0),
		Vector3(0, 0, PI / 2.0), 9)
	# Golden coat, belt, scarf.
	_cyl(root, 0.3, 0.52, 1.05, Color(0.95, 0.68, 0.18),
		Vector3(0, 1.28, 0), Vector3.ZERO, 12, 0.18)
	_ring(root, 0.4, 0.06, Color(0.45, 0.25, 0.12),
		Vector3(0, 1.18, 0))
	_box(root, Vector3(0.16, 0.13, 0.05), GOLD,
		Vector3(0, 1.18, 0.43), Vector3.ZERO, 0.4)
	_ring(root, 0.24, 0.075, Color(0.85, 0.22, 0.25),
		Vector3(0, 1.92, 0))
	# Head, stitched smile, straw hat.
	_ball(root, 0.3, Color(0.96, 0.82, 0.58),
		Vector3(0, 2.18, 0))
	for sx in [-1.0, 1.0]:
		_ball(root, 0.045, Color(0.1, 0.08, 0.06),
			Vector3(sx * 0.11, 2.24, 0.27))
		_ball(root, 0.07, Color(0.98, 0.55, 0.45),
			Vector3(sx * 0.19, 2.12, 0.24),
			Vector3(1, 0.7, 0.5))
	_ring(root, 0.11, 0.022, Color(0.35, 0.2, 0.1),
		Vector3(0, 2.1, 0.28), Vector3(PI / 2.0 - 0.35, 0, 0))
	_cyl(root, 0.52, 0.56, 0.06, Color(0.92, 0.74, 0.32),
		Vector3(0, 2.42, 0), Vector3(0.06, 0, 0.1), 16)
	_cyl(root, 0.2, 0.34, 0.34, Color(0.88, 0.68, 0.26),
		Vector3(0, 2.58, 0), Vector3(0.06, 0, 0.1), 14)
	_ring(root, 0.33, 0.045, Color(0.85, 0.22, 0.25),
		Vector3(0, 2.46, 0))
	# Straw hands + crow friend on the arm.
	for sx in [-1.0, 1.0]:
		for i in 4:
			_cyl(root, 0.012, 0.025, 0.34,
				Color(0.95, 0.8, 0.4),
				Vector3(sx * 0.92, 1.72, 0),
				Vector3(0, 0, sx * (0.7 + float(i) * 0.28)), 6)
	_ball(root, 0.14, Color(0.16, 0.16, 0.22),
		Vector3(0.62, 1.98, 0), Vector3(1.25, 0.9, 0.85))
	_ball(root, 0.09, Color(0.16, 0.16, 0.22),
		Vector3(0.78, 2.1, 0))
	_cyl(root, 0.0, 0.035, 0.16, GOLD,
		Vector3(0.92, 2.08, 0), Vector3(0, 0, -PI / 2.0), 8)
	_sparkle(root, Vector3(-0.5, 2.0, 0.35),
		Color(1.0, 0.85, 0.4), 0.6)
	_sparkle(root, Vector3(0.45, 1.3, 0.4),
		Color(1.0, 0.85, 0.4), 2.2)

static func _gate(root: Node3D) -> void:
	for side in [-1.0, 1.0]:
		_cyl(root, 0.4, 0.52, 0.3, STONE_DARK,
			Vector3(side * 1.35, 0.15, 0), Vector3.ZERO, 8)
		_cyl(root, 0.26, 0.32, 2.2, STONE,
			Vector3(side * 1.35, 1.35, 0), Vector3.ZERO, 8)
		_ring(root, 0.32, 0.045, GOLD,
			Vector3(side * 1.35, 0.55, 0))
		_ring(root, 0.3, 0.045, GOLD,
			Vector3(side * 1.35, 2.25, 0))
		_ball(root, 0.2, Color(0.62, 0.32, 1.0),
			Vector3(side * 1.35, 2.62, 0),
			Vector3(0.8, 1.25, 0.8), 0.8)
		for i in 9:
			var y := 0.55 + float(i) * 0.24
			var a: float = float(i) * 1.05 + float(side)
			_leaf(root, Vector3(side * 1.35 + cos(a) * 0.36,
				y, sin(a) * 0.36), float(i) * 0.9)
			if i % 3 == 1:
				_blossom(root, Vector3(
					side * 1.35 + cos(a) * 0.4, y + 0.1,
					sin(a) * 0.4), 0.12, float(i))
	for i in 11:
		var a := PI * float(i) / 10.0
		var at := Vector3(cos(a) * 1.35,
			2.45 + sin(a) * 0.8, 0)
		_ball(root, 0.16, BARK, at, Vector3(1.3, 0.9, 0.9))
		_leaf(root, at + Vector3(0, 0.15, 0.15),
			float(i) * 0.7)
		if i % 2 == 1:
			_gem(root, at + Vector3(0, -0.28, 0),
				Color(0.72, 0.4, 1.0), 0.13, float(i))
	_gem(root, Vector3(0, 3.05, 0),
		Color(0.8, 0.5, 1.0), 0.26, 0.3)
	_blossom(root, Vector3(-1.35, 2.5, 0.25), 0.15, 1.1)
	_blossom(root, Vector3(1.35, 2.5, 0.25), 0.15, 2.3)
	_sparkle(root, Vector3(0.6, 3.0, 0.35),
		Color(0.85, 0.7, 1.0), 1.4)
	_sparkle(root, Vector3(-0.7, 2.6, 0.3),
		Color(0.85, 0.7, 1.0), 2.9)
