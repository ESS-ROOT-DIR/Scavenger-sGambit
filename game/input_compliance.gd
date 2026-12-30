extends RefCounted
## Shipped input compliance surface over catalog
## addons/input/input_compliance.gd (round179):
## catalog junk guards land (null/impostor
## bindings or pad degrade to fallback keys, no
## pad control); shipped thirteen-action schema,
## ESDF primary with WASD/arrows fallback only
## where free, pad/mouse/stick mapping, and
## no-hotbar law stay exact via
## game/input_adapter.gd, which strips catalog
## hotbar_cycle/hotbar_prev after apply.

const CatalogIC := preload(
	"res://addons/input/input_compliance.gd")
const Adapter := preload("res://game/input_adapter.gd")
const GamepadLayout := preload(
	"res://game/gamepad_layout.gd")
const AtomicJson := preload(
	"res://addons/atomic_json/atomic_json.gd")

const PAD_PATH := "user://gamepad.json"
const DEADZONE := 0.18
const SCHEMA := {
	"move_forward": {"binding": "move_up",
		"fallback": [KEY_W, KEY_UP], "pad": "",
		"mouse": -1, "axis": [1, -1.0]},
	"move_back": {"binding": "move_down",
		"fallback": [KEY_S, KEY_DOWN], "pad": "",
		"mouse": -1, "axis": [1, 1.0]},
	"move_left": {"binding": "move_left",
		"fallback": [KEY_A, KEY_LEFT], "pad": "",
		"mouse": -1, "axis": [0, -1.0]},
	"move_right": {"binding": "move_right",
		"fallback": [KEY_D, KEY_RIGHT], "pad": "",
		"mouse": -1, "axis": [0, 1.0]},
	"jump": {"binding": "jump", "fallback": [],
		"pad": "jump", "mouse": -1, "axis": []},
	"dash": {"binding": "dash", "fallback": [],
		"pad": "dash", "mouse": -1, "axis": []},
	"attack": {"binding": "attack", "fallback": [],
		"pad": "attack", "mouse": MOUSE_BUTTON_LEFT,
		"axis": []},
	"interact": {"binding": "interact", "fallback": [],
		"pad": "interact", "mouse": -1, "axis": []},
	"craft": {"binding": "", "fallback": [KEY_C],
		"pad": "craft", "mouse": -1, "axis": []},
	"bag": {"binding": "", "fallback": [KEY_B],
		"pad": "bag", "mouse": -1, "axis": []},
	"pause": {"binding": "",
		"fallback": [KEY_ESCAPE, KEY_P], "pad": "pause",
		"mouse": -1, "axis": []},
	"skills": {"binding": "secondary", "fallback": [],
		"pad": "skills", "mouse": -1, "axis": []},
	"shards": {"binding": "", "fallback": [KEY_T],
		"pad": "shards", "mouse": -1, "axis": []},
}

static func load_bindings() -> Resource:
	return CatalogIC.load_bindings()

static func load_pad() -> RefCounted:
	var pad: RefCounted = GamepadLayout.new()
	if FileAccess.file_exists(PAD_PATH):
		pad.from_dict(AtomicJson.read(PAD_PATH))
	return pad

static func save_pad(pad: RefCounted) -> bool:
	if pad == null or not is_instance_valid(pad) \
			or not pad.has_method("to_dict"):
		return false
	var data: Variant = pad.to_dict()
	if not data is Dictionary:
		return false
	return AtomicJson.write(PAD_PATH,
		Adapter.prune_pad_dict(data))

## Pure gate: gameplay input is dead while any
## modal (panel or bindings remap) is open.
## Micheal, 2026-12-15: nothing outside the
## open settings may be hit.
static func gameplay_allowed(panel_open: bool,
		bindings_open: bool) -> bool:
	return CatalogIC.gameplay_allowed(
		panel_open, bindings_open)

static func apply_all(bindings: Resource,
		pad: RefCounted) -> Dictionary:
	return Adapter.strip_hotbar(
		CatalogIC.apply_all(bindings, pad))
