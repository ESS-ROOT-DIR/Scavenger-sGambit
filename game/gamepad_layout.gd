extends RefCounted
## Shipped gamepad surface over catalog
## addons/input/gamepad_layout.gd (round179):
## catalog deadzone curve, junk sanitizing, and
## load guards land; shipped nine actions, ESDF
## parity table, defaults, and no-hotbar law
## stay exact via game/input_adapter.gd. Catalog
## hotbar_prev/hotbar_next are pruned at every
## boundary, so lb/rb stay free controls a
## shipped remap may take.

const CatalogPad := preload(
	"res://addons/input/gamepad_layout.gd")
const Adapter := preload("res://game/input_adapter.gd")

const BUTTON_INDEX := {"a": 0, "b": 1, "x": 2, "y": 3,
	"back": 4, "guide": 5, "start": 6,
	"left_stick_click": 7, "right_stick_click": 8,
	"lb": 9, "rb": 10, "dpad_up": 11, "dpad_down": 12,
	"dpad_left": 13, "dpad_right": 14}
const AXIS_INDEX := {"left_x": 0, "left_y": 1,
	"right_x": 2, "right_y": 3, "lt": 4, "rt": 5}
const CONTROLS := ["a", "b", "x", "y", "back", "start",
	"left_stick_click", "right_stick_click", "lb", "rb",
	"dpad_up", "dpad_down", "dpad_left", "dpad_right",
	"lt", "rt"]
const DEFAULT_BINDINGS := {
	"attack": "rt", "jump": "a", "dash": "b",
	"interact": "x", "craft": "y", "bag": "back",
	"pause": "start", "skills": "dpad_up",
	"shards": "dpad_down",
}
const MENU_BINDINGS := {"confirm": "a", "cancel": "b",
	"menu_prev": "lb", "menu_next": "rb"}
const ACTIONS := ["attack", "jump", "dash", "interact",
	"craft", "bag", "pause", "skills", "shards"]
## ESDF parity: shipped keys verbatim, proposed marked.
const KEYBOARD := {
	"move_forward": {"keys": ["E", "W", "Up"],
		"shipped": true},
	"move_back": {"keys": ["D", "S", "Down"],
		"shipped": true},
	"move_left": {"keys": ["S", "A", "Left"],
		"shipped": true},
	"move_right": {"keys": ["F", "Right"],
		"shipped": true},
	"jump": {"keys": ["Space"], "shipped": true},
	"dash": {"keys": ["Shift"], "shipped": true},
	"interact": {"keys": ["G"], "shipped": true},
	"craft": {"keys": ["C"], "shipped": true},
	"attack": {"keys": ["R"], "shipped": true},
	"bag": {"keys": ["B"], "shipped": false},
	"pause": {"keys": ["Escape", "P"], "shipped": false},
	"skills": {"keys": ["K"], "shipped": false},
	"shards": {"keys": ["T"], "shipped": false},
}
const DEADZONE_INNER_DEFAULT := 0.18
const DEADZONE_OUTER_DEFAULT := 0.95
const CURVE_DEFAULT := 1.4

var _pad: RefCounted = CatalogPad.new()

var bindings: Dictionary:
	get:
		return Adapter.prune_pad_bindings(_pad.bindings)
	set(value):
		_pad.bindings = value.duplicate() \
			if value is Dictionary else {}

var deadzone_inner: float:
	get:
		return _pad.deadzone_inner
	set(value):
		_pad.deadzone_inner = value

var deadzone_outer: float:
	get:
		return _pad.deadzone_outer
	set(value):
		_pad.deadzone_outer = value

var curve: float:
	get:
		return _pad.curve
	set(value):
		_pad.curve = value

func _init() -> void:
	_prune()

func _prune() -> void:
	_pad.bindings = Adapter.prune_pad_bindings(
		_pad.bindings)

static func apply_deadzone(stick: Vector2, inner: float,
		outer: float, exponent: float) -> Vector2:
	return CatalogPad.apply_deadzone(
		stick, inner, outer, exponent)

func move_vector(stick: Vector2) -> Vector2:
	return _pad.move_vector(stick)

func look_vector(stick: Vector2) -> Vector2:
	return _pad.look_vector(stick)

func set_deadzone(inner: float, outer: float,
		exponent: float) -> Dictionary:
	return _pad.set_deadzone(inner, outer, exponent)

func control_for(action: String) -> String:
	if action not in ACTIONS:
		return ""
	return _pad.control_for(action)

func action_for(control: String) -> String:
	if control not in CONTROLS:
		return ""
	for action in ACTIONS:
		if control_for(action) == control:
			return action
	return ""

## Shipped remap outcome: conflict only counts
## within the shipped nine, so lb/rb are free.
## Catalog sanitize would re-add hotbar defaults
## and refuse those captures; the adapter holds
## this boundary and prunes after.
func remap(action: String, control: String,
		allow_swap: bool = false) -> Dictionary:
	if action not in ACTIONS:
		return {"ok": false, "action": action,
			"control": control,
			"reason": "unknown_action",
			"conflict_with": "",
			"feedback": "Unknown action: %s" % action,
			"apply": {}}
	if control not in CONTROLS:
		return {"ok": false, "action": action,
			"control": control,
			"reason": "unknown_control",
			"conflict_with": "",
			"feedback": "Unknown control: %s" % control,
			"apply": {}}
	var old := control_for(action)
	var conflict := action_for(control)
	if conflict != "" and conflict != action \
			and not allow_swap:
		return {"ok": false, "action": action,
			"control": control, "old": old,
			"reason": "conflict",
			"conflict_with": conflict,
			"feedback": "%s already drives %s."
				% [control, conflict],
			"apply": {}}
	_pad.bindings[action] = control
	var swapped := ""
	if conflict != "" and conflict != action:
		_pad.bindings[conflict] = old
		swapped = conflict
	_prune()
	return {"ok": true, "action": action,
		"control": control, "old": old, "reason": "",
		"conflict_with": swapped,
		"feedback": "%s now on %s." % [action, control],
		"apply": {"action": action, "control": control,
			"button_index": BUTTON_INDEX.get(control, -1),
			"axis_index": AXIS_INDEX.get(control, -1),
			"swapped_action": swapped,
			"swapped_control": old if swapped != "" else ""}}

func reset_bindings() -> void:
	_pad.reset_bindings()
	_prune()

func to_dict() -> Dictionary:
	var data: Dictionary = _pad.to_dict()
	_prune()
	return Adapter.prune_pad_dict(data)

func from_dict(data: Variant) -> void:
	if data is Dictionary:
		_pad.from_dict(Adapter.prune_pad_dict(data))
	else:
		_pad.from_dict(data)
	_prune()
