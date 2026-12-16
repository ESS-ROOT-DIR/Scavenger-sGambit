extends RefCounted
## Settings state, pure: no rendering, no nodes. Validated data
## with change outcomes the scene applies; meta persistence later
## via to_dict/from_dict.
##
## Defaults against shipped values, checked read-only 2026-12-15:
## - quality "best": main.gd _texture_quality default, tiers from
##   addons/skins/textures.gd. FLAG: textures.gd's own static
##   default is "normal"; main overrides it to "best" at boot.
##   The setting default matches what the player actually gets.
## - music/sfx volume 1.0: audio_manager takes linear 0..1 and
##   nothing shipped sets a lower default, so players sit at 1.0.
## - camera_sensitivity 1.0 multiplier: main.gd drag orbit is a
##   hardcoded 0.0025 rad/px; the setting scales it, 1.0 is
##   exactly shipped feel. Effective value in the outcome.
## - haptics true: addons/anim/haptics.gd enabled defaults true.
## - reduced_motion false: nothing shipped gates shake/bob, so
##   off is shipped behavior. Outcome carries shake_scale.
## - touch_layout "standard": no shipped user choice exists
##   (match/farm are scene profiles); standard is current layout,
##   mirrored is the left-handed flip for the scene to apply.

const VERSION := 1
const BASE_CAMERA_RAD_PER_PX := 0.0025  # main.gd drag orbit
const FIELDS := {
	"quality": {"label": "Quality", "type": "enum", "default": "best",
		"options": ["normal", "best", "ultra", "maximum"]},
	"reduced_motion": {"label": "Reduced motion", "type": "bool",
		"default": false},
	"haptics": {"label": "Haptics", "type": "bool", "default": true},
	"music_volume": {"label": "Music volume", "type": "float",
		"default": 1.0, "min": 0.0, "max": 1.0, "step": 0.05},
	"sfx_volume": {"label": "SFX volume", "type": "float",
		"default": 1.0, "min": 0.0, "max": 1.0, "step": 0.05},
	"camera_sensitivity": {"label": "Camera sensitivity",
		"type": "float", "default": 1.0, "min": 0.25, "max": 3.0,
		"step": 0.1},
	"touch_layout": {"label": "Touch layout", "type": "enum",
		"default": "standard", "options": ["standard", "mirrored"]},
}
const ORDER := ["quality", "reduced_motion", "haptics", "music_volume",
	"sfx_volume", "camera_sensitivity", "touch_layout"]

var values := {}

func _init() -> void:
	for field in ORDER:
		values[field] = FIELDS[field]["default"]

static func is_known(field: String) -> bool:
	return FIELDS.has(field)

func get_value(field: String) -> Variant:
	return values.get(field, null)

func is_default(field: String) -> bool:
	return is_known(field) and values[field] == FIELDS[field]["default"]

func dirty_fields() -> Array:
	var out: Array = []
	for field in ORDER:
		if not is_default(field):
			out.append(field)
	return out

## What the scene applies for a field at its current value.
func apply_hint(field: String) -> Dictionary:
	match field:
		"quality":
			return {"target": "Textures.set_quality", "value": values[field]}
		"haptics":
			return {"target": "Haptics.enabled", "value": values[field]}
		"music_volume":
			return {"target": "AudioManager.set_music_volume",
				"value": values[field]}
		"sfx_volume":
			return {"target": "AudioManager.set_sfx_volume",
				"value": values[field]}
		"camera_sensitivity":
			return {"target": "camera_drag_rad_per_px",
				"value": BASE_CAMERA_RAD_PER_PX * float(values[field])}
		"reduced_motion":
			return {"target": "shake_scale",
				"value": 0.0 if values[field] else 1.0}
		"touch_layout":
			return {"target": "touch_mirror",
				"value": values[field] == "mirrored"}
	return {}

func _outcome(ok: bool, field: String, old: Variant, clamped: bool,
		reason: String, feedback: String) -> Dictionary:
	return {"ok": ok, "field": field, "old": old,
		"new": values.get(field, null), "clamped": clamped,
		"changed": ok and old != values.get(field, null),
		"reason": reason, "feedback": feedback,
		"apply": apply_hint(field) if ok else {}}

