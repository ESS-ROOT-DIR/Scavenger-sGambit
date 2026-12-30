class_name CountdownRingToolkit
extends Control
## Countdown ring: animated countdown, accurate.
## The arc drains exactly with seconds left over
## total, a gem rides the arc head, small gems mark
## each whole second (totals up to MAX_TICK_SECONDS).
## Pure draw, no input, no clock of its own: the
## caller feeds left/total every tick so the ring
## can never lie about the timer. Palette vars are
## caller-recolorable; defaults are the shipped look.
## Install: one preload line; delete to uninstall.
##
## Junk is inert, never a script error: NAN palette
## channels read shipped and clamp, a poisoned
## fraction/total self-heals, honest feeds land.
## Round 138: set_left takes Variant (typed args
## script-errored on junk), bool feeds hold the
## last honest arc, junk palette values read
## shipped (named colors still honor), junk state
## repairs, huge totals cap with fraction kept.
## Round 177: string/container feeds land (bool is
## not a number, padded/cased keys exact-first),
## array/dict/wrapped palette shapes land, string/
## container state lands instead of repairing.

var gold: Variant = Color(0.92, 0.72, 0.28)
var gold_light: Variant = Color(1.0, 0.88, 0.5)
var gem: Variant = Color(0.62, 0.3, 0.95)
var gem_light: Variant = Color(0.85, 0.62, 1.0)
var disc: Variant = Color(0.05, 0.02, 0.12, 0.72)

const MAX_TICK_SECONDS := 120
## Hard cap on total, seconds: a finite feed must
## never store verbatim huge.
const MAX_TOTAL := 86400.0

var _fraction: Variant = 1.0
var _total: Variant = 5.0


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
		for key in ["value", "count", "n", "amount", "seconds", "duration", "left", "total", "time", "fraction"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN
static func _channel(v: Variant, shipped: float) -> float:
	var n := _numv(v)
	return shipped if is_nan(n) else clampf(n, 0.0, 1.0)


static func _clean_color(v: Variant,
		shipped: Color) -> Color:
	var c := shipped
	if v is Color:
		c = v
	elif typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		c = Color.from_string(String(v).strip_edges(),
			shipped)
	elif v is Array and v.size() == 1:
		return _clean_color(v[0], shipped)
	elif v is Array and v.size() in [3, 4]:
		return Color(
			_channel(v[0], shipped.r),
			_channel(v[1], shipped.g),
			_channel(v[2], shipped.b),
			_channel(v[3], shipped.a)
				if v.size() == 4 else shipped.a)
	elif v is PackedFloat64Array \
			or v is PackedFloat32Array:
		return _clean_color(Array(v), shipped)
	elif v is Dictionary:
		if _has_key(v, "r") or _has_key(v, "g") \
				or _has_key(v, "b"):
			return Color(
				_channel(_fetch(v, "r"), shipped.r),
				_channel(_fetch(v, "g"), shipped.g),
				_channel(_fetch(v, "b"), shipped.b),
				_channel(_fetch(v, "a"), shipped.a)
					if _has_key(v, "a") else shipped.a)
		for key in ["color", "value"]:
			if _has_key(v, key):
				return _clean_color(_fetch(v, key),
					shipped)
		if v.size() == 1:
			return _clean_color(v.values()[0], shipped)
	return Color(
		shipped.r if is_nan(c.r) else clampf(c.r, 0.0, 1.0),
		shipped.g if is_nan(c.g) else clampf(c.g, 0.0, 1.0),
		shipped.b if is_nan(c.b) else clampf(c.b, 0.0, 1.0),
		shipped.a if is_nan(c.a) else clampf(c.a, 0.0, 1.0))
func _sanitize_palette() -> void:
	gold = _clean_color(gold, Color(0.92, 0.72, 0.28))
	gold_light = _clean_color(gold_light,
		Color(1.0, 0.88, 0.5))
	gem = _clean_color(gem, Color(0.62, 0.3, 0.95))
	gem_light = _clean_color(gem_light,
		Color(0.85, 0.62, 1.0))
	disc = _clean_color(disc, Color(0.05, 0.02, 0.12, 0.72))


static func _num(v: Variant) -> Variant:
	var n := _numv(v)
	return null if is_nan(n) else n


func _clean_state() -> void:
	var f: Variant = _num(_fraction)
	_fraction = 1.0 if f == null or is_nan(f) \
		else clampf(f, 0.0, 1.0)
	var t: Variant = _num(_total)
	if t == null or not is_finite(t) or t <= 0.0:
		_total = 5.0
	else:
		_total = minf(t, MAX_TOTAL)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

## Feed the real timer: left seconds remaining of
## total. Fraction clamps, redraw only on change,
## but endpoints always land exact: the threshold
## must not eat the final drain to empty or the
## refill to full. Junk feeds (NaN left, NaN/inf
## total) are ignored so the last honest arc holds
## instead of snapping full or empty on a typo.
func set_left(left: Variant, total: Variant) -> void:
	_clean_state()
	_sanitize_palette()
	var left_n: Variant = _num(left)
	var total_n: Variant = _num(total)
	if left_n == null or total_n == null \
			or is_nan(left_n) or is_nan(total_n) \
			or is_inf(total_n):
		return
	var left_f: float = left_n
	var total_f: float = total_n
	if total_f > MAX_TOTAL and is_finite(left_f):
		left_f *= MAX_TOTAL / total_f
	var new_total := clampf(total_f, 0.001, MAX_TOTAL)
	var total_changed := not is_equal_approx(
		new_total, _total)
	_total = new_total
	var f := clampf(left_f / _total, 0.0, 1.0)
	var endpoint := f == 0.0 or f == 1.0
	if f != _fraction and (endpoint
			or absf(f - _fraction) > 0.0005):
		_fraction = f
		queue_redraw()
	elif total_changed:
		queue_redraw()

func fraction() -> float:
	_clean_state()
	_sanitize_palette()
	return _fraction

func _draw() -> void:
	_clean_state()
	_sanitize_palette()
	if not size.is_finite():
		return
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 14.0
	if radius < 30.0:
		return
	draw_circle(center, radius + 8.0, disc)
	draw_arc(center, radius, 0.0, TAU, 96,
		Color(gold.r, gold.g, gold.b, 0.25), 10.0, true)
	# Whole-second gem ticks around the ring.
	var seconds := int(round(_total))
	if seconds > MAX_TICK_SECONDS:
		seconds = 0
	for i in seconds:
		var a := -PI * 0.5 + TAU * float(i) / float(seconds)
		var p := center + Vector2(cos(a), sin(a)) * radius
		var lit: bool = _fraction * _total > float(seconds - i - 1)
		draw_circle(p, 5.0,
			gem_light if lit else Color(gem, 0.35))
	# Draining arc, clockwise from the top, gold into
	# purple as time runs out.
	if _fraction > 0.001:
		var col: Color = gold_light.lerp(gem_light,
			1.0 - _fraction)
		draw_arc(center, radius, -PI * 0.5,
			-PI * 0.5 + TAU * _fraction, 96, col, 12.0, true)
		var head_a: float = -PI * 0.5 + TAU * _fraction
		var head := center \
			+ Vector2(cos(head_a), sin(head_a)) * radius
		draw_circle(head, 11.0, gem)
		draw_circle(head, 6.0, gem_light)
		draw_circle(head + Vector2(-3, -3), 2.5,
			Color.WHITE)
