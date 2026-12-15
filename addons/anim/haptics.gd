extends RefCounted
## Haptic vocabulary: one pattern table, one trigger call.
## Scene code calls Haptics.play("slam") and never touches
## Input.vibrate_handheld directly. No-op safe on desktop/headless:
## vibration only fires on mobile features, recording always works
## so pins can verify patterns without hardware.

## name -> [duration_ms, amplitude 0..1]
const PATTERNS := {
	"damaged": [25, 0.6],
	"crit_dealt": [15, 0.5],
	"kill": [35, 0.8],
	"slam": [55, 1.0],
	"rocket": [45, 0.9],
	"monk_contact": [40, 0.85],
	"dash": [8, 0.3],
	"blink": [12, 0.4],
	"fan": [10, 0.35],
	"landing": [30, 0.7],
	"level_up": [60, 0.8],
}

static var enabled := true
static var _last_ms := -1000
static var _last_pattern := ""
static var _play_count := 0
const THROTTLE_MS := 70

static func pattern(name: String) -> Array:
	return PATTERNS.get(name, [])

static func last_pattern() -> String:
	return _last_pattern

static func play_count() -> int:
	return _play_count

static func reset() -> void:
	_last_ms = -1000
	_last_pattern = ""
	_play_count = 0

## Play a named pattern. Throttled globally so chain procs and
## auto-farm cannot buzz constantly; "damaged" always gets through.
## Returns true when the pattern fired (or would fire on mobile).
static func play(name: String, strength: float = 1.0) -> bool:
	if not enabled:
		return false
	var entry: Array = PATTERNS.get(name, [])
	if entry.is_empty():
		return false
	var now := Time.get_ticks_msec()
	if name != "damaged" and now - _last_ms < THROTTLE_MS:
		return false
	_last_ms = now
	_last_pattern = name
	_play_count += 1
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		var duration := int(round(float(entry[0]) * clampf(strength, 0.2, 1.5)))
		var amplitude := clampf(float(entry[1]) * strength, 0.05, 1.0)
		Input.vibrate_handheld(duration, amplitude)
	return true

## Monk whiff rule in one place: contact buzzes, whiff never does.
static func monk_feedback(hit_any: bool) -> bool:
	if not hit_any:
		return false
	return play("monk_contact")
