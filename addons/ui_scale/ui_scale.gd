class_name UiScale
## One rule for every screen: portrait is 1x, landscape is 2x. Buttons and
## menus read this so a phone held sideways gets controls big enough to hit.
## A phone in portrait is already fine at 1x.
##
## Leaf module (gap closure row 5): no dependencies, copy this folder
## alone. Addons outside ui preload this file directly instead of
## coupling to the whole ui addon for one rule.

static func factor(size: Vector2) -> float:
	return 2.0 if size.x > size.y else 1.0

## Touch layout scale, one home: authored for a
## 720p short side, clamped so tiny and huge
## viewports stay usable. Base and clamps are
## caller params at shipped defaults.
static func layout_factor(size: Vector2,
		base: float = 720.0, lo: float = 0.55,
		hi: float = 1.6) -> float:
	if base <= 0.0:
		return clampf(1.0, lo, hi)
	return clampf(minf(size.x, size.y) / base, lo, hi)
