extends Resource
const AtomicJson := preload("res://addons/save/atomic_json.gd")
## Keyboard bindings for the hero input. This resource saves and
## loads itself (save(), load_bindings()); hero_input reads physical
## key positions, so a stored keycode from a non-QWERTY layout
## rebinds the wrong physical key. Load accepts any integer value
## for a known action and returns true even when the file held no
## known action; rebind() adds an unknown action without complaint.

const PATH := "user://bindings.json"

const DEFAULT_KEYS := {
	"move_left": KEY_S, "move_right": KEY_F, "move_up": KEY_E, "move_down": KEY_D,
	"jump": KEY_SPACE, "attack": KEY_R, "interact": KEY_G, "secondary": KEY_K, "swap": KEY_Q,
	"dash": KEY_SHIFT, "crouch": KEY_C,
	"turn_left": KEY_LEFT, "turn_right": KEY_RIGHT, "turn_up": KEY_UP, "turn_down": KEY_DOWN,
	"zoom_in": KEY_EQUAL, "zoom_out": KEY_MINUS,
}

@export var keys := {
	"move_left": KEY_S, "move_right": KEY_F, "move_up": KEY_E, "move_down": KEY_D,
	"jump": KEY_SPACE, "attack": KEY_R, "interact": KEY_G, "secondary": KEY_K, "swap": KEY_Q,
	"dash": KEY_SHIFT, "crouch": KEY_C,
	"turn_left": KEY_LEFT, "turn_right": KEY_RIGHT, "turn_up": KEY_UP, "turn_down": KEY_DOWN,
	"zoom_in": KEY_EQUAL, "zoom_out": KEY_MINUS,
}

func key(action: String) -> Key:
	var k: Key = keys.get(action, KEY_NONE)
	return k

func rebind(action: String, k: Key) -> void:
	keys[action] = k

static func _keycode_valid(k: int) -> bool:
	# Printable unicode keys or the special-key block.
	return (k >= 32 and k < 0x110000) or (k >= KEY_SPECIAL and k < KEY_SPECIAL + 512)

func reset() -> void:
	keys = DEFAULT_KEYS.duplicate()

## Problems list: duplicate keys across actions, unknown
## keycodes. Empty means clean. Local divergence 2026-12-16:
## vendored original accepted any integer silently.
func validate() -> Array:
	var problems := []
	var seen := {}
	for action in keys:
		var k: int = int(keys[action])
		if k != KEY_NONE and not _keycode_valid(k):
			problems.append("%s: unknown keycode %d" % [action, k])
		elif k != KEY_NONE and seen.has(k):
			problems.append("%s duplicates %s" % [action, seen[k]])
		else:
			seen[k] = action
	return problems

func save(path: String = PATH) -> bool:
	var data := {}
	for action in keys:
		data[action] = int(keys[action])
	return AtomicJson.write(path, data)

func load_bindings(path: String = PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data := AtomicJson.read(path)
	if data.is_empty():
		return false
	# Sanitize: unknown keycodes and duplicates fall back to
	# defaults, first action in dict order keeps the key.
	var used := {}
	for action in keys:
		if not data.has(action):
			used[int(keys[action])] = action
	for action in keys:
		if not data.has(action):
			continue
		var k := int(data[action])
		if k == KEY_NONE or not _keycode_valid(k) \
				or used.has(k):
			keys[action] = DEFAULT_KEYS[action]
		else:
			keys[action] = k
		used[int(keys[action])] = action
	return true
