extends Node2D
## A gray-box room, drawn from rectangles. Each rect gets a colored polygon
## and a StaticBody2D with a rectangle collider, so the room is both
## the art and the level. build() appends: calling it again adds the
## new rects on top of the old ones instead of replacing the room.
## bounds() is in local positions, so it matches camera limits only
## when this node sits at the origin. The parallax background is one
## layer per color.
##
## Junk cannot abort or poison the room: non-rect, non-finite
## and zero-size entries are skipped (the rest still build),
## a negative size reads as the span it names, junk colors
## are skipped in background(), and freed solids drop out of
## solid_count()/bounds() instead of script-erroring them.

var _solids: Array[StaticBody2D] = []

func _clean(value: float, fallback: float) -> float:
	if is_nan(value):
		return fallback
	return clampf(value, 0.0, 1.0)

func _clean_color(color: Color) -> Color:
	return Color(_clean(color.r, 0.5), _clean(color.g, 0.5),
		_clean(color.b, 0.55), _clean(color.a, 1.0))

func build(rects: Array, color := Color(0.5, 0.5, 0.55)) -> void:
	for r in rects:
		if typeof(r) != TYPE_RECT2:
			continue
		var rect: Rect2 = r
		if not (rect.position.is_finite()
				and rect.size.is_finite()):
			continue
		rect = rect.abs()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		_solid(rect, _clean_color(color))

## Live solids only; a freed body drops out of the count.
func _live_solids() -> Array[StaticBody2D]:
	var out: Array[StaticBody2D] = []
	for body in _solids:
		if is_instance_valid(body):
			out.append(body)
	_solids = out
	return out

func solid_count() -> int:
	return _live_solids().size()

## The union of the solids, for the camera limits. A solid
## whose shape was freed or replaced contributes nothing.
func bounds() -> Rect2:
	var out := Rect2()
	var first := true
	for body in _live_solids():
		var node := body.get_node_or_null("CollisionShape2D")
		if node == null or not (node is CollisionShape2D):
			continue
		var shape: Shape2D = node.shape
		if not (shape is RectangleShape2D):
			continue
		var size: Vector2 = shape.size
		if not (body.position.is_finite() and size.is_finite()):
			continue
		var rect := Rect2(body.position - size * 0.5, size)
		out = rect if first else out.merge(rect)
		first = false
	return out

func background(colors: Array) -> ParallaxBackground:
	var bg := ParallaxBackground.new()
	bg.name = "ParallaxBackground"
	add_child(bg)
	var layer_i := 0
	for entry in colors:
		if typeof(entry) != TYPE_COLOR:
			continue
		var layer := ParallaxLayer.new()
		layer.motion_scale = Vector2(
			0.2 * (layer_i + 1), 0.2 * (layer_i + 1))
		layer.motion_mirroring = Vector2(1600, 0)
		bg.add_child(layer)
		for j in 4:
			var rect := ColorRect.new()
			rect.color = _clean_color(entry)
			rect.position = Vector2(
				j * 400 + layer_i * 120, 300 + layer_i * 60)
			rect.size = Vector2(220, 260)
			layer.add_child(rect)
		layer_i += 1
	return bg

func _solid(rect: Rect2, color: Color) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		-rect.size * 0.5,
		Vector2(rect.size.x * 0.5, -rect.size.y * 0.5),
		rect.size * 0.5,
		Vector2(-rect.size.x * 0.5, rect.size.y * 0.5)])
	poly.color = color
	body.add_child(poly)
	add_child(body)
	_solids.append(body)
	return body
