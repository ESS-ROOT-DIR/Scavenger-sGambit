extends RefCounted
## Safe-area wire packet for the approved touch cluster.
## Pure: given button specs, viewport, and safe insets,
## returns centers/radii anchored inside the safe rect.
## Zero insets returns exactly the current live geometry:
## center = viewport + offset * scale.
##
## WIRE PACKET for schema (touch_controls.gd, read-only here):
## 1. Top of file after cooldown vars (~line 72):
##      const SafeAreaCluster := preload("res://game/safe_area_cluster.gd")
##      var safe_insets := {"left": 0.0, "top": 0.0,
##          "right": 0.0, "bottom": 0.0}
## 2. In _ready() (~line 104) and on NOTIFICATION_RESIZED:
##      safe_insets = SafeAreaCluster.insets_from_safe_rect(
##          get_viewport_rect().size,
##          Rect2(DisplayServer.get_display_safe_area()))
## 3. Replace buttons() body lines 112-121 anchor:
##      var specs := FARM_BUTTONS if profile == "farm" else BUTTONS
##      return SafeAreaCluster.anchored_buttons(specs,
##          get_viewport_rect().size, safe_insets)
## _draw/_press already consume buttons(), no other change.
## Approved cluster geometry unchanged; only anchor moves.

static func scale_for(viewport: Vector2) -> float:
	return clampf(minf(viewport.x, viewport.y) / 720.0, 0.55, 1.6)

static func insets_from_safe_rect(viewport: Vector2,
		safe_rect: Rect2) -> Dictionary:
	if safe_rect.size.x <= 0.0 or safe_rect.size.y <= 0.0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	return {
		"left": maxf(0.0, safe_rect.position.x),
		"top": maxf(0.0, safe_rect.position.y),
		"right": maxf(0.0, viewport.x - safe_rect.end.x),
		"bottom": maxf(0.0, viewport.y - safe_rect.end.y),
	}

static func anchored_buttons(specs: Dictionary, viewport: Vector2,
		insets: Dictionary) -> Dictionary:
	var f := scale_for(viewport)
	var anchor := viewport - Vector2(
		float(insets.get("right", 0.0)),
		float(insets.get("bottom", 0.0)))
	var out := {}
	for name in specs:
		var spec: Dictionary = specs[name]
		out[name] = [anchor + (spec["offset"] as Vector2) * f,
			float(spec["radius"]) * f]
	return out
