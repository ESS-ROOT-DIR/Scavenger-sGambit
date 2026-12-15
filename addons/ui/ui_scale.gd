class_name UiScale
## One rule for every screen: portrait is 1x, landscape is 2x. Buttons and
## menus read this so a phone held sideways gets controls big enough to hit.
## A phone in portrait is already fine at 1x.

static func factor(size: Vector2) -> float:
	return 2.0 if size.x > size.y else 1.0
