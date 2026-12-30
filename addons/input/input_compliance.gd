extends RefCounted
## Input compliance: one schema, every device, caller applies.
## PC / phone / console parity for Scavenger's Gambit.
##
## Ported, not reinvented: keyboard primaries come from the Hero
## Bindings resource (addons/input/bindings.gd, ESDF default,
## persisted user://bindings.json, remapped by BindingsUI);
## pad defaults/remap/deadzone come from game/gamepad_layout.gd
## (persisted user://gamepad.json); touch stays
## game/touch_controls.gd. This module only maps those onto
## InputMap actions the game already reads, plus the actions
## that were touch-only (bag/pause/skills/shards/hotbar).
##
## ESDF is primary. WASD/arrows are fallback and are added only
## where the key is not already a primary for another action:
## S is ESDF-left so it cannot also be WASD-back, D is ESDF-back
## so it cannot also be WASD-right. Rebind the primary away and
## the fallback fills in on the next apply. Mouse: left button
## attacks, right-drag looks, wheel zooms (main.gd). Pad: left
## stick moves (axis events below), right stick looks (main.gd
## reads it through GamepadLayout's deadzone curve).
## Junk cannot crash or void the apply: a null/impostor
## bindings or pad degrades to fallback keys and no pad
## control, and save_pad refuses an impostor.

const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://addons/input/gamepad_layout.gd")
const AtomicJson := preload("res://addons/atomic_json/atomic_json.gd")

const PAD_PATH := "user://gamepad.json"
const DEADZONE := 0.18

## action -> {binding: Bindings key name or "", fallback: keys
## added when free, pad: GamepadLayout action or "", mouse:
## button index or -1, axis: [joy axis, sign] or []}
const SCHEMA := {
	"move_forward": {"binding": "move_up", "fallback": [KEY_W, KEY_UP], "pad": "", "mouse": -1, "axis": [1, -1.0]},
	"move_back": {"binding": "move_down", "fallback": [KEY_S, KEY_DOWN], "pad": "", "mouse": -1, "axis": [1, 1.0]},
	"move_left": {"binding": "move_left", "fallback": [KEY_A, KEY_LEFT], "pad": "", "mouse": -1, "axis": [0, -1.0]},
	"move_right": {"binding": "move_right", "fallback": [KEY_D, KEY_RIGHT], "pad": "", "mouse": -1, "axis": [0, 1.0]},
	"jump": {"binding": "jump", "fallback": [], "pad": "jump", "mouse": -1, "axis": []},
	"dash": {"binding": "dash", "fallback": [], "pad": "dash", "mouse": -1, "axis": []},
	"attack": {"binding": "attack", "fallback": [], "pad": "attack", "mouse": MOUSE_BUTTON_LEFT, "axis": []},
	"interact": {"binding": "interact", "fallback": [], "pad": "interact", "mouse": -1, "axis": []},
	"craft": {"binding": "", "fallback": [KEY_C], "pad": "craft", "mouse": -1, "axis": []},
	"bag": {"binding": "", "fallback": [KEY_B], "pad": "bag", "mouse": -1, "axis": []},
	"pause": {"binding": "", "fallback": [KEY_ESCAPE, KEY_P], "pad": "pause", "mouse": -1, "axis": []},
	"skills": {"binding": "secondary", "fallback": [], "pad": "skills", "mouse": -1, "axis": []},
	"shards": {"binding": "", "fallback": [KEY_T], "pad": "shards", "mouse": -1, "axis": []},
	"hotbar_cycle": {"binding": "swap", "fallback": [], "pad": "hotbar_next", "mouse": -1, "axis": []},
	"hotbar_prev": {"binding": "", "fallback": [], "pad": "hotbar_prev", "mouse": -1, "axis": []},
}

static func load_bindings() -> Resource:
	var bindings: Resource = Bindings.new()
	bindings.load_bindings()
	return bindings