## Set a field with validation: numbers clamp into range (and say
## so), enums and wrong types refuse unchanged, unknown refuses.
func set_value(field: String, value: Variant) -> Dictionary:
	if not is_known(field):
		return _outcome(false, field, null, false, "unknown_field",
			"Unknown setting: %s" % field)
	var spec: Dictionary = FIELDS[field]
	var old: Variant = values[field]
	match str(spec["type"]):
		"bool":
			if not (value is bool):
				return _outcome(false, field, old, false, "bad_type",
					"%s is on or off." % spec["label"])
			values[field] = value
		"enum":
			if not (value is String) or value not in spec["options"]:
				return _outcome(false, field, old, false, "bad_option",
					"%s options: %s." % [spec["label"],
						", ".join(spec["options"])])
			values[field] = value
		"float":
			if not (value is float or value is int):
				return _outcome(false, field, old, false, "bad_type",
					"%s is a number." % spec["label"])
			var clamped_value := clampf(float(value),
				float(spec["min"]), float(spec["max"]))
			values[field] = clamped_value
			return _outcome(true, field, old,
				clamped_value != float(value), "",
				"%s clamped to %s." % [spec["label"], clamped_value]
				if clamped_value != float(value) else "")
	return _outcome(true, field, old, false, "", "")

## Cycle an enum or flip a bool, for tap-to-change rows.
func cycle(field: String, dir: int = 1) -> Dictionary:
	if not is_known(field):
		return _outcome(false, field, null, false, "unknown_field",
			"Unknown setting: %s" % field)
	var spec: Dictionary = FIELDS[field]
	match str(spec["type"]):
		"bool":
			return set_value(field, not values[field])
		"enum":
			var options: Array = spec["options"]
			var at := options.find(values[field])
			return set_value(field,
				options[(at + dir + options.size()) % options.size()])
	return _outcome(false, field, values[field], false, "not_cyclable",
		"%s steps instead." % spec["label"])

## Step a numeric field by its step, clamped at the ends.
func step(field: String, dir: int = 1) -> Dictionary:
	if not is_known(field):
		return _outcome(false, field, null, false, "unknown_field",
			"Unknown setting: %s" % field)
	var spec: Dictionary = FIELDS[field]
	if str(spec["type"]) != "float":
		return _outcome(false, field, values[field], false,
			"not_steppable", "%s cycles instead." % spec["label"])
	var next := snappedf(float(values[field])
		+ float(spec["step"]) * signi(dir), 0.001)
	return set_value(field, next)

func reset(field: String = "") -> Dictionary:
	if field != "":
		if not is_known(field):
			return _outcome(false, field, null, false, "unknown_field",
				"Unknown setting: %s" % field)
		return set_value(field, FIELDS[field]["default"])
	for name in ORDER:
		values[name] = FIELDS[name]["default"]
	return {"ok": true, "field": "", "old": null, "new": null,
		"clamped": false, "changed": true, "reason": "",
		"feedback": "Settings reset to defaults.", "apply": {}}

## Rows for a settings panel: field, label, value, display text,
## and whether it differs from default.
func rows() -> Array:
	var out: Array = []
	for field in ORDER:
		var spec: Dictionary = FIELDS[field]
		var display := str(values[field])
		if str(spec["type"]) == "bool":
			display = "On" if values[field] else "Off"
		elif field.ends_with("_volume"):
			display = "%d%%" % roundi(float(values[field]) * 100.0)
		elif field == "camera_sensitivity":
			display = "%.1fx" % float(values[field])
		out.append({"field": field, "label": spec["label"],
			"value": values[field], "display": display,
			"is_default": is_default(field), "type": spec["type"]})
	return out

func to_dict() -> Dictionary:
	return {"version": VERSION, "values": values.duplicate()}

## Load saved values, sanitizing through the same validation as
## set_value: invalid entries fall back to defaults, numbers
## clamp, unknown fields drop.
func from_dict(data: Variant) -> void:
	for field in ORDER:
		values[field] = FIELDS[field]["default"]
	if not (data is Dictionary):
		return
	var raw: Variant = data.get("values", {})
	if not (raw is Dictionary):
		return
	for field in ORDER:
		if raw.has(field):
			set_value(field, raw[field])
