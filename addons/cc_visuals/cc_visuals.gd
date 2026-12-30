class_name CCVisualsToolkit
extends RefCounted
## CC visuals toolkit: stunned, slowed, and rooted read on
## the body, player and rivals alike, no word labels. Stun:
## gold stars orbit the head. Root (rope/vines ensnare):
## green vine coils climb the legs. Slow: a cold blue ring
## drags at the ankles. One bounded node per body, parts
## built once, visibility follows the same meta clocks the
## caller's movement code reads, so the visual can never
## outlive the effect. Caller ticks update() per body.
## Zero dependencies, no tree position, no singleton: every
## function is static and the only state is the visual node
## hung on the caller's body.
##
## Junk is inert, never a script error: null body
## reads clean, junk meta/config/threshold/head/
## colors read shipped or clamp, junk time wraps
## finite, missing visual children never break it.
##
##   # movement code owns the clocks, e.g. body.set_meta(
##   #     "stun_left", 1.2) while stunned; each frame:
##   CCVisualsToolkit.update(body, time)
##
## Meta key names and the root threshold are caller config
## (defaults below); colors and head height apply when the
## visual node is first built. Remove this folder and the
## caller's tick to uninstall; bodies stop showing CC and
## nothing else notices.

const NODE_NAME := "CCVisuals"
const DEFAULT_STUN_META := "stun_left"
const DEFAULT_SLOW_META := "slow_left"
const DEFAULT_SLOW_AMOUNT_META := "slow_amount"
const DEFAULT_SLOW_DECAY_META := "slow_decay"
## A slow at or above this amount reads as a root, as does
## any decaying (ensnare-family) slow.
const DEFAULT_ROOT_THRESHOLD := 0.9
const DEFAULT_HEAD_HEIGHT := 2.15


static func _clean_color(raw: Variant,
		fallback: Color) -> Color:
	if not raw is Color:
		return fallback
	var c: Color = raw
	return Color(
		fallback.r if is_nan(c.r) else clampf(c.r, 0.0, 1.0),
		fallback.g if is_nan(c.g) else clampf(c.g, 0.0, 1.0),
		fallback.b if is_nan(c.b) else clampf(c.b, 0.0, 1.0),
		fallback.a if is_nan(c.a) else clampf(c.a, 0.0, 1.0))


static func _clean_number(raw: Variant, fallback: float,
		lo: float, hi: float) -> float:
	if typeof(raw) != TYPE_INT and typeof(raw) != TYPE_FLOAT:
		return fallback
	var value := float(raw)
	return fallback if is_nan(value) \
		else clampf(value, lo, hi)


static func _clean_key(raw: Variant, fallback: String) -> String:
	if raw is String and not String(raw).strip_edges().is_empty():
		return String(raw)
	return fallback


static func _seconds(body: Node3D, key: String) -> float:
	return _clean_number(body.get_meta(key, 0.0), 0.0,
		0.0, 86400.0)


