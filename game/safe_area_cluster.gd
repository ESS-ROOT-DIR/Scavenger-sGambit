extends RefCounted
## Safe-area wire packet for the approved touch cluster.
## Pure: given button specs, viewport, and safe insets,
## returns centers/radii anchored inside the safe rect.
## Zero insets returns exactly the current live geometry:
## center = viewport + offset * scale.
##
## Wired 2026-12-18: touch_controls.gd preloads this,
## refreshes insets on ready/resize from
## DisplayServer.get_display_safe_area(), and buttons()
## anchors through anchored_buttons(). Main also shifts
## HUD/minimap/gem by the same insets. Approved cluster
## geometry unchanged; only the anchor moves.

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

## DisplayServer safe rect is physical pixels; the canvas
## viewport is stretch units. Comparing them raw made
## right/bottom insets clamp to zero on every phone and
## over-shifted left/top (round twenty-six). Convert by
## the window-to-canvas ratio first.
static func insets_from_display(viewport: Vector2,
		safe_rect: Rect2, window_size: Vector2) -> Dictionary:
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		return insets_from_safe_rect(viewport, safe_rect)
	var ratio := Vector2(viewport.x / window_size.x,
		viewport.y / window_size.y)
	return insets_from_safe_rect(viewport, Rect2(
		safe_rect.position * ratio, safe_rect.size * ratio))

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
