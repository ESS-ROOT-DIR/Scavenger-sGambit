extends RefCounted
## Gamepad mapping, pure: no nodes, no InputMap edits. Default
## pad bindings as data matching existing actions, ESDF keyboard
## parity table, remap outcomes the caller applies, and the
## move-stick deadzone curve.
##
## Shipped keyboard, checked read-only in main.gd
## _ensure_input_actions: move ESDF with WASD/arrows fallback,
## jump Space, dash Shift, interact G, craft C, attack R, Q
## hotbar cycle. FLAGS: S is bound to both move_back and
## move_left in shipped code; G doubles as dev-mode toggle;
## bag/pause/skills/shards have no keyboard action yet (touch
## only), so their parity keys below are proposed, marked so.
## No shipped gamepad bindings exist; these defaults are new
## data for the caller to apply to InputMap.
##
## Junk cannot poison the mapping: NAN reads defaults,
## a junk stored control reads unbound, and bindings
## sanitize to valid unique controls before any read
## that applies, swaps, or saves them.
##
## Control names are Godot joypad vocabulary; BUTTON_INDEX and
## AXIS_INDEX give the caller the engine constants as data.

const BUTTON_INDEX := {"a": 0, "b": 1, "x": 2, "y": 3, "back": 4,
	"guide": 5, "start": 6, "left_stick_click": 7,
	"right_stick_click": 8, "lb": 9, "rb": 10, "dpad_up": 11,
	"dpad_down": 12, "dpad_left": 13, "dpad_right": 14}
const AXIS_INDEX := {"left_x": 0, "left_y": 1, "right_x": 2,
	"right_y": 3, "lt": 4, "rt": 5}
const CONTROLS := ["a", "b", "x", "y", "back", "start",
	"left_stick_click", "right_stick_click", "lb", "rb",
	"dpad_up", "dpad_down", "dpad_left", "dpad_right", "lt", "rt"]

## action -> default pad control. Farm reads attack as Use,
## craft as Bag, same aliasing as the touch farm profile.
const DEFAULT_BINDINGS := {
	"attack": "rt", "jump": "a", "dash": "b", "interact": "x",
	"craft": "y", "bag": "back", "pause": "start",
	"skills": "dpad_up", "shards": "dpad_down",
	"hotbar_prev": "lb", "hotbar_next": "rb",
}
## Menu context reuses face buttons; conflicts only count
## within a context.
const MENU_BINDINGS := {"confirm": "a", "cancel": "b",
	"menu_prev": "lb", "menu_next": "rb"}
const ACTIONS := ["attack", "jump", "dash", "interact", "craft",
	"bag", "pause", "skills", "shards", "hotbar_prev", "hotbar_next"]

## ESDF parity: shipped keys verbatim, proposed marked.
const KEYBOARD := {
	"move_forward": {"keys": ["E", "W", "Up"], "shipped": true},
	"move_back": {"keys": ["D", "S", "Down"], "shipped": true},
	"move_left": {"keys": ["S", "A", "Left"], "shipped": true},
	"move_right": {"keys": ["F", "Right"], "shipped": true},
	"jump": {"keys": ["Space"], "shipped": true},
	"dash": {"keys": ["Shift"], "shipped": true},
	"interact": {"keys": ["G"], "shipped": true},
	"craft": {"keys": ["C"], "shipped": true},
	"attack": {"keys": ["R"], "shipped": true},
	"hotbar_cycle": {"keys": ["Q"], "shipped": true},
	"bag": {"keys": ["B"], "shipped": false},
	"pause": {"keys": ["Escape", "P"], "shipped": false},
	"skills": {"keys": ["K"], "shipped": false},
	"shards": {"keys": ["T"], "shipped": false},
}

const DEADZONE_INNER_DEFAULT := 0.18
const DEADZONE_OUTER_DEFAULT := 0.95
const CURVE_DEFAULT := 1.4

var bindings := {}
var deadzone_inner := DEADZONE_INNER_DEFAULT
var deadzone_outer := DEADZONE_OUTER_DEFAULT
var curve := CURVE_DEFAULT

func _init() -> void:
	bindings = DEFAULT_BINDINGS.duplicate()

## Radial deadzone with rescale and response curve: inside the
## inner zone is exactly zero, full tilt is exactly 1.0, and
## the usable band stretches over the whole output range.
static func _clean_num(value: Variant, fallback: float) -> float:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] \
			and not is_nan(float(value)):
		return float(value)
	return fallback

static func apply_deadzone(stick: Vector2, inner: float,
		outer: float, exponent: float) -> Vector2:
	if not is_finite(stick.x) or not is_finite(stick.y):
		return Vector2.ZERO
	var clean_inner := clampf(
		_clean_num(inner, DEADZONE_INNER_DEFAULT), 0.0, 0.9)
	var clean_outer := clampf(
		_clean_num(outer, DEADZONE_OUTER_DEFAULT),
		clean_inner + 0.01, 1.0)
	var clean_curve := clampf(
		_clean_num(exponent, CURVE_DEFAULT), 0.25, 4.0)
	var magnitude := stick.length()
	if magnitude <= clean_inner + 0.0001 or magnitude == 0.0:
		return Vector2.ZERO
	var scaled := clampf(
		(magnitude - clean_inner) / (clean_outer - clean_inner),
		0.0, 1.0)
	return stick / magnitude * pow(scaled, clean_curve)