static func load_pad() -> RefCounted:
	var pad: RefCounted = GamepadLayout.new()
	if FileAccess.file_exists(PAD_PATH):
		pad.from_dict(AtomicJson.read(PAD_PATH))
	return pad

static func _valid_bindings(bindings: Resource) -> bool:
	return bindings != null and is_instance_valid(bindings) \
		and bindings.get("keys") is Dictionary \
		and bindings.has_method("key")

static func _valid_pad(pad: RefCounted) -> bool:
	return pad != null and is_instance_valid(pad) \
		and pad.get("bindings") is Dictionary \
		and pad.has_method("control_for") \
		and pad.has_method("to_dict")

static func save_pad(pad: RefCounted) -> bool:
	if not _valid_pad(pad):
		return false
	return AtomicJson.write(PAD_PATH, pad.to_dict())

## Pure gate: gameplay input is dead while any modal (panel or
## bindings remap) is open. Micheal, 2026-12-15: nothing outside
## the open settings may be hit.
static func gameplay_allowed(panel_open: bool, bindings_open: bool) -> bool:
	return not panel_open and not bindings_open

## Rebuild every schema action in InputMap from the current
## bindings + pad layout. Idempotent; safe to call after a
## remap closes. Returns the applied summary for pins/report.
static func apply_all(bindings: Resource, pad: RefCounted) -> Dictionary:
	var primaries := {}
	for action in SCHEMA:
		var binding: String = SCHEMA[action]["binding"]
		if binding != "" and _valid_bindings(bindings):
			primaries[action] = int(bindings.key(binding))
	var taken := {}
	for action in primaries:
		if int(primaries[action]) != KEY_NONE:
			taken[int(primaries[action])] = action
	var summary := {}
	for action in SCHEMA:
		if not InputMap.has_action(action):
			InputMap.add_action(action, DEADZONE)
		InputMap.action_erase_events(action)
		InputMap.action_set_deadzone(action, DEADZONE)
		var keys: Array = []
		if primaries.has(action) and int(primaries[action]) != KEY_NONE:
			_add_key(action, int(primaries[action]))
			keys.append(int(primaries[action]))
		for fallback in SCHEMA[action]["fallback"]:
			var k := int(fallback)
			if k in keys:
				continue
			if taken.has(k) and taken[k] != action:
				continue  # ESDF primary wins over WASD fallback
			_add_key(action, k)
			keys.append(k)
		var pad_action: String = SCHEMA[action]["pad"]
		var control := ""
		if pad_action != "" and _valid_pad(pad):
			var raw_control: Variant = pad.control_for(pad_action)
			control = str(raw_control) \
				if raw_control is String \
				and raw_control in GamepadLayout.CONTROLS else ""
			_add_pad(action, control)
		var mouse := int(SCHEMA[action]["mouse"])
		if mouse >= 0:
			var ev := InputEventMouseButton.new()
			ev.button_index = mouse as MouseButton
			InputMap.action_add_event(action, ev)
		var axis: Array = SCHEMA[action]["axis"]
		if axis.size() == 2:
			var ev := InputEventJoypadMotion.new()
			ev.axis = int(axis[0]) as JoyAxis
			ev.axis_value = float(axis[1])
			InputMap.action_add_event(action, ev)
		summary[action] = {"keys": keys, "pad": control, "mouse": mouse}
	return summary

static func _add_key(action: String, k: int) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	InputMap.action_add_event(action, ev)

static func _add_pad(action: String, control: String) -> void:
	if control == "":
		return
	if GamepadLayout.BUTTON_INDEX.has(control):
		var ev := InputEventJoypadButton.new()
		ev.button_index = int(GamepadLayout.BUTTON_INDEX[control]) as JoyButton
		InputMap.action_add_event(action, ev)
	elif GamepadLayout.AXIS_INDEX.has(control):
		var ev := InputEventJoypadMotion.new()
		ev.axis = int(GamepadLayout.AXIS_INDEX[control]) as JoyAxis
		ev.axis_value = 1.0
		InputMap.action_add_event(action, ev)
