extends RefCounted
## CC visuals (Micheal 2026-12-19): stunned, slowed, and
## rooted must read on the body, player and rivals alike,
## no word labels. Stun: gold stars orbit the head. Root
## (rope/vines ensnare): green vine coils climb the legs.
## Slow: a cold blue ring drags at the ankles. One bounded
## node per body, parts built once, visibility follows the
## same meta clocks the movement code reads, so the visual
## can never outlive the effect. Caller ticks update().

const NODE_NAME := "CCVisuals"

static func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

static func _ensure(body: Node3D) -> Node3D:
	var root := body.get_node_or_null(NODE_NAME) as Node3D
	if root != null:
		return root
	root = Node3D.new()
	root.name = NODE_NAME
	body.add_child(root)
	# Stun stars: three gold orbs orbiting above the head.
	var stars := Node3D.new()
	stars.name = "StunStars"
	stars.position = Vector3(0, 2.15, 0)
	root.add_child(stars)
	for i in 3:
		var orb := MeshInstance3D.new()
		orb.name = "Star%d" % i
		var sphere := SphereMesh.new()
		sphere.radius = 0.13
		sphere.height = 0.26
		orb.mesh = sphere
		orb.material_override = _mat(Color(1.0, 0.82, 0.25), 1.6)
		var angle := TAU * float(i) / 3.0
		orb.position = Vector3(cos(angle) * 0.46, 0,
			sin(angle) * 0.46)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stars.add_child(orb)
	# Root coils: vine rings stacked up the legs.
	var coils := Node3D.new()
	coils.name = "RootCoils"
	root.add_child(coils)
	for i in 3:
		var coil := MeshInstance3D.new()
		coil.name = "Coil%d" % i
		var torus := TorusMesh.new()
		torus.inner_radius = 0.52 - float(i) * 0.05
		torus.outer_radius = 0.56 - float(i) * 0.05
		coil.mesh = torus
		coil.material_override = _mat(Color(0.25, 0.85, 0.35), 0.7)
		coil.position = Vector3(0, 0.18 + float(i) * 0.30, 0)
		coil.rotation = Vector3(0.25 * float(i), float(i) * 1.1,
			-0.18 * float(i))
		coil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coils.add_child(coil)
	# Vine strand orbs spiral up the body so the root
	# reads even when coils hide behind cloak or terrain.
	for i in 6:
		var orb := MeshInstance3D.new()
		orb.name = "VineOrb%d" % i
		var sphere := SphereMesh.new()
		sphere.radius = 0.11
		sphere.height = 0.22
		orb.mesh = sphere
		orb.material_override = _mat(Color(0.3, 0.95, 0.4), 1.0)
		var angle := float(i) * 1.15
		orb.position = Vector3(cos(angle) * 0.48,
			0.25 + float(i) * 0.22, sin(angle) * 0.48)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coils.add_child(orb)
	# Slow ring: cold drag ring at the ankles.
	var ring := MeshInstance3D.new()
	ring.name = "SlowRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.52
	torus.outer_radius = 0.66
	ring.mesh = torus
	ring.material_override = _mat(Color(0.45, 0.75, 1.0), 0.9)
	ring.position = Vector3(0, 0.12, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	return root

## Which CC reads on this body right now, from the same
## meta the movement code consumes. Root is the ensnare
## family: vines (slow_decay) or rope-strength slow.
static func state_of(body: Node3D) -> Dictionary:
	var slow_left := float(body.get_meta("slow_left", 0.0))
	var trap_left := float(body.get_meta(
		"trap_slow_left", 0.0))
	var rooted := trap_left > 0.0 or (slow_left > 0.0 and (
		bool(body.get_meta("slow_decay", false))
		or float(body.get_meta("slow_amount", 0.0)) >= 0.9))
	return {
		"stunned": float(body.get_meta("stun_left", 0.0)) > 0.0,
		"rooted": rooted,
		"slowed": (slow_left > 0.0 or float(body.get_meta(
			"disengage_slow_left", 0.0)) > 0.0)
			and not rooted,
	}

static func update(body: Node3D, time: float) -> Dictionary:
	var state := state_of(body)
	var any: bool = state["stunned"] or state["rooted"] \
		or state["slowed"]
	if not any and body.get_node_or_null(NODE_NAME) == null:
		return state
	var root := _ensure(body)
	var stars := root.get_node("StunStars") as Node3D
	stars.visible = bool(state["stunned"])
	if stars.visible:
		stars.rotation.y = time * 5.0
		stars.position.y = 2.15 + sin(time * 7.0) * 0.06
	var coils := root.get_node("RootCoils") as Node3D
	coils.visible = bool(state["rooted"])
	if coils.visible:
		coils.rotation.y = sin(time * 3.0) * 0.35
		var squeeze := 1.0 + sin(time * 6.0) * 0.06
		coils.scale = Vector3(squeeze, 1.0, squeeze)
	var ring := root.get_node("SlowRing") as MeshInstance3D
	ring.visible = bool(state["slowed"])
	if ring.visible:
		ring.rotation.y = time * 2.0
		var pulse := 1.0 + sin(time * 4.0) * 0.08
		ring.scale = Vector3(pulse, 1.0, pulse)
	root.visible = any
	return state
