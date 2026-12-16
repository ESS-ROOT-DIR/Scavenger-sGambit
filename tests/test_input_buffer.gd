extends SceneTree
## Pins for the pure input buffer.
## Positive controls included: press inside window actually
## fires, after expiry actually does not, consume clears so no
## double-fire, coyote allows late jump in grace, denies after.
## Run: godot --headless --fixed-fps 60 -s tests/test_input_buffer.gd

const InputBuffer := preload("res://game/input_buffer.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var buf = InputBuffer.new()

	# Windows match shipped feel for jump/coyote.
	check("jump window shipped 0.12", buf.window_for("jump") == 0.12)
	check("coyote shipped 0.10", buf.coyote_time == 0.10)
	check("unknown action press refused", not buf.press("fly")
		and not buf.is_buffered("fly"))

	# Positive control: press slightly early fires when the
	# window opens (attack pressed during cooldown, ready later).
	buf.press("attack")
	buf.tick(0.10)
	check("press inside window still buffered",
		buf.is_buffered("attack") and buf.remaining("attack") > 0.0)
	check("consume not-ready does not spend press",
		not buf.consume("attack", false) and buf.is_buffered("attack"))
	check("press inside window actually fires", buf.consume("attack"))
	# Positive control: consume clears, no double-fire.
	check("consume clears, no double-fire", not buf.consume("attack")
		and not buf.is_buffered("attack"))

	# Positive control: press after expiry does not fire.
	buf.press("dash")
	buf.tick(0.20)  # dash window 0.15
	check("expired press does not fire", not buf.consume("dash")
		and not buf.is_buffered("dash"))
	buf.press("interact")
	var expired: Array = buf.tick(0.25)
	check("tick reports expired actions", expired == ["interact"], expired)

	# Latest press refreshes the window, never stacks.
	buf.press("attack")
	buf.tick(0.10)
	buf.press("attack")
	buf.tick(0.10)
	check("re-press refreshes window", buf.consume("attack"))
	check("refreshed press still fires once", not buf.consume("attack"))

	# Per-action windows differ: interact outlives attack.
	buf.press("attack")
	buf.press("interact")
	buf.tick(0.17)
	check("per-action windows", not buf.is_buffered("attack")
		and buf.is_buffered("interact"))
	buf.clear()
	check("clear empties all", not buf.is_buffered("interact"))
	check("set_window clamps and validates",
		buf.set_window("attack", 9.0) and buf.window_for("attack") == 0.5
		and not buf.set_window("fly", 0.1))
	buf.set_window("attack", 0.15)

	# Coyote positive controls: late jump inside grace fires,
	# after grace denied, and firing spends the grace.
	buf.tick(0.0, true)  # grounded
	buf.tick(0.05, false)  # walked off a ledge 0.05s ago
	check("coyote grace allows jump", buf.can_jump()
		and buf.coyote_remaining() > 0.0)
	buf.press("jump")
	check("late jump inside coyote actually fires", buf.consume_jump())
	check("coyote spent, no double jump", not buf.can_jump()
		and not buf.consume_jump())
	buf.tick(0.0, true)
	buf.tick(0.15, false)  # beyond 0.10 grace
	check("coyote denies after grace", not buf.can_jump()
		and buf.coyote_remaining() == 0.0)
	buf.press("jump")
	check("jump press after grace does not fire airborne",
		not buf.consume_jump())
	buf.tick(0.05, false)
	check("buffered jump fires on landing inside window",
		buf.tick(0.0, true) != null and buf.consume_jump())
	# Stale jump press never fires on a late landing.
	buf.tick(0.0, false)
	buf.press("jump")
	buf.tick(0.30, false)  # press expires mid-air
	buf.tick(0.0, true)
	check("stale jump does not fire on late landing",
		not buf.consume_jump())

	# Grounded jump with no press does nothing; press then
	# immediate consume is the normal path.
	buf.tick(0.0, true)
	check("no press no jump", not buf.consume_jump())
	buf.press("jump")
	check("grounded press jumps", buf.consume_jump())

	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
