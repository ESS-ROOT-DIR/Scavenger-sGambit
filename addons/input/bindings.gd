extends Resource
const AtomicJson := preload("res://addons/atomic_json/atomic_json.gd")
## Keyboard bindings for the hero input. This resource saves and
## loads itself (save(), load_bindings()); hero_input reads physical
## key positions, so a stored keycode from a non-QWERTY layout
## rebinds the wrong physical key. validate() reports duplicate
## and unknown keycodes (KEY_NONE unbound is always clean);
## reset() restores DEFAULT_KEYS. Load sanitizes: unknown,
## duplicate or junk values fall back to the action default,
## first action in dict order keeps a contested key, and a
## fallback already taken reads KEY_NONE, never a duplicate.
## Unknown actions in the file are ignored. Junk cannot crash
## or forge a binding: a junk stored value reads KEY_NONE, a
## blank action never rebinds or saves, and validate() names
## blank/junk actions instead of passing them silently.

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
	if not keys is Dictionary \
			or action.strip_edges() == "":
		return KEY_NONE
	var raw: Variant = keys.get(action, KEY_NONE)
	if typeof(raw) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(raw)):
		return int(raw) as Key
	return KEY_NONE

func rebind(action: String, k: Key) -> void:
	if action.strip_edges() == "":
		return
	if not keys is Dictionary:
		keys = DEFAULT_KEYS.duplicate()
	keys[action] = k

static func _keycode_valid(k: int) -> bool:
	# Printable unicode keys or the special-key block.
	return (k >= 32 and k < 0x110000) \
		or (k >= KEY_SPECIAL and k < KEY_SPECIAL + 512)

func reset() -> void:
	keys = DEFAULT_KEYS.duplicate()

## Problems list: duplicate keys across actions,
## unknown keycodes, junk value types. Empty means
## clean; KEY_NONE (unbound) never counts.
func validate() -> Array:
	var problems := []
	if not keys is Dictionary:
		return ["keys: junk"]
	var seen := {}
	for action in keys:
		if not action is String \
				or action.strip_edges() == "":
			problems.append("%s: junk action" % str(action))
			continue
		var raw: Variant = keys[action]
		if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] \
				or not is_finite(float(raw)):
			problems.append("%s: junk keycode" % action)
			continue
		var k := int(raw)
		if k == KEY_NONE:
			continue
		if not _keycode_valid(k):
			problems.append(
				"%s: unknown keycode %d" % [action, k])
		elif seen.has(k):
			problems.append(
				"%s duplicates %s" % [action, seen[k]])
		else:
			seen[k] = action
	return problems

func save(path: String = PATH) -> bool:
	var data := {}
	if keys is Dictionary:
		for action in keys:
			if action is String \
					and action.strip_edges() != "":
				data[action] = int(key(action))
	return AtomicJson.write(path, data)

func load_bindings(path: String = PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data := AtomicJson.read(path)
	if data.is_empty():
		return false
	if not keys is Dictionary:
		keys = DEFAULT_KEYS.duplicate()
	# Sanitize: unknown keycodes, duplicates and junk
	# fall back to defaults, first action in dict
	# order keeps the key. A fallback already taken
	# reads KEY_NONE rather than shipping a duplicate.
	var used := {}
	for action in keys:
		if not data.has(action):
			var kept: Variant = keys[action]
			if typeof(kept) in [TYPE_INT, TYPE_FLOAT] \
					and int(kept) != KEY_NONE:
				used[int(kept)] = action
	for action in keys:
		if not data.has(action):
			continue
		var raw: Variant = data[action]
		var k := int(raw) if typeof(raw) in \
			[TYPE_INT, TYPE_FLOAT] else KEY_NONE
		if k == KEY_NONE and typeof(raw) in \
				[TYPE_INT, TYPE_FLOAT]:
			keys[action] = KEY_NONE
			continue
		if _keycode_valid(k) and not used.has(k):
			keys[action] = k
		else:
			var fallback := int(DEFAULT_KEYS.get(
				action, KEY_NONE))
			keys[action] = fallback \
				if not used.has(fallback) else KEY_NONE
		if int(keys[action]) != KEY_NONE:
			used[int(keys[action])] = action
	return true
