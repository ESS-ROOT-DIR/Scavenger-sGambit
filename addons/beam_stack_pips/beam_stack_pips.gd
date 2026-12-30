class_name BeamStackPipsToolkit
extends Node3D
## Beam stack pips: a stack-count readout with no
## words. A row of pooled glowing orbs over a
## target, one lit per stack. The caller calls
## show_stacks(at, stacks) every tick while the
## effect runs; pips self-hide hold_seconds after
## the last call, so decay or losing the target
## reads as pips going out.
## Bounded: max_pips meshes, built once. Caller
## config: max_pips, hold_seconds, spacing,
## pip_radius, color. Set vars before adding to
## the tree, or call configure(opts) any time.
## Pausable by default, so a pause does not hide
## pips while stacks stay frozen; the caller may
## override process_mode after _ready.
## Install: one preload + one instance in the world.
##
## Junk is inert, never a script error: huge
## geometry/hold/emission/target clamp finite,
## NAN color channels read shipped, NAN hold
## self-hides, lit never exceeds the built row.
## Round 139: entry points take Variant (typed args
## script-errored on junk), configure keys normalize
## (strip, lower, StringName, exact wins),
## bool is not a stack count
## or a delta, Vector2 ground and int-twin targets
## land, junk targets hold the last honest row.
## Round 178: string/container config, stacks, and
## delta land (bool is not a number), array/dict/
## wrapped color and target shapes land, wrapped
## opts land; string color still keeps current.

## Default stack cap shown.
const MAX_PIPS := 5
## Default seconds pips stay lit after the last call.
const HOLD_SECONDS := 0.3

var max_pips := MAX_PIPS
var hold_seconds := HOLD_SECONDS
var spacing := 0.28
var pip_radius := 0.11
var color := Color(0.55, 0.88, 1.0)
var emission_energy := 2.0

var _pips: Array = []
var _hold_left := 0.0


static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback
## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return s.to_float()
		return NAN
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedFloat64Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedFloat32Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedInt64Array and v.size() == 1:
		return _numv(v[0])
	if v is PackedInt32Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount", "max_pips", "hold_seconds", "spacing", "pip_radius", "emission_energy", "stacks", "delta", "seconds"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
static func _num(v: Variant) -> float:
	return _numv(v)


## Apply caller config; rebuilds the row. Junk
## values keep the current setting, junk opts
## change nothing. Keys normalize strip/lower.
func configure(opts_in: Variant) -> void:
	var opts: Variant = opts_in
	if opts is Array and opts.size() == 1:
		opts = opts[0]
	if typeof(opts) != TYPE_DICTIONARY:
		return
	for key in ["opts", "config", "options"]:
		if _has_key(opts, key) \
				and typeof(_fetch(opts, key)) \
					== TYPE_DICTIONARY:
			opts = _fetch(opts, key)
			break
	var clean := {}
	for k in opts.keys():
		if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
			var nk := String(k).strip_edges().to_lower()
			if nk not in clean:
				clean[nk] = opts[k]
	for k in opts.keys():
		if typeof(k) == TYPE_STRING \
				and String(k) == String(k).strip_edges() \
					.to_lower():
			clean[String(k)] = opts[k]
	var cap := _num(clean.get("max_pips"))
	if is_finite(cap):
		max_pips = clampi(int(cap), 1, 64)
	var h := _num(clean.get("hold_seconds"))
	if is_finite(h):
		hold_seconds = clampf(h, 0.0, 3600.0)
	var s := _num(clean.get("spacing"))
	if is_finite(s) and s > 0.0:
		spacing = minf(s, 10.0)
	var r := _num(clean.get("pip_radius"))
	if is_finite(r) and r > 0.0:
		pip_radius = minf(r, 5.0)
	if clean.has("color"):
		color = _clean_color(clean.get("color"), color)
	var e := _num(clean.get("emission_energy"))
	if is_finite(e):
		emission_energy = clampf(e, 0.0, 64.0)
	_build()
static func _channel(v: Variant, shipped: float) -> float:
	var n := _numv(v)
	return shipped if is_nan(n) else clampf(n, 0.0, 1.0)


## Color, array/dict/wrapped shapes land; string and
## junk keep the fallback (current or shipped).
static func _clean_color(v: Variant,
		fallback: Color = Color(0.55, 0.88, 1.0)) -> Color:
	if v is Color:
		var c: Color = v
		return Color(
			fallback.r if is_nan(c.r) else clampf(c.r, 0.0, 1.0),
			fallback.g if is_nan(c.g) else clampf(c.g, 0.0, 1.0),
			fallback.b if is_nan(c.b) else clampf(c.b, 0.0, 1.0),
			fallback.a if is_nan(c.a) else clampf(c.a, 0.0, 1.0))
	if v is Array and v.size() == 1:
		return _clean_color(v[0], fallback)
	if v is Array and v.size() in [3, 4]:
		return Color(
			_channel(v[0], fallback.r),
			_channel(v[1], fallback.g),
			_channel(v[2], fallback.b),
			_channel(v[3], fallback.a)
				if v.size() == 4 else fallback.a)
	if v is PackedFloat64Array \
			or v is PackedFloat32Array:
		return _clean_color(Array(v), fallback)
	if v is Dictionary:
		if _has_key(v, "r") or _has_key(v, "g") \
				or _has_key(v, "b"):
			return Color(
				_channel(_fetch(v, "r"), fallback.r),
				_channel(_fetch(v, "g"), fallback.g),
				_channel(_fetch(v, "b"), fallback.b),
				_channel(_fetch(v, "a"), fallback.a)
					if _has_key(v, "a") else fallback.a)
		for key in ["color", "value"]:
			if _has_key(v, key):
				return _clean_color(_fetch(v, key),
					fallback)
		if v.size() == 1:
			return _clean_color(v.values()[0], fallback)
	return fallback
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if _pips.is_empty():
		_build()


