extends RefCounted
## Farm interactable prompt markers: floating bobbing glyphs over
## hut/forge/pond/plots/mailbox, state-colored. Plain string kind
## + state inputs; unknown kind falls back to a plain diamond,
## unknown state falls back to empty. Pure visual: what a prompt
## does is farm.gd's call, this only shows where and how ready.
##
## Wired live in farm.gd (2026-12-18): _marker_specs feeds
## hut/forge/pond/plots/mailbox states, _refresh_markers
## rebuilds on signature change, _process animates per frame.

const Textures := preload("res://addons/skins/textures.gd")

const KINDS := ["hut", "tiki", "forge", "pond", "plots", "mailbox"]
const STATES := ["ready", "growing", "empty", "locked"]
## State language: ready is bright and bobs fast (collectible
## language), growing is green and slow, empty is dim and still,
## locked is dark with a padlock and does not bob.
const STATE_STYLE := {
	"ready": {"color": Color(1.0, 0.82, 0.3), "energy": 2.0,
		"bob_amp": 0.22, "bob_speed": 3.2},
	"growing": {"color": Color(0.45, 0.95, 0.5), "energy": 1.1,
		"bob_amp": 0.1, "bob_speed": 1.6},
	"empty": {"color": Color(0.62, 0.66, 0.72), "energy": 0.25,
		"bob_amp": 0.0, "bob_speed": 0.0},
	"locked": {"color": Color(0.38, 0.36, 0.42), "energy": 0.1,
		"bob_amp": 0.0, "bob_speed": 0.0},
}

static func normalize_kind(kind: String) -> String:
	return kind if kind in KINDS else "generic"

static func normalize_state(state: String) -> String:
	return state if state in STATES else "empty"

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

