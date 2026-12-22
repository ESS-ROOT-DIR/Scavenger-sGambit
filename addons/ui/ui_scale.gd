class_name UiScale
## One rule for every screen: portrait is 1x, landscape is 2x. Buttons and
## menus read this so a phone held sideways gets controls big enough to hit.
## A phone in portrait is already fine at 1x.

static func factor(size: Vector2) -> float:
	return 2.0 if size.x > size.y else 1.0

## Touch layout scale, one home (round94): authored for 720p
## short side, clamped so tiny and huge viewports stay usable.
static func layout_factor(size: Vector2) -> float:
	return clampf(minf(size.x, size.y) / 720.0, 0.55, 1.6)
