extends RefCounted
## Slow toolkit: one writer for the shared slow slot
## (slow_left / slow_amount / slow_decay / slow_kind).
## Round twenty-seven: writers stamped only slow_left
## and inherited stale amount/decay from the previous
## slow, slow_kind "cold" was never written so the
## wolf-cloak cold resist read nothing, and a weaker
## slow overwrote a live freeze. apply() stamps the
## whole slot every time; a weaker-or-equal slow that
## does not outlast a stronger live one is refused,
## a longer one replaces (duration wins over depth).
## Movement reads the slot once per physics tick into
## the motor's slow_mult target-speed fold; nobody
## multiplies live velocity per tick. No autoload;
## install is one preload line.

## Junk cannot slow forever (adoption slice two,
## Godot Spike guard port): NaN or infinite seconds
## or amount, and zero or negative amount, are
## refused so a junk slow cannot stamp an empty
## slot or erase a stronger live slow by
## outlasting it. Junk metadata reads as zero.
const GameClock := preload(
	"res://addons/game_clock/game_clock.gd")

static func _meta_float(body: Node, key: String) -> float:
	if body == null or not body.has_meta(key):
		return 0.0
	var v: Variant = body.get_meta(key)
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(v)):
		return float(v)
	return 0.0

## Ascension immunity (Micheal 2026-12-23):
## completely invulnerable while ascended, so
## no debuff lands. Body meta ascent_until is
## the one stamp, player and Sable alike.
static func ascended(body: Node) -> bool:
	if body == null:
		return false
	var until := _meta_float(body, "ascent_until")
	return until > GameClock.now()

static func apply(body: Node, seconds: float,
		amount: float = 0.5, decay: bool = false,
		kind: String = "") -> bool:
	if body == null or not is_finite(seconds) \
			or seconds <= 0.0 or not is_finite(amount) \
			or amount <= 0.0 or ascended(body):
		return false
	var amt := clampf(amount, 0.0, 1.0)
	var live_left := maxf(_meta_float(body, "slow_left"), 0.0)
	var live_amount := clampf(
		_meta_float(body, "slow_amount"), 0.0, 1.0) \
		if live_left > 0.0 else 0.0
	if live_left > 0.0 and live_amount > amt \
			and live_left >= seconds:
		return false
	body.set_meta("slow_left", seconds)
	body.set_meta("slow_amount", amt)
	body.set_meta("slow_decay", decay)
	body.set_meta("slow_kind", kind)
	return true

## Expiry clears the whole slot so no later writer can
## inherit a stale amount, decay, or kind.
static func clear(body: Node) -> void:
	if body == null:
		return
	body.set_meta("slow_left", 0.0)
	body.set_meta("slow_amount", 0.0)
	body.set_meta("slow_decay", false)
	body.set_meta("slow_kind", "")
	for kind in STACK_KINDS:
		body.set_meta(kind + "_slow_left", 0.0)
		body.set_meta(kind + "_slow_amount", 0.0)
		body.set_meta(kind + "_slow_decay", false)


## Trap and disengage slows stack (Micheal 2026-12-20),
## exception to the single slot: each owns a slot and
## they multiply, total capped at 95% slow shaping.
## Fire slow stacks the same way (2026-12-22: fire
## damage slows enemies 50%, stacking).
const STACK_KINDS := ["trap", "disengage", "beam", "fire"]
const STACK_MIN_MULT := 0.05


static func apply_stacking(body: Node, kind: String,
		seconds: float, amount: float,
		decay: bool = false) -> bool:
	if body == null or not is_finite(seconds) \
			or seconds <= 0.0 or not is_finite(amount) \
			or amount <= 0.0 \
			or kind not in STACK_KINDS or ascended(body):
		return false
	body.set_meta(kind + "_slow_left", seconds)
	body.set_meta(kind + "_slow_amount",
		clampf(amount, 0.0, 1.0))
	body.set_meta(kind + "_slow_decay", decay)
	return true


## Decay stacking slots, return combined multiplier.
## Vines decay grades 90% down to 10% over its life.
static func tick_stacking_mult(body: Node,
		delta: float, vines_time: float = 5.0) -> float:
	if body == null:
		return 1.0
	# Bad deltas advance nothing but still read;
	# junk vines_time falls back to the settled 5s.
	var step := delta if is_finite(delta) \
		and delta > 0.0 else 0.0
	var vines := vines_time if is_finite(vines_time) \
		and vines_time > 0.0 else 5.0
	var mult := 1.0
	for kind in STACK_KINDS:
		var left := _meta_float(body, kind + "_slow_left")
		if left <= 0.0:
			continue
		left -= step
		body.set_meta(kind + "_slow_left", left)
		if left <= 0.0:
			body.set_meta(kind + "_slow_amount", 0.0)
			body.set_meta(kind + "_slow_decay", false)
			continue
		var amt := clampf(_meta_float(
			body, kind + "_slow_amount"), 0.0, 1.0)
		if kind == "beam":
			# Beam slow decays one stack per second:
			# 5% per stack, cap 5 stacks, 25% total
			# (Micheal 2026-12-21 06:31 EST).
			amt = minf(0.05 * ceilf(left), 0.25)
		elif typeof(body.get_meta(
				kind + "_slow_decay", false)) == TYPE_BOOL \
				and bool(body.get_meta(
					kind + "_slow_decay", false)):
			amt = lerpf(0.10, 0.90, clampf(
				left / maxf(vines, 0.01), 0.0, 1.0))
		mult *= 1.0 - amt
	if not is_finite(mult):
		return 1.0
	return maxf(mult, STACK_MIN_MULT) \
		if mult < 1.0 else 1.0
