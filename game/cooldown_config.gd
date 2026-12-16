extends RefCounted
## Cooldown display config persistence: style + colors survive
## save/load at user://cooldown.json. Corrupt files, invalid
## styles, and alpha-0 colors fall back plainly to defaults,
## same rules TouchControls setters enforce live.
##
## Settings packet (schema integration, settings_ui.gd):
## after the Reduce motion CheckButton (line ~113-115), add
##   var cd_row := CooldownSettingsRow.new()
##   box.add_child(cd_row)
## with const preload at top; row emits changed(config) and
## main applies + saves. No pinned screen redesign: one row
## in the existing scroll box, 56px tall touch target.

const PATH := "user://cooldown.json"
const STYLES := ["arc", "fill", "both", "off"]
const DEFAULT_READY := Color(0.4, 1.0, 0.5, 0.95)
const DEFAULT_CHARGING := Color(1.0, 0.75, 0.3, 0.95)

var style := "both":
	set(value):
		style = value if value in STYLES else "off"
var ready_color := DEFAULT_READY:
	set(value):
		ready_color = value if value.a >= 0.05 else DEFAULT_READY
var charging_color := DEFAULT_CHARGING:
	set(value):
		charging_color = value if value.a >= 0.05 else DEFAULT_CHARGING

func to_dict() -> Dictionary:
	return {
		"style": style,
		"ready": [ready_color.r, ready_color.g, ready_color.b, ready_color.a],
		"charging": [charging_color.r, charging_color.g,
			charging_color.b, charging_color.a],
	}

static func from_dict(data: Dictionary):
	var cfg = new()
	cfg.style = str(data.get("style", "both"))
	cfg.ready_color = _parse_color(data.get("ready"), DEFAULT_READY)
	cfg.charging_color = _parse_color(data.get("charging"), DEFAULT_CHARGING)
	return cfg

static func _parse_color(value: Variant, fallback: Color) -> Color:
	if value is Array and value.size() == 4:
		var parsed := Color(float(value[0]), float(value[1]),
			float(value[2]), float(value[3]))
		return parsed if parsed.a >= 0.05 else fallback
	return fallback

func save(path: String = PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	return true

static func load_config(path: String = PATH):
	if not FileAccess.file_exists(path):
		return new()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return new()
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return new()
	var parsed: Variant = json.data
	if parsed is not Dictionary:
		return new()
	return from_dict(parsed)

## Apply onto a TouchControls node (duck-typed: style/colors).
func apply_to(touch: Object) -> void:
	touch.cooldown_style = style
	touch.cooldown_ready_color = ready_color
	touch.cooldown_charging_color = charging_color

static func from_touch(touch: Object):
	var cfg = new()
	cfg.style = str(touch.cooldown_style)
	cfg.ready_color = touch.cooldown_ready_color
	cfg.charging_color = touch.cooldown_charging_color
	return cfg
