extends Node2D
## A gray-box room, drawn from rectangles. Each rect gets a colored polygon
## and a StaticBody2D with a rectangle collider, so the room is both
## the art and the level. build() appends: calling it again adds the
## new rects on top of the old ones instead of replacing the room.
## bounds() is in local positions, so it matches camera limits only
## when this node sits at the origin. The parallax background is one
## layer per color.

var _solids: Array[StaticBody2D] = []

func build(rects: Array, color := Color(0.5, 0.5, 0.55)) -> void:
	for r in rects:
		_solid(Rect2(r), color)

func solid_count() -> int:
	return _solids.size()

## The union of the solids, for the camera limits.
func bounds() -> Rect2:
	if _solids.is_empty():
		return Rect2()
	var out := Rect2()
	for i in range(_solids.size()):
		var body := _solids[i]
		var shape: RectangleShape2D = body.get_node("CollisionShape2D").shape
		var rect := Rect2(body.position - shape.size * 0.5, shape.size)
		out = rect if i == 0 else out.merge(rect)
	return out

func background(colors: Array) -> ParallaxBackground:
	var bg := ParallaxBackground.new()
	bg.name = "ParallaxBackground"
	add_child(bg)
	for i in range(colors.size()):
		var layer := ParallaxLayer.new()
		layer.motion_scale = Vector2(0.2 * (i + 1), 0.2 * (i + 1))
		layer.motion_mirroring = Vector2(1600, 0)
		bg.add_child(layer)
		for j in 4:
			var rect := ColorRect.new()
			rect.color = colors[i]
			rect.position = Vector2(j * 400 + i * 120, 300 + i * 60)
			rect.size = Vector2(220, 260)
			layer.add_child(rect)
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
