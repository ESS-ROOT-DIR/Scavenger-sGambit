extends RefCounted
## Input buffering, pure: no nodes, no InputMap edits. A press
## slightly early is remembered for its action's window and
## fires when the scene says the window opened (landed, cooldown
## done, target in range), exactly once. Stateless by tick:
## nothing here needs saving, tick(delta) is the only clock.
##
## Windows: jump 0.12s and coyote 0.10s are the shipped HeroFeel
## values (addons/hero_controller/hero_feel.gd, jump_logic.gd).
## Attack/dash 0.15s and interact/craft 0.20s are new defaults
## in the same feel family. One slot per action, latest press
## wins; a buffered press never stacks into a double-fire.

const WINDOWS := {
	"jump": 0.12, "attack": 0.15, "dash": 0.15,
	"interact": 0.20, "craft": 0.20, "bag": 0.20,
	"pause": 0.20, "hotbar_prev": 0.15, "hotbar_next": 0.15,
}
const COYOTE_TIME := 0.10  # shipped HeroFeel coyote_time

var _windows := {}
var _pressed_at := {}  # action -> clock time of latest press
var _clock := 0.0
var _grounded := true
var _left_ground_at := -INF
var coyote_time := COYOTE_TIME

func _init() -> void:
	_windows = WINDOWS.duplicate()

func is_known(action: String) -> bool:
	return _windows.has(action)

func set_window(action: String, seconds: float) -> bool:
	if not is_known(action):
		return false
	_windows[action] = clampf(seconds, 0.0, 0.5)
	return true

func window_for(action: String) -> float:
	return float(_windows.get(action, 0.0))

## Remember a press now. Returns false for unknown actions.
func press(action: String) -> bool:
	if not is_known(action):
		return false
	_pressed_at[action] = _clock
	return true

func age(action: String) -> float:
	if not _pressed_at.has(action):
		return INF
	return _clock - float(_pressed_at[action])

func is_buffered(action: String) -> bool:
	return age(action) <= window_for(action)

func remaining(action: String) -> float:
	if not is_buffered(action):
		return 0.0
	return window_for(action) - age(action)

## Fire a buffered press if it is still inside its window.
## Consume-once: firing clears the slot, and an expired press
## is cleared too so it can never fire late. ready=false lets
## the scene poll without spending the press.
func consume(action: String, ready: bool = true) -> bool:
	if not _pressed_at.has(action):
		return false
	if not is_buffered(action):
		_pressed_at.erase(action)
		return false
	if not ready:
		return false
	_pressed_at.erase(action)
	return true

func clear(action: String = "") -> void:
	if action == "":
		_pressed_at.clear()
	else:
		_pressed_at.erase(action)

## Advance the clock, expire stale presses, track grounded for
## coyote time. Returns the actions that expired this tick.
func tick(delta: float, grounded: bool = true) -> Array:
	_clock += maxf(delta, 0.0)
	if grounded:
		_grounded = true
	elif _grounded:
		_grounded = false
		# Left the ground during this tick; stamp its start so
		# the grace is spent by airborne time, not granted after.
		_left_ground_at = _clock - maxf(delta, 0.0)
	var expired: Array = []
	for action in _pressed_at.keys():
		if not is_buffered(action):
			expired.append(action)
			_pressed_at.erase(action)
	return expired

## Coyote: grounded, or left the ground within the grace.
func can_jump() -> bool:
	return _grounded or (_clock - _left_ground_at) <= coyote_time

func coyote_remaining() -> float:
	if _grounded:
		return coyote_time
	return maxf(0.0, coyote_time - (_clock - _left_ground_at))

## Buffered jump meets coyote ground: fires once when a jump
## press is inside its window and the feet (or grace) allow
## it, spending both so neither can double-fire. Air jumps are
## the player's own count and stay outside this helper.
func consume_jump() -> bool:
	if not can_jump():
		# Still expire a stale press so it cannot fire on landing
		# long after the player meant it.
		if _pressed_at.has("jump") and not is_buffered("jump"):
			_pressed_at.erase("jump")
		return false
	if not consume("jump"):
		return false
	_grounded = false
	_left_ground_at = -INF
	return true
