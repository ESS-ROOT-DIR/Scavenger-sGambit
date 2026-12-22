extends RefCounted
## Editable touch controls, pure config: preset, button
## size, opacity. Persisted user://touch_controls.json,
## applied live to the touch cluster in match and farm.
## Default is exactly the approved geometry: default
## preset, size 1.0, opacity 1.0 changes nothing.

const AtomicJson := preload("res://addons/save/atomic_json.gd")

const PATH := "user://touch_controls.json"
const PRESETS := ["default", "lefty", "compact"]
const SIZE_MIN := 0.8
const SIZE_MAX := 1.3
const OPACITY_MIN := 0.35
const OPACITY_MAX := 1.0

var preset := "default"
var size := 1.0
var opacity := 1.0

static func load_config() -> RefCounted:
	var cfg: RefCounted = load(
		"res://game/touch_controls_config.gd").new()
	if FileAccess.file_exists(PATH):
		cfg.from_dict(AtomicJson.read(PATH))
	return cfg

func save() -> bool:
	return AtomicJson.write(PATH, to_dict())

func reset() -> void:
	preset = "default"
	size = 1.0
	opacity = 1.0

func set_preset(value: String) -> bool:
	if value not in PRESETS:
		return false
	preset = value
	return true

func set_size(value: float) -> void:
	size = clampf(value, SIZE_MIN, SIZE_MAX)

func set_opacity(value: float) -> void:
	opacity = clampf(value, OPACITY_MIN, OPACITY_MAX)

func to_dict() -> Dictionary:
	return {"preset": preset, "size": size,
		"opacity": opacity}

func from_dict(data: Variant) -> void:
	reset()
	if not (data is Dictionary):
		return
	set_preset(str(data.get("preset", "default")))
	set_size(float(data.get("size", 1.0)))
	set_opacity(float(data.get("opacity", 1.0)))

## Caller owns the node; config only sets its three
## editable facts and asks for a redraw.
func apply_to(touch: Control) -> void:
	if touch == null:
		return
	touch.layout_preset = preset
	touch.button_scale = size
	touch.button_opacity = opacity
	touch.queue_redraw()
