extends RefCounted
## Touch layout presets, pure: no nodes, no rendering. Joystick
## and button anchor layouts as data; the scene applies the
## outcome rects to touch_controls/hotbar.
##
## Default preset is shipped geometry, checked read-only:
## touch_controls.gd button offsets/radii from bottom-right,
## scale clamp(min_side/720, 0.55, 1.6), stick radius 95 floating
## in the left half below 35% height; hotbar.gd slot 45 (x1.4
## landscape), gap 6, shifted left to clear the thumb cluster,
## three touch slots above 8/9/0. Farm profile is the shipped
## Use/Interact/Bag trio.
##
## Lefty mirrors everything horizontally (settings_state
## touch_layout "mirrored"); compact pulls the cluster tighter
## to the corner at 0.8 scale (no settings option yet, direct
## set_preset only). Safe-area insets shrink the usable rect
## before anchoring, so notches and gesture bars never sit on
## a button. The hotbar zone lifts above the cluster when the
## shipped position would run under it (portrait), so layouts
## never overlap the hotbar zone.

const PRESETS := ["default", "lefty", "compact"]
const PROFILES := ["match", "farm"]
const STICK_RADIUS := 95.0
const BUTTONS := {
	"attack": {"label": "Attack", "radius": 62.0, "offset": Vector2(-240, -110)},
	"jump": {"label": "Jump", "radius": 48.0, "offset": Vector2(-110, -110)},
	"dash": {"label": "Dash", "radius": 48.0, "offset": Vector2(-370, -110)},
	"craft": {"label": "Craft", "radius": 48.0, "offset": Vector2(-240, -240)},
	"interact": {"label": "Shards", "radius": 48.0, "offset": Vector2(-110, -240)},
	"skill": {"label": "Skills", "radius": 48.0, "offset": Vector2(-370, -240)},
}
## Farm: single center Action (all use/interact, jump when nothing near), right
## Bag + Crafting stacked. Matches touch_controls FARM_BUTTONS.
const FARM_BUTTONS := {
	"interact": {"label": "Action", "radius": 84.0, "offset": Vector2(-286, -146)},
	"bag": {"label": "Bag", "radius": 48.0, "offset": Vector2(-110, -110)},
	"crafting": {"label": "Crafting", "radius": 48.0, "offset": Vector2(-110, -240)},
}

var preset := "default"
var profile := "match"

func set_preset(new_preset: String) -> bool:
	if new_preset not in PRESETS:
		return false
	preset = new_preset
	return true

func set_profile(new_profile: String) -> bool:
	if new_profile not in PROFILES:
		return false
	profile = new_profile
	return true

## settings_state touch choice, read-only: standard is the
## shipped default layout, mirrored is lefty.
func apply_settings(settings: Variant) -> bool:
	var choice := ""
	if settings is Dictionary:
		choice = str(settings.get("touch_layout", "standard"))
	elif settings != null and settings.has_method("get_value"):
		choice = str(settings.get_value("touch_layout"))
	match choice:
		"standard":
			return set_preset("default")
		"mirrored":
			return set_preset("lefty")
	return false

static func scale_for(viewport: Vector2) -> float:
	return clampf(minf(viewport.x, viewport.y) / 720.0, 0.55, 1.6)

## Full layout outcome for a viewport. safe_insets is
## {left, top, right, bottom} in pixels, all optional.
func layout(viewport: Vector2, safe_insets: Dictionary = {}) -> Dictionary:
	var safe := Rect2(
		float(safe_insets.get("left", 0.0)),
		float(safe_insets.get("top", 0.0)),
		viewport.x - float(safe_insets.get("left", 0.0))
			- float(safe_insets.get("right", 0.0)),
		viewport.y - float(safe_insets.get("top", 0.0))
			- float(safe_insets.get("bottom", 0.0)))
	var f := scale_for(viewport)
	var compact := 0.8 if preset == "compact" else 1.0
	var specs: Dictionary = FARM_BUTTONS if profile == "farm" else BUTTONS
	var buttons := {}
	for name in specs:
		var spec: Dictionary = specs[name]
		var center := safe.end + (spec["offset"] as Vector2) * f * compact
		if preset == "lefty":
			center.x = safe.position.x + (safe.end.x - center.x)
		var radius := float(spec["radius"]) * f * compact
		buttons[name] = {"label": spec["label"], "center": center,
			"radius": radius,
			"rect": Rect2(center - Vector2(radius, radius),
				Vector2(radius, radius) * 2.0)}
	var hotbar := _hotbar_zone(safe, buttons)
	var stick_zone := Rect2(safe.position.x,
		safe.position.y + safe.size.y * 0.35,
		safe.size.x * 0.5, safe.size.y * 0.65)
	if preset == "lefty":
		stick_zone.position.x = safe.position.x + safe.size.x * 0.5
	return {"preset": preset, "profile": profile, "scale": f,
		"safe_rect": safe, "buttons": buttons,
		"stick": {"zone": stick_zone, "radius": STICK_RADIUS * f * compact,
			"side": "right" if preset == "lefty" else "left"},
		"hotbar_zone": hotbar,
		"overlaps_hotbar": overlaps_hotbar(buttons, hotbar)}

## Shipped hotbar geometry, mirrored for lefty, lifted above
## the button cluster when it would run underneath it.
func _hotbar_zone(safe: Rect2, buttons: Dictionary) -> Rect2:
	var f := 1.4 if safe.size.x > safe.size.y else 1.0
	var slot := 45.0 * f
	var gap := 6.0 * f
	var total := 10.0 * slot + 9.0 * gap
	var x := minf(safe.position.x + (safe.size.x - total) * 0.5,
		safe.end.x - 440.0 * f - total)
	x = maxf(x, safe.position.x + 12.0 * f)
	if preset == "lefty":
		x = safe.position.x + (safe.end.x - (x + total))
	var y := safe.end.y - slot - 16.0 * f
	# Zone covers the bar plus the touch row above 8/9/0.
	var zone := Rect2(x, y - slot - gap, total, slot * 2.0 + gap + 16.0 * f)
	if overlaps_hotbar(buttons, zone):
		var cluster_top := INF
		for name in buttons:
			cluster_top = minf(cluster_top,
				(buttons[name]["rect"] as Rect2).position.y)
		zone.position.y = cluster_top - gap - zone.size.y
	return zone

static func overlaps_hotbar(buttons: Dictionary, zone: Rect2) -> bool:
	for name in buttons:
		if (buttons[name]["rect"] as Rect2).intersects(zone):
			return true
	return false

func to_dict() -> Dictionary:
	return {"preset": preset, "profile": profile}

func from_dict(data: Variant) -> void:
	preset = "default"
	profile = "match"
	if not (data is Dictionary):
		return
	set_preset(str(data.get("preset", "default")))
	set_profile(str(data.get("profile", "match")))
