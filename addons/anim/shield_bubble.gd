extends Node3D
## Shield bubble visual, tweaked for the game: class tints and
## silhouette fit are shipped law (Merlin cyan, Atlas gold,
## Vesta green), alpha tracks fraction at the shipped 0.18
## slope. Self-detecting: finds a sibling Health node
## (shield/shield_max or bubble_total/bubble_cap pools) under
## the same body. Invisible at zero shield, pulses when a hit
## is soaked, flashes on break, shimmers on refill. Catalog
## junk guards merged round 171; catalog tint/fit caller vars
## not taken, class tables below are the caller.

var _health: Node = null
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _last_shield := -1.0
var _pulse := 0.0
var _break_flash := 0.0
var _time := 0.0
var stats := {"pulses": 0, "breaks": 0, "refills": 0}

func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.05
	sphere.height = 2.1
	sphere.radial_segments = 24
	sphere.rings = 12
	_mesh.mesh = sphere
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.45, 0.75, 1.0, 0.0)
	_mat.emission_enabled = true
	_mat.emission = Color(0.35, 0.65, 1.0)
	_mat.emission_energy_multiplier = 0.7
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.position = Vector3(0, 1.0, 0)
	_mesh.visible = false
	add_child(_mesh)

func bind_health(health: Node) -> void:
	_health = health
	_last_shield = -1.0

func _find_health() -> Node:
	if _health != null and is_instance_valid(_health):
		return _health
	var parent := get_parent()
	if parent == null:
		return null
	for child in parent.get_children():
		if ("shield" in child and "shield_max" in child) \
				or (child.has_method("bubble_total")
					and child.has_method("bubble_cap")):
			_health = child
			return child
	return null

func shield_fraction() -> float:
	var health := _find_health()
	if health == null:
		return 0.0
	# Every pool counts (round eighty-one): a
	# Wisp-only bubble shows, and Bulwark beside
	# it never distorts the fraction.
	if health.has_method("bubble_total") \
			and health.has_method("bubble_cap"):
		var total := _num(health.bubble_total())
		var cap := _num(health.bubble_cap())
		if not is_nan(total) and not is_nan(cap) \
				and cap > 0.0:
			return clampf(total / cap, 0.0, 1.0)
	if not ("shield" in health and "shield_max" in health):
		return 0.0
	var shield := _num(health.shield)
	var shield_max := _num(health.shield_max)
	if is_nan(shield) or is_nan(shield_max) \
			or shield_max <= 0.0:
		return 0.0
	return clampf(shield / shield_max, 0.0, 1.0)

## Numeric read or NAN: junk never becomes a number.
func _num(v: Variant) -> float:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(v)):
		return float(v)
	return NAN

func bubble_visible() -> bool:
	return _mesh != null and _mesh.visible

## Class tints distinct at a glance: Merlin ice
## cyan / pale arcane (Micheal 2026-12-21 06:32 EST),
## Shield gold amber, everyone else arcane blue.
func tint_for(class_id: String) -> Color:
	match class_id:
		"mage":
			return Color(0.55, 0.95, 1.0)
		"shield":
			return Color(1.0, 0.72, 0.20)
		"healer":
			return Color(0.45, 1.0, 0.60)
		_:
			return Color(0.45, 0.75, 1.0)

## Bubble fit per pantheon silhouette: Merlin hat tall, Atlas
## globe crown, Lilith wings wide, Hyperion halo. Micheal:
## Merlin bubble must fit body/hat, not clip it.
func fit_for(class_id: String) -> Vector3:
	match class_id:
		"mage":
			return Vector3(0.78, 1.18, 0.78)
		"shield":
			return Vector3(1.20, 1.30, 1.20)
		"phantom":
			return Vector3(1.55, 1.15, 1.05)
		"starfall":
			return Vector3(1.15, 1.35, 1.15)
		"monk":
			return Vector3(1.10, 1.15, 1.10)
		"healer":
			return Vector3(0.82, 1.12, 0.82)
		_:
			return Vector3.ONE

func bubble_alpha() -> float:
	return _mat.albedo_color.a if _mat != null else 0.0

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if _mesh == null or _mat == null:
		return
	if not is_finite(delta) or delta < 0.0:
		delta = 0.0
	_time += delta
	var health := _find_health()
	if health == null:
		_mesh.visible = false
		return
	# Pulse/break tracking reads the plain shield when
	# present, else the multi-pool total (Wisp-only).
	var shield := 0.0
	if "shield" in health:
		var sv := _num(health.shield)
		shield = sv if not is_nan(sv) else 0.0
	elif health.has_method("bubble_total"):
		var tv := _num(health.bubble_total())
		shield = tv if not is_nan(tv) else 0.0
	if _last_shield >= 0.0:
		if shield < _last_shield - 0.01:
			_pulse = 1.0
			stats["pulses"] += 1
			if shield <= 0.0 and _last_shield > 0.0:
				_break_flash = 1.0
				stats["breaks"] += 1
		elif shield > _last_shield + 0.01:
			stats["refills"] += 1
	_last_shield = shield
	_pulse = maxf(_pulse - delta * 5.0, 0.0)
	_break_flash = maxf(_break_flash - delta * 3.0, 0.0)
	var frac := shield_fraction()
	_mesh.visible = frac > 0.0 or _break_flash > 0.0
	if not _mesh.visible:
		return
	var breathe := 1.0 + sin(_time * 2.2) * 0.02
	var scale_factor := breathe * (1.0 + _pulse * 0.10 + _break_flash * 0.35)
	var fit_parent := get_parent()
	var fit := fit_for(str(fit_parent.get("class_id")) if fit_parent != null and fit_parent.get("class_id") != null else "")
	_mesh.scale = fit * scale_factor
	_mesh.position.y = 1.0 * fit.y
	var alpha := 0.10 + frac * 0.18 + _pulse * 0.30 + _break_flash * 0.45
	var parent := get_parent()
	var tint := tint_for(str(parent.get("class_id")) if parent != null and parent.get("class_id") != null else "")
	_mat.albedo_color = Color(tint.r, tint.g, tint.b, clampf(alpha, 0.0, 0.85))
	_mat.emission = tint
	_mat.emission_energy_multiplier = 0.7 + _pulse * 1.6 + _break_flash * 2.5
