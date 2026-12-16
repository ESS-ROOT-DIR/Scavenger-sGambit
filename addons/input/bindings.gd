extends Resource
const AtomicJson := preload("res://addons/save/atomic_json.gd")
## Keyboard bindings for the hero input. This resource saves and
## loads itself (save(), load_bindings()); hero_input reads physical
## key positions, so a stored keycode from a non-QWERTY layout
## rebinds the wrong physical key. Load accepts any integer value
## for a known action and returns true even when the file held no
## known action; rebind() adds an unknown action without complaint.

const PATH := "user://bindings.json"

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
	for action in data:
		if keys.has(action):
			keys[action] = int(data[action])
	return true