static func _cone(r_bottom: float, r_top: float, height: float,
		segments: int = 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bottom
	c.top_radius = r_top
	c.height = height
	c.radial_segments = segments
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

static func _mat(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

static func _icon(parent: Node3D, kind: String, mat: Material) -> void:
	match kind:
		"hut":
			_mesh(parent, _box(Vector3(0.55, 0.45, 0.55)), mat,
				Vector3(0, -0.1, 0), "IconHutBody")
			var roof := _mesh(parent, _cone(0.55, 0.02, 0.45, 4), mat,
				Vector3(0, 0.35, 0), "IconHutRoof")
			roof.rotation.y = PI * 0.25
		"tiki":
			_mesh(parent, _cone(0.55, 0.03, 0.5), mat,
				Vector3(0, 0.3, 0), "IconTikiRoof")
			_mesh(parent, _box(Vector3(0.16, 0.55, 0.16)), mat,
				Vector3(0, -0.25, 0), "IconTikiPost")
		"forge":
			_mesh(parent, _cone(0.3, 0.02, 0.85), mat,
				Vector3(0, 0.1, 0), "IconFlame")
			_mesh(parent, _ball(0.2), mat, Vector3(0, -0.3, 0), "IconEmber")
		"pond":
			var drop := _mesh(parent, _ball(0.32, 1.25), mat,
				Vector3(0, -0.05, 0), "IconDrop")
			drop.scale = Vector3(0.85, 1.0, 0.85)
			_mesh(parent, _cone(0.2, 0.01, 0.4), mat,
				Vector3(0, 0.42, 0), "IconDropTip")
		"plots":
			_mesh(parent, _cone(0.05, 0.03, 0.55), mat,
				Vector3(0, -0.2, 0), "IconStem")
			for side in [-1.0, 1.0]:
				var leaf := _mesh(parent, _cone(0.2, 0.02, 0.55), mat,
					Vector3(side * 0.22, 0.22, 0), "IconLeaf")
				leaf.rotation.z = side * -0.7
		"mailbox":
			_mesh(parent, _box(Vector3(0.7, 0.45, 0.1)), mat,
				Vector3.ZERO, "IconEnvelope")
			var flap := _mesh(parent, _cone(0.42, 0.01, 0.3, 4), mat,
				Vector3(0, 0.18, 0.02), "IconFlap")
			flap.rotation.x = PI * 0.5
			flap.rotation.y = PI * 0.25
			flap.scale = Vector3(1.0, 1.0, 0.35)
		_:
			var diamond := _mesh(parent, _cone(0.3, 0.01, 0.6, 4), mat,
				Vector3(0, 0.15, 0), "IconDiamond")
			diamond.rotation.y = PI * 0.25
			var lower := _mesh(parent, _cone(0.01, 0.3, 0.6, 4), mat,
				Vector3(0, -0.45, 0), "IconDiamondLower")
			lower.rotation.y = PI * 0.25

## One marker. at is the interactable's ground position; the
## glyph floats height above it over a ground ring.
static func marker(parent: Node, kind: String, state: String,
		at: Vector3, height: float = 3.2) -> Dictionary:
	Textures.set_quality("ultra")
	kind = normalize_kind(kind)
	state = normalize_state(state)
	var style: Dictionary = STATE_STYLE[state]
	var root := Node3D.new()
	root.name = "Marker_" + kind
	root.set_meta("part", "Marker")
	root.position = at
	parent.add_child(root)
	var ring_mat := StandardMaterial3D.new()
	var ring_color: Color = style["color"]
	ring_mat.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 0.55)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 28
	torus.ring_segments = 6
	var ring := _mesh(root, torus, ring_mat, Vector3(0, 0.07, 0), "Ring")
	var icon := Node3D.new()
	icon.name = "Icon"
	icon.position = Vector3(0, height, 0)
	# 0.75: full-size glyph loomed over the action buttons
	# when standing at the mailbox (farm shot 2026-12-18).
	icon.scale = Vector3.ONE * 0.75
	root.add_child(icon)
	_icon(icon, kind, _mat(style["color"], float(style["energy"])))
	# Chevron under the glyph pointing at the spot.
	var chevron := _mesh(icon, _cone(0.01, 0.22, 0.4, 4),
		_mat(style["color"], float(style["energy"]) * 0.8),
		Vector3(0, -0.85, 0), "Chevron")
	chevron.rotation.y = PI * 0.25
	if state == "locked":
		var lock_mat := Textures.material("metal", Color(0.5, 0.5, 0.56), 0.8)
		_mesh(icon, _box(Vector3(0.42, 0.36, 0.16)), lock_mat,
			Vector3(0, -0.05, 0.42), "Padlock")
		var shackle_mesh := TorusMesh.new()
		shackle_mesh.inner_radius = 0.1
		shackle_mesh.outer_radius = 0.17
		shackle_mesh.rings = 14
		shackle_mesh.ring_segments = 6
		var shackle := _mesh(icon, shackle_mesh, lock_mat,
			Vector3(0, 0.22, 0.42), "PadlockShackle")
		shackle.rotation.x = 0.0
	return {"root": root, "icon": icon, "ring": ring, "kind": kind,
		"state": state, "height": height}

## Build a set. specs: Array of {kind, state, at, height?}.
## Returns {root, markers}.
static func build(parent: Node, specs: Array) -> Dictionary:
	var root := Node3D.new()
	root.name = "FarmMarkers"
	parent.add_child(root)
	var markers: Array = []
	for i in specs.size():
		var spec: Dictionary = specs[i]
		var at: Vector3 = spec.get("at", Vector3.ZERO)
		var m := marker(root, str(spec.get("kind", "")),
			str(spec.get("state", "")), at,
			float(spec.get("height", 3.2)))
		m["phase"] = float(i) * 1.37
		markers.append(m)
	return {"root": root, "markers": markers}

## Bob, spin, ring pulse per state. Deterministic in t; safe on
## an empty set.
static func animate(refs: Dictionary, t: float) -> void:
	for m in refs.get("markers", []):
		var style: Dictionary = STATE_STYLE[m["state"]]
		var phase := float(m.get("phase", 0.0))
		var icon: Node3D = m["icon"]
		icon.position.y = float(m["height"]) + sin(
			t * float(style["bob_speed"]) + phase) * float(style["bob_amp"])
		icon.rotation.y = t * (0.9 if m["state"] == "ready" else 0.35) + phase
		var ring: Node3D = m["ring"]
		var pulse := 1.0
		if m["state"] == "ready":
			pulse = 1.0 + sin(t * 3.2 + phase) * 0.18
		elif m["state"] == "growing":
			pulse = 1.0 + sin(t * 1.6 + phase) * 0.07
		ring.scale = Vector3(pulse, 1.0, pulse)
