extends RefCounted
## Canonical cartridge input. Pure caller-applies module, ready
## to lift into the assets repo (addons/arcade/).
##
## Every classic game reads ONE frame shape, no matter what the
## hands are on: ESDF, WASD, arrows, touch d-pad, swipe, or a
## gamepad axis. The scene layer gathers raw device state into
## a plain Dictionary; this module normalizes it, derives edge
## events (pressed / released), and buffers direction changes
## the way maze and platformer games need.
##
## Canonical frame:
##   dir        Vector2i, each axis -1, 0, or 1
##   axis       Vector2, -1..1, for paddle / stick profiles
##   a, b       action buttons held
##   start      start / confirm held (bottom middle)
##   select     select held (bottom middle, beside start)
##   pause      pause held
##   a_pressed, b_pressed, start_pressed, select_pressed,
##   dir_changed  edge events vs the previous frame

const DEADZONE := 0.25
const BUFFER_FRAMES := 8

static func empty_frame() -> Dictionary:
	return {"dir": Vector2i.ZERO, "axis": Vector2.ZERO,
		"a": false, "b": false, "start": false, "select": false,
		"pause": false,
		"a_pressed": false, "b_pressed": false,
		"start_pressed": false, "select_pressed": false,
		"pause_pressed": false,
		"dir_changed": false}

## raw keys, all optional bools unless noted:
##   left right up down          arrows / d-pad / touch buttons
##   esdf_left ... esdf_down     Micheal's ESDF movement
##   wasd_left ... wasd_down     WASD fallback
##   a b start pause
##   axis: Vector2               gamepad stick / paddle position
##   swipe: Vector2              touch swipe vector, pixels
static func normalize(raw: Dictionary) -> Dictionary:
	var x := 0
	var y := 0
	for prefix in ["", "esdf_", "wasd_"]:
		if raw.get(prefix + "left", false):
			x -= 1
		if raw.get(prefix + "right", false):
			x += 1
		if raw.get(prefix + "up", false):
			y -= 1
		if raw.get(prefix + "down", false):
			y += 1
	var axis: Vector2 = raw.get("axis", Vector2.ZERO)
	if axis.length() < DEADZONE:
		axis = Vector2.ZERO
	else:
		axis = axis.clamp(Vector2(-1, -1), Vector2(1, 1))
	if x == 0 and absf(axis.x) >= DEADZONE:
		x = 1 if axis.x > 0.0 else -1
	if y == 0 and absf(axis.y) >= DEADZONE:
		y = 1 if axis.y > 0.0 else -1
	var swipe: Vector2 = raw.get("swipe", Vector2.ZERO)
	if swipe.length() >= 24.0 and x == 0 and y == 0:
		if absf(swipe.x) >= absf(swipe.y):
			x = 1 if swipe.x > 0.0 else -1
		else:
			y = 1 if swipe.y > 0.0 else -1
	var frame := empty_frame()
	frame["dir"] = Vector2i(clampi(x, -1, 1), clampi(y, -1, 1))
	frame["axis"] = axis if axis != Vector2.ZERO \
		else Vector2(frame["dir"])
	frame["a"] = bool(raw.get("a", false))
	frame["b"] = bool(raw.get("b", false))
	frame["start"] = bool(raw.get("start", false))
	frame["select"] = bool(raw.get("select", false))
	frame["pause"] = bool(raw.get("pause", false))
	return frame

## Edge events: pressed means down now, up last frame. Holding
## a button never re-fires pressed; that is what menus and
## jump buttons rely on.
static func with_edges(prev: Dictionary,
		frame: Dictionary) -> Dictionary:
	var out := frame.duplicate()
	for key in ["a", "b", "start", "select", "pause"]:
		out[key + "_pressed"] = bool(frame.get(key, false)) \
			and not bool(prev.get(key, false))
	out["dir_changed"] = frame.get("dir", Vector2i.ZERO) \
		!= prev.get("dir", Vector2i.ZERO)
	return out

## Direction buffer: a turn pressed slightly early still counts
## when the maze corner arrives. Buffer state is a plain
## Dictionary the caller keeps between ticks.
static func new_buffer() -> Dictionary:
	return {"dir": Vector2i.ZERO, "frames_left": 0}

static func buffer_push(buffer: Dictionary,
		dir: Vector2i) -> Dictionary:
	if dir != Vector2i.ZERO:
		buffer["dir"] = dir
		buffer["frames_left"] = BUFFER_FRAMES
	return buffer

## Age the buffer one tick; returns the buffered direction
## while it is alive, Vector2i.ZERO once it expires.
static func buffer_tick(buffer: Dictionary) -> Vector2i:
	if int(buffer.get("frames_left", 0)) <= 0:
		buffer["dir"] = Vector2i.ZERO
		return Vector2i.ZERO
	buffer["frames_left"] = int(buffer["frames_left"]) - 1
	return buffer.get("dir", Vector2i.ZERO)

## Menu repeat: first move immediate, then a delay, then steady
## repeat. Returns true on ticks where the cursor should move.
static func menu_repeat(held_frames: int) -> bool:
	if held_frames == 0:
		return true
	if held_frames < 18:
		return false
	return (held_frames - 18) % 6 == 0

## Ported-stack adapter: key mapping is NOT reinvented here.
## addons/input/bindings.gd owns the keys (ESDF default:
## move S/F/E/D, jump Space, attack R, interact G, secondary
## K, dash Shift, arrows on turn_*). This only translates
## action states into the raw shape normalize() eats.
## a = jump or attack, b = secondary or dash,
## start = interact, pause = ui_cancel.
static func raw_from_action_states(states: Dictionary) -> Dictionary:
	return {
		"left": bool(states.get("move_left", false))
			or bool(states.get("turn_left", false)),
		"right": bool(states.get("move_right", false))
			or bool(states.get("turn_right", false)),
		"up": bool(states.get("move_up", false))
			or bool(states.get("turn_up", false)),
		"down": bool(states.get("move_down", false))
			or bool(states.get("turn_down", false)),
		"a": bool(states.get("jump", false))
			or bool(states.get("attack", false)),
		"b": bool(states.get("secondary", false))
			or bool(states.get("dash", false)),
		"start": bool(states.get("interact", false)),
		"pause": bool(states.get("pause", false)),
	}

## Gather live action states through a bindings resource
## (addons/input/bindings.gd). extra_raw merges touch stick,
## swipe, and gamepad axis from the scene layer.
static func frame_from_bindings(prev: Dictionary,
		bindings: Resource,
		extra_raw: Dictionary = {}) -> Dictionary:
	var states := {}
	for action in ["move_left", "move_right", "move_up",
			"move_down", "turn_left", "turn_right", "turn_up",
			"turn_down", "jump", "attack", "secondary",
			"dash", "interact"]:
		var k: Key = bindings.key(action)
		states[action] = k != KEY_NONE \
			and Input.is_physical_key_pressed(k)
	states["pause"] = Input.is_action_pressed("ui_cancel")
	var raw := raw_from_action_states(states)
	for key in extra_raw:
		raw[key] = extra_raw[key]
	return with_edges(prev, normalize(raw))

## Does a frame satisfy a catalog input profile? Used by the
## PC shell to warn when a cartridge needs a button the
## current control scheme has not bound.
static func profile_uses(profile: String, control: String) -> bool:
	match profile:
		"dpad":
			return control == "dir"
		"dpad_a":
			return control in ["dir", "a"]
		"dpad_ab":
			return control in ["dir", "a", "b"]
		"paddle":
			return control in ["axis", "a"]
		"stick_a":
			return control in ["axis", "a"]
	return false
