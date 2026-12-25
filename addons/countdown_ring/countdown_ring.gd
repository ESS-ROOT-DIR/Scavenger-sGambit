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

var gold := Color(0.92, 0.72, 0.28)
var gold_light := Color(1.0, 0.88, 0.5)
var gem := Color(0.62, 0.3, 0.95)
var gem_light := Color(0.85, 0.62, 1.0)
var disc := Color(0.05, 0.02, 0.12, 0.72)

const MAX_TICK_SECONDS := 120

var _fraction := 1.0
var _total := 5.0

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
func set_left(left: float, total: float) -> void:
	if is_nan(left) or is_nan(total) or is_inf(total):
		return
	var new_total := maxf(total, 0.001)
	var total_changed := not is_equal_approx(
		new_total, _total)
	_total = new_total
	var f := clampf(left / _total, 0.0, 1.0)
	var endpoint := f == 0.0 or f == 1.0
	if f != _fraction and (endpoint
			or absf(f - _fraction) > 0.0005):
		_fraction = f
		queue_redraw()
	elif total_changed:
		queue_redraw()

func fraction() -> float:
	return _fraction

func _draw() -> void:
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
		var lit := _fraction * _total > float(seconds - i - 1)
		draw_circle(p, 5.0,
			gem_light if lit else Color(gem, 0.35))
	# Draining arc, clockwise from the top, gold into
	# purple as time runs out.
	if _fraction > 0.001:
		var col := gold_light.lerp(gem_light,
			1.0 - _fraction)
		draw_arc(center, radius, -PI * 0.5,
			-PI * 0.5 + TAU * _fraction, 96, col, 12.0, true)
		var head_a := -PI * 0.5 + TAU * _fraction
		var head := center \
			+ Vector2(cos(head_a), sin(head_a)) * radius
		draw_circle(head, 11.0, gem)
		draw_circle(head, 6.0, gem_light)
		draw_circle(head + Vector2(-3, -3), 2.5,
			Color.WHITE)