func move_vector(stick: Vector2) -> Vector2:
	return apply_deadzone(stick, deadzone_inner, deadzone_outer, curve)

func look_vector(stick: Vector2) -> Vector2:
	return apply_deadzone(stick, deadzone_inner, deadzone_outer, curve)

func set_deadzone(inner: float, outer: float, exponent: float) -> Dictionary:
	deadzone_inner = clampf(
		_clean_num(inner, DEADZONE_INNER_DEFAULT), 0.0, 0.9)
	deadzone_outer = clampf(
		_clean_num(outer, DEADZONE_OUTER_DEFAULT),
		deadzone_inner + 0.01, 1.0)
	curve = clampf(
		_clean_num(exponent, CURVE_DEFAULT), 0.25, 4.0)
	return {"ok": true, "inner": deadzone_inner,
		"outer": deadzone_outer, "curve": curve}

func control_for(action: String) -> String:
	var control: Variant = bindings.get(action, "")
	return control if control is String \
		and control in CONTROLS else ""

func action_for(control: String) -> String:
	if control not in CONTROLS:
		return ""
	for action in ACTIONS:
		if control_for(action) == control:
			return action
	return ""

## Every action ends on a valid unique control: valid stored
## controls keep first claim in ACTIONS order, the rest take
## their default or the first free control.
func _sanitize_bindings() -> void:
	var used := {}
	var pending: Array = []
	for action in ACTIONS:
		var control := control_for(action)
		if control != "" and not used.has(control):
			used[control] = action
		else:
			pending.append(action)
	for action in pending:
		var fallback := str(DEFAULT_BINDINGS[action])
		if used.has(fallback):
			for control in CONTROLS:
				if not used.has(control):
					fallback = control
					break
		bindings[action] = fallback
		used[fallback] = action

## Remap outcome for the caller to apply. A control already
## bound to another action is a flagged conflict and nothing
## changes, unless allow_swap trades the two bindings.
func remap(action: String, control: String,
		allow_swap: bool = false) -> Dictionary:
	if action not in ACTIONS:
		return {"ok": false, "action": action, "control": control,
			"reason": "unknown_action", "conflict_with": "",
			"feedback": "Unknown action: %s" % action, "apply": {}}
	if control not in CONTROLS:
		return {"ok": false, "action": action, "control": control,
			"reason": "unknown_control", "conflict_with": "",
			"feedback": "Unknown control: %s" % control, "apply": {}}
	_sanitize_bindings()
	var old := control_for(action)
	var conflict := action_for(control)
	if conflict != "" and conflict != action and not allow_swap:
		return {"ok": false, "action": action, "control": control,
			"old": old, "reason": "conflict", "conflict_with": conflict,
			"feedback": "%s already drives %s." % [control, conflict],
			"apply": {}}
	bindings[action] = control
	var swapped := ""
	if conflict != "" and conflict != action:
		bindings[conflict] = old
		swapped = conflict
	return {"ok": true, "action": action, "control": control,
		"old": old, "reason": "", "conflict_with": swapped,
		"feedback": "%s now on %s." % [action, control],
		"apply": {"action": action, "control": control,
			"button_index": BUTTON_INDEX.get(control, -1),
			"axis_index": AXIS_INDEX.get(control, -1),
			"swapped_action": swapped,
			"swapped_control": old if swapped != "" else ""}}

func reset_bindings() -> void:
	bindings = DEFAULT_BINDINGS.duplicate()
	deadzone_inner = DEADZONE_INNER_DEFAULT
	deadzone_outer = DEADZONE_OUTER_DEFAULT
	curve = CURVE_DEFAULT

func to_dict() -> Dictionary:
	_sanitize_bindings()
	set_deadzone(deadzone_inner, deadzone_outer, curve)
	return {"bindings": bindings.duplicate(),
		"deadzone_inner": deadzone_inner,
		"deadzone_outer": deadzone_outer, "curve": curve}

## Load saved bindings, sanitizing: unknown actions/controls
## drop to defaults, duplicate controls keep the first action
## in ACTIONS order and reset the rest, deadzone clamps sane.
func from_dict(data: Variant) -> void:
	reset_bindings()
	if not (data is Dictionary):
		return
	var raw: Variant = data.get("bindings", {})
	if raw is Dictionary:
		var used := {}
		var pending: Array = []
		for action in ACTIONS:
			var raw_control: Variant = raw.get(action, "")
			var control := str(raw_control) \
				if raw_control is String else ""
			if control in CONTROLS and not used.has(control):
				bindings[action] = control
				used[control] = action
			else:
				pending.append(action)
		for action in pending:
			var fallback := str(DEFAULT_BINDINGS[action])
			if not used.has(fallback):
				bindings[action] = fallback
				used[fallback] = action
			else:
				for control in CONTROLS:
					if not used.has(control):
						bindings[action] = control
						used[control] = action
						break
	set_deadzone(
		_clean_num(data.get("deadzone_inner", null),
			DEADZONE_INNER_DEFAULT),
		_clean_num(data.get("deadzone_outer", null),
			DEADZONE_OUTER_DEFAULT),
		_clean_num(data.get("curve", null), CURVE_DEFAULT))