## Direct vars are a documented config path, so
## junk set that way sanitizes here, not only in
## configure(): cap stays bounded 1..64, a bad
## hold falls back to the default (never lit
## forever), spacing/radius/emission stay sane.
func _sanitize() -> void:
	max_pips = clampi(max_pips, 1, 64)
	if not is_finite(hold_seconds) \
			or hold_seconds < 0.0:
		hold_seconds = HOLD_SECONDS
	hold_seconds = minf(hold_seconds, 3600.0)
	if not is_finite(spacing) or spacing <= 0.0:
		spacing = 0.28
	spacing = minf(spacing, 10.0)
	if not is_finite(pip_radius) \
			or pip_radius <= 0.0:
		pip_radius = 0.11
	pip_radius = minf(pip_radius, 5.0)
	if not is_finite(emission_energy):
		emission_energy = 2.0
	emission_energy = clampf(emission_energy, 0.0, 64.0)
	color = _clean_color(color)


func _build() -> void:
	_sanitize()
	for pip in _pips:
		remove_child(pip)
		pip.queue_free()
	_pips.clear()
	_hold_left = 0.0
	var mesh := SphereMesh.new()
	mesh.radius = pip_radius
	mesh.height = pip_radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = emission_energy
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mid := float(max_pips - 1) / 2.0
	for i in max_pips:
		var pip := MeshInstance3D.new()
		pip.mesh = mesh
		pip.material_override = mat
		pip.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pip.position = Vector3(
			(float(i) - mid) * spacing, 0.0, 0.0)
		pip.visible = false
		add_child(pip)
		_pips.append(pip)


## Vector3 target, Vector2 ground (x, z), int twins,
## array/dict/string/wrapped shapes; anything else
## or non-finite reads null.
static func _point(v: Variant) -> Variant:
	if v is Vector3:
		return v if v.is_finite() else null
	if v is Vector3i:
		return Vector3(v)
	if v is Vector2:
		return Vector3(v.x, 0.0, v.y) \
			if v.is_finite() else null
	if v is Vector2i:
		return Vector3(v.x, 0.0, v.y)
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges() \
			.trim_prefix("(").trim_suffix(")")
		var parts := s.split(",")
		if parts.size() in [2, 3]:
			var nums := []
			for part in parts:
				nums.append(_numv(part))
			return _point(nums)
		return null
	if v is Array:
		if v.size() == 1:
			return _point(v[0])
		if v.size() in [2, 3]:
			var x := _numv(v[0])
			var y := 0.0 if v.size() == 2 else _numv(v[1])
			var z := _numv(v[1]) if v.size() == 2 \
				else _numv(v[2])
			if is_finite(x) and is_finite(y) \
					and is_finite(z):
				return Vector3(x, y, z)
		return null
	if v is Dictionary:
		if _has_key(v, "x") or _has_key(v, "z"):
			var x := _numv(_fetch(v, "x"))
			var y := _numv(_fetch(v, "y", 0.0))
			var z := _numv(_fetch(v, "z"))
			if is_finite(x) and is_finite(y) \
					and is_finite(z):
				return Vector3(x, y, z)
			return null
		for key in ["position", "at", "target", "value"]:
			if _has_key(v, key):
				return _point(_fetch(v, key))
		if v.size() == 1:
			return _point(v.values()[0])
	return null
## Light `stacks` pips over `at` and restart the
## hold. Counts clamp to [0, max_pips]; zero and
## junk counts hide now and arm no hold. A junk
## target feed is ignored, last honest row holds.
func show_stacks(at: Variant, stacks: Variant) -> void:
	var point: Variant = _point(at)
	if point == null:
		return
	var target: Vector3 = point
	_sanitize()
	if _pips.is_empty():
		_build()
	global_position = Vector3(
		clampf(target.x, -100000.0, 100000.0),
		clampf(target.y, -100000.0, 100000.0),
		clampf(target.z, -100000.0, 100000.0))
	var count := _num(stacks)
	var want := 0 if is_nan(count) else \
		int(clampf(count, 0.0, 64.0))
	var lit := clampi(want, 0,
		mini(max_pips, _pips.size()))
	for i in _pips.size():
		_pips[i].visible = i < lit
	_hold_left = hold_seconds if lit > 0 else 0.0


## Pips currently lit.
func lit_count() -> int:
	var n := 0
	for pip in _pips:
		if pip.visible:
			n += 1
	return n


## Hide every pip and disarm the hold.
func clear() -> void:
	_hold_left = 0.0
	for pip in _pips:
		pip.visible = false


func _process(delta: Variant) -> void:
	if not is_finite(_hold_left):
		clear()
		return
	var step := _num(delta)
	if _hold_left <= 0.0 or step <= 0.0 \
			or not is_finite(step):
		return
	_hold_left -= step
	if _hold_left <= 0.0:
		clear()