static func _mat(raw: Variant, fallback: Color,
		glow: float = 0.0) -> StandardMaterial3D:
	var color := _clean_color(raw, fallback)
	glow = _clean_number(glow, 0.0, 0.0, 64.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func _ensure(body: Node3D, config: Dictionary) -> Node3D:
	if not is_instance_valid(body):
		return null
	var root := body.get_node_or_null(NODE_NAME) as Node3D
	if root != null:
		return root
	var head_height := _clean_number(config.get(
		"head_height", DEFAULT_HEAD_HEIGHT),
		DEFAULT_HEAD_HEIGHT, 0.0, 10.0)
	root = Node3D.new()
	root.name = NODE_NAME
	body.add_child(root)
	# Stun stars: three gold orbs orbiting above the head.
	var stars := Node3D.new()
	stars.name = "StunStars"
	stars.position = Vector3(0, head_height, 0)
	root.add_child(stars)
	for i in 3:
		var orb := MeshInstance3D.new()
		orb.name = "Star%d" % i
		var sphere := SphereMesh.new()
		sphere.radius = 0.13
		sphere.height = 0.26
		orb.mesh = sphere
		orb.material_override = _mat(config.get(
			"stun_color", Color(1.0, 0.82, 0.25)),
			Color(1.0, 0.82, 0.25), 1.6)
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
		coil.material_override = _mat(config.get(
			"root_color", Color(0.25, 0.85, 0.35)),
			Color(0.25, 0.85, 0.35), 0.7)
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
		orb.material_override = _mat(config.get(
			"vine_color", Color(0.3, 0.95, 0.4)),
			Color(0.3, 0.95, 0.4), 1.0)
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
	ring.material_override = _mat(config.get(
		"slow_color", Color(0.45, 0.75, 1.0)),
		Color(0.45, 0.75, 1.0), 0.9)
	ring.position = Vector3(0, 0.12, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	return root


## Which CC reads on this body right now, from the same
## meta the caller's movement code consumes. Root is the
## ensnare family: decaying slow, or slow amount at or
## above the root threshold. Config keys: stun_meta,
## slow_meta, slow_amount_meta, slow_decay_meta,
## root_threshold.
static func state_of(body: Node3D,
		config: Dictionary = {}) -> Dictionary:
	if not is_instance_valid(body):
		return {"stunned": false, "rooted": false,
			"slowed": false}
	var slow_left := _seconds(body, _clean_key(
		config.get("slow_meta", DEFAULT_SLOW_META),
		DEFAULT_SLOW_META))
	var decay_raw: Variant = body.get_meta(_clean_key(
		config.get("slow_decay_meta",
			DEFAULT_SLOW_DECAY_META),
		DEFAULT_SLOW_DECAY_META), false)
	var amount := _clean_number(body.get_meta(_clean_key(
		config.get("slow_amount_meta",
			DEFAULT_SLOW_AMOUNT_META),
		DEFAULT_SLOW_AMOUNT_META), 0.0), 0.0, 0.0, 1000.0)
	var threshold := _clean_number(config.get(
		"root_threshold", DEFAULT_ROOT_THRESHOLD),
		DEFAULT_ROOT_THRESHOLD, 0.0, 1000.0)
	var rooted: bool = slow_left > 0.0 and (
		(decay_raw is bool and decay_raw)
		or amount >= threshold)
	return {
		"stunned": _seconds(body, _clean_key(
			config.get("stun_meta", DEFAULT_STUN_META),
			DEFAULT_STUN_META)) > 0.0,
		"rooted": rooted,
		"slowed": slow_left > 0.0 and not rooted,
	}


## Tick one body: builds the bounded visual node on first
## need (never for a clean body), then visibility and
## animation follow state_of(). Returns that state.
## Extra config keys: head_height, stun_color, root_color,
## vine_color, slow_color (build-time only).
static func update(body: Node3D, time: float,
		config: Dictionary = {}) -> Dictionary:
	var state := state_of(body, config)
	if not is_instance_valid(body):
		return state
	var any: bool = state["stunned"] or state["rooted"] \
		or state["slowed"]
	if not any and body.get_node_or_null(NODE_NAME) == null:
		return state
	var root := _ensure(body, config)
	if root == null:
		return state
	var head_height := _clean_number(config.get(
		"head_height", DEFAULT_HEAD_HEIGHT),
		DEFAULT_HEAD_HEIGHT, 0.0, 10.0)
	# Every animation frequency is a whole multiple, so
	# wrapping time to one turn preserves the motion and
	# junk/huge clocks stay finite.
	var t := fmod(time, TAU) if is_finite(time) else 0.0
	var stars := root.get_node_or_null("StunStars") as Node3D
	if stars != null:
		stars.visible = bool(state["stunned"])
		if stars.visible:
			stars.rotation.y = t * 5.0
			stars.position.y = head_height \
				+ sin(t * 7.0) * 0.06
	var coils := root.get_node_or_null("RootCoils") as Node3D
	if coils != null:
		coils.visible = bool(state["rooted"])
		if coils.visible:
			coils.rotation.y = sin(t * 3.0) * 0.35
			var squeeze := 1.0 + sin(t * 6.0) * 0.06
			coils.scale = Vector3(squeeze, 1.0, squeeze)
	var ring := root.get_node_or_null("SlowRing") as MeshInstance3D
	if ring != null:
		ring.visible = bool(state["slowed"])
		if ring.visible:
			ring.rotation.y = t * 2.0
			var pulse := 1.0 + sin(t * 4.0) * 0.08
			ring.scale = Vector3(pulse, 1.0, pulse)
	root.visible = any
	return state


## Remove the visual node from a body, if one was built.
static func clear(body: Node3D) -> void:
	if not is_instance_valid(body):
		return
	var root := body.get_node_or_null(NODE_NAME)
	if root != null:
		body.remove_child(root)
		root.free()
