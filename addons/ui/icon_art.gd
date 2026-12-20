extends Control
## Drawn item and weapon icons: simple bold shapes per id, no
## placeholder letters. setup(id, color) then queue_redraw.
## Coordinates are in a 0..1 box scaled to the control.

var _id := ""
var _color := Color.WHITE
var _shadow := false

func _c(color: Color) -> Color:
	return Color(0, 0, 0, 0.22) if _shadow else color

func setup(id: String, color: Color) -> void:
	_id = id.to_lower().replace(" ", "_")
	_color = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _p(x: float, y: float) -> Vector2:
	return Vector2(x * size.x, y * size.y)

func _line(a: Vector2, b: Vector2, color: Color, width := 0.09) -> void:
	var w := width * minf(size.x, size.y)
	if _shadow:
		draw_line(_p(a.x, a.y), _p(b.x, b.y), _c(color), w, true)
		return
	# Bevel: dark edge under, body, specular streak on top.
	draw_line(_p(a.x, a.y) + Vector2(w * 0.16, w * 0.16),
		_p(b.x, b.y) + Vector2(w * 0.16, w * 0.16), color.darkened(0.45), w, true)
	draw_line(_p(a.x, a.y), _p(b.x, b.y), color, w, true)
	draw_line(_p(a.x, a.y) - Vector2(w * 0.18, w * 0.18),
		_p(b.x, b.y) - Vector2(w * 0.18, w * 0.18),
		Color(1, 1, 1, 0.35), w * 0.32, true)

func _ball(at: Vector2, radius: float, color: Color) -> void:
	var r := radius * minf(size.x, size.y)
	if _shadow or color.a < 0.6:
		draw_circle(_p(at.x, at.y), r, _c(color))
		return
	# Sphere shading: dark base, body, lit cap, specular dot.
	draw_circle(_p(at.x, at.y), r, color.darkened(0.4))
	draw_circle(_p(at.x, at.y) - Vector2(r * 0.14, r * 0.14), r * 0.88, color)
	draw_circle(_p(at.x, at.y) - Vector2(r * 0.3, r * 0.34), r * 0.5, color.lightened(0.3))
	draw_circle(_p(at.x, at.y) - Vector2(r * 0.38, r * 0.44), r * 0.2,
		Color(1, 1, 1, 0.85))

func _poly(points: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for point in points:
		pts.append(_p(point.x, point.y))
	if _shadow or color.a < 0.6:
		draw_colored_polygon(pts, _c(color))
		return
	# Gradient fill: light from the top-left, shade to the
	# bottom-right, with a dark bevel edge under the shape.
	var bevel := PackedVector2Array()
	for point in pts:
		bevel.append(point + Vector2(size.x * 0.012, size.y * 0.016))
	draw_colored_polygon(bevel, color.darkened(0.5))
	var colors := PackedColorArray()
	for point in points:
		var t := clampf((point.x + point.y) * 0.5, 0.0, 1.0)
		colors.append(color.lightened(0.32).lerp(color.darkened(0.38), t))
	draw_polygon(pts, colors)
	# Edge light along the outline.
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(1, 1, 1, 0.22), maxf(1.5, size.x * 0.008), true)

func _draw() -> void:
	# Textured backdrop: vertical gradient bands in the tile
	# color, brushed diagonal grain, deterministic speckle, and
	# a bottom vignette. Then shadow, icon, gloss.
	var base := _color.darkened(0.3)
	for i in 24:
		var t := float(i) / 24.0
		draw_rect(Rect2(0, size.y * t, size.x, size.y / 24.0 + 1.0),
			base.lerp(base.darkened(0.45), t))
	var grain := Color(1, 1, 1, 0.05)
	for i in 14:
		var x := size.x * float(i) / 14.0
		draw_line(Vector2(x, size.y), Vector2(x + size.x * 0.35, 0), grain, 1.5, true)
	var seed_v := hash(_id)
	for i in 90:
		var h := (seed_v * 1103515245 + i * 12345) & 0x7fffffff
		var px := float(h % 997) / 997.0 * size.x
		var py := float((h / 997) % 991) / 991.0 * size.y
		var tone := Color(1, 1, 1, 0.07) if i % 2 == 0 else Color(0, 0, 0, 0.09)
		draw_circle(Vector2(px, py), maxf(1.2, size.x * 0.008), tone)
	for i in 8:
		var t := float(i) / 8.0
		draw_rect(Rect2(0, size.y * (0.72 + t * 0.28), size.x, size.y * 0.04),
			Color(0, 0, 0, 0.16 * t))
	# Inner rim light.
	draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(1, 1, 1, 0.14), false, 2.0)
	# Soft drop shadow pass, then the icon, then a gloss sweep.
	_shadow = true
	draw_set_transform(Vector2(size.x * 0.02, size.y * 0.03), 0, Vector2.ONE)
	_paint_icon()
	_shadow = false
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_paint_icon()
	# Top gloss: a translucent white cap fading down.
	for i in 6:
		var t := float(i) / 6.0
		draw_rect(Rect2(0, size.y * t * 0.3, size.x, size.y * 0.05),
			Color(1, 1, 1, 0.10 * (1.0 - t)))

func _paint_icon() -> void:
	var steel := Color(0.85, 0.9, 0.95)
	var dark := Color(0.25, 0.2, 0.15)
	var wood := Color(0.55, 0.38, 0.2)
	var gold := Color(1.0, 0.76, 0.18)
	match _id:
		"sword", "wooden_sword":
			var blade := wood if _id == "wooden_sword" else steel
			_poly([Vector2(0.62, 0.08), Vector2(0.78, 0.22), Vector2(0.42, 0.58), Vector2(0.3, 0.46)], blade)
			_line(Vector2(0.66, 0.14), Vector2(0.4, 0.5), Color(1, 1, 1, 0.75), 0.035)
			_line(Vector2(0.6, 0.2), Vector2(0.38, 0.48), Color(0.4, 0.45, 0.55, 0.5), 0.025)
			_line(Vector2(0.24, 0.52), Vector2(0.48, 0.76), gold, 0.1)
			_line(Vector2(0.36, 0.64), Vector2(0.18, 0.82), dark, 0.11)
			_ball(Vector2(0.15, 0.85), 0.07, gold)
		"scimitar":
			_poly([Vector2(0.3, 0.55), Vector2(0.55, 0.3), Vector2(0.85, 0.12), Vector2(0.72, 0.38), Vector2(0.45, 0.62)], steel)
			_line(Vector2(0.22, 0.5), Vector2(0.42, 0.72), gold, 0.1)
			_line(Vector2(0.32, 0.62), Vector2(0.16, 0.84), Color(0.85, 0.58, 0.2), 0.11)
		"dagger":
			_poly([Vector2(0.66, 0.1), Vector2(0.8, 0.24), Vector2(0.45, 0.55), Vector2(0.35, 0.45)], steel)
			_line(Vector2(0.3, 0.5), Vector2(0.48, 0.68), dark, 0.09)
			_line(Vector2(0.4, 0.6), Vector2(0.24, 0.8), wood, 0.1)
		"axe":
			_line(Vector2(0.35, 0.88), Vector2(0.62, 0.2), wood, 0.11)
			_poly([Vector2(0.55, 0.08), Vector2(0.88, 0.18), Vector2(0.82, 0.48), Vector2(0.52, 0.38)], steel)
		"pickaxe":
			_line(Vector2(0.5, 0.9), Vector2(0.5, 0.3), wood, 0.11)
			draw_arc(_p(0.5, 0.42), 0.34 * size.x, PI * 1.08, PI * 1.92, 24, _c(steel), 0.09 * size.x, true)
		"bow", "shortbow":
			draw_arc(_p(0.38, 0.5), 0.36 * size.x, -PI * 0.42, PI * 0.42, 24, _c(wood), 0.09 * size.x, true)
			_line(Vector2(0.62, 0.16), Vector2(0.62, 0.84), Color(0.9, 0.9, 0.85), 0.035)
			_line(Vector2(0.2, 0.5), Vector2(0.78, 0.5), steel, 0.05)
			_poly([Vector2(0.78, 0.44), Vector2(0.9, 0.5), Vector2(0.78, 0.56)], steel)
		"crossbow":
			_line(Vector2(0.5, 0.88), Vector2(0.5, 0.3), wood, 0.13)
			draw_arc(_p(0.5, 0.52), 0.38 * size.x, PI * 1.15, PI * 1.85, 24, _c(Color(0.85, 0.58, 0.2)), 0.09 * size.x, true)
			_line(Vector2(0.14, 0.34), Vector2(0.86, 0.34), Color(0.9, 0.9, 0.85), 0.035)
			_line(Vector2(0.5, 0.42), Vector2(0.5, 0.1), steel, 0.05)
		"wand":
			_line(Vector2(0.3, 0.88), Vector2(0.62, 0.34), Color(0.85, 0.58, 0.2), 0.1)
			_ball(Vector2(0.68, 0.26), 0.24, Color(1.0, 0.76, 0.18, 0.25))
			_ball(Vector2(0.68, 0.26), 0.16, gold)
			_ball(Vector2(0.68, 0.26), 0.08, Color(1, 0.92, 0.6))
		"staff":
			_line(Vector2(0.42, 0.92), Vector2(0.55, 0.3), wood, 0.1)
			_ball(Vector2(0.58, 0.2), 0.23, Color(0.7, 0.45, 1.0, 0.25))
			_ball(Vector2(0.58, 0.2), 0.15, Color(0.7, 0.45, 1.0))
		"spear":
			_line(Vector2(0.28, 0.9), Vector2(0.68, 0.3), wood, 0.09)
			_poly([Vector2(0.62, 0.34), Vector2(0.86, 0.08), Vector2(0.76, 0.42)], steel)
		"hammer":
			_line(Vector2(0.35, 0.9), Vector2(0.6, 0.35), wood, 0.11)
			_poly([Vector2(0.42, 0.12), Vector2(0.86, 0.24), Vector2(0.78, 0.48), Vector2(0.36, 0.36)], steel)
		"net":
			for i in 4:
				var t := 0.22 + float(i) * 0.18
				_line(Vector2(t, 0.18), Vector2(t, 0.78), Color(0.75, 0.65, 0.45), 0.04)
				_line(Vector2(0.16, t), Vector2(0.84, t), Color(0.75, 0.65, 0.45), 0.04)
			for corner in [Vector2(0.16, 0.18), Vector2(0.84, 0.18), Vector2(0.16, 0.78), Vector2(0.84, 0.78)]:
				_ball(corner, 0.07, dark)
		"bomb":
			_ball(Vector2(0.5, 0.58), 0.3, Color(0.15, 0.15, 0.18))
			_line(Vector2(0.5, 0.3), Vector2(0.66, 0.14), wood, 0.06)
			_ball(Vector2(0.7, 0.12), 0.08, Color(1, 0.6, 0.2))
		"sling", "slingshot":
			# A sling, not a slingshot: cords and a pouch.
			_line(Vector2(0.2, 0.14), Vector2(0.44, 0.52), Color(0.75, 0.65, 0.45), 0.05)
			_line(Vector2(0.82, 0.2), Vector2(0.58, 0.52), Color(0.75, 0.65, 0.45), 0.05)
			_poly([Vector2(0.34, 0.5), Vector2(0.68, 0.5), Vector2(0.6, 0.72), Vector2(0.42, 0.72)], Color(0.65, 0.45, 0.28))
			_ball(Vector2(0.51, 0.52), 0.11, Color(0.55, 0.55, 0.6))
			_line(Vector2(0.42, 0.72), Vector2(0.3, 0.9), Color(0.75, 0.65, 0.45), 0.05)
		"blowgun":
			_line(Vector2(0.18, 0.82), Vector2(0.78, 0.22), wood, 0.12)
			_ball(Vector2(0.84, 0.16), 0.07, Color(0.4, 0.8, 0.3))
		"bandage":
			_poly([Vector2(0.18, 0.3), Vector2(0.82, 0.3), Vector2(0.82, 0.7), Vector2(0.18, 0.7)], Color(0.95, 0.92, 0.85))
			_line(Vector2(0.5, 0.38), Vector2(0.5, 0.62), Color(0.85, 0.2, 0.2), 0.12)
			_line(Vector2(0.38, 0.5), Vector2(0.62, 0.5), Color(0.85, 0.2, 0.2), 0.12)
		"healing_potion", "damage_potion", "blood_vial":
			var liquid := Color(0.2, 0.8, 0.3) if _id == "healing_potion" else Color(0.85, 0.15, 0.15)
			_poly([Vector2(0.42, 0.12), Vector2(0.58, 0.12), Vector2(0.58, 0.34), Vector2(0.74, 0.58), Vector2(0.68, 0.86), Vector2(0.32, 0.86), Vector2(0.26, 0.58), Vector2(0.42, 0.34)], Color(0.85, 0.92, 0.95, 0.9))
			_poly([Vector2(0.34, 0.58), Vector2(0.66, 0.58), Vector2(0.68, 0.86), Vector2(0.32, 0.86)], liquid)
			_line(Vector2(0.4, 0.42), Vector2(0.36, 0.74), Color(1, 1, 1, 0.65), 0.045)
			_line(Vector2(0.42, 0.12), Vector2(0.58, 0.12), wood, 0.09)
		"meat", "cooked_meat", "brought_meal":
			_ball(Vector2(0.42, 0.42), 0.27, Color(0.75, 0.3, 0.25) if _id == "meat" else Color(0.55, 0.32, 0.18))
			_line(Vector2(0.58, 0.58), Vector2(0.8, 0.8), Color(0.95, 0.92, 0.85), 0.11)
			_ball(Vector2(0.84, 0.84), 0.09, Color(0.95, 0.92, 0.85))
		"wood", "heartwood", "ironwood":
			var bark := Color(0.5, 0.36, 0.2) if _id == "wood" else (Color(0.85, 0.58, 0.2) if _id == "heartwood" else Color(0.62, 0.3, 0.18))
			_poly([Vector2(0.16, 0.38), Vector2(0.78, 0.38), Vector2(0.78, 0.68), Vector2(0.16, 0.68)], bark)
			_ball(Vector2(0.78, 0.53), 0.15, bark.lightened(0.35))
			_ball(Vector2(0.78, 0.53), 0.07, bark.darkened(0.2))
		"stone":
			_poly([Vector2(0.2, 0.72), Vector2(0.3, 0.34), Vector2(0.58, 0.2), Vector2(0.84, 0.44), Vector2(0.78, 0.74)], Color(0.55, 0.55, 0.6))
		"iron_ore", "gold_ore", "mithril_ore":
			var tint := Color(0.85, 0.7, 0.56) if _id == "iron_ore" else (gold if _id == "gold_ore" else Color(0.45, 0.9, 1.0))
			_poly([Vector2(0.18, 0.78), Vector2(0.3, 0.5), Vector2(0.7, 0.5), Vector2(0.84, 0.78)], Color(0.5, 0.5, 0.55))
			_poly([Vector2(0.42, 0.55), Vector2(0.52, 0.14), Vector2(0.62, 0.55)], tint)
			_poly([Vector2(0.24, 0.6), Vector2(0.34, 0.32), Vector2(0.42, 0.6)], tint.darkened(0.15))
			_ball(Vector2(0.52, 0.2), 0.045, Color(1, 1, 1, 0.9))
			_ball(Vector2(0.68, 0.4), 0.035, Color(1, 1, 1, 0.7))
		"hide":
			_poly([Vector2(0.3, 0.16), Vector2(0.7, 0.16), Vector2(0.86, 0.5), Vector2(0.66, 0.86), Vector2(0.34, 0.86), Vector2(0.14, 0.5)], Color(0.65, 0.45, 0.28))
		"rope":
			draw_arc(_p(0.5, 0.5), 0.3 * size.x, 0, TAU, 32, _c(Color(0.75, 0.65, 0.45)), 0.09 * size.x, true)
			draw_arc(_p(0.5, 0.5), 0.17 * size.x, 0, TAU, 32, _c(Color(0.65, 0.55, 0.38)), 0.08 * size.x, true)
		"ember":
			_poly([Vector2(0.5, 0.08), Vector2(0.74, 0.5), Vector2(0.62, 0.86), Vector2(0.38, 0.86), Vector2(0.26, 0.5)], Color(1, 0.5, 0.15))
			_poly([Vector2(0.5, 0.36), Vector2(0.62, 0.62), Vector2(0.55, 0.84), Vector2(0.45, 0.84), Vector2(0.38, 0.62)], Color(1, 0.82, 0.3))
		"heart":
			_ball(Vector2(0.36, 0.38), 0.2, Color(0.9, 0.2, 0.3))
			_ball(Vector2(0.64, 0.38), 0.2, Color(0.9, 0.2, 0.3))
			_poly([Vector2(0.18, 0.46), Vector2(0.82, 0.46), Vector2(0.5, 0.88)], Color(0.9, 0.2, 0.3))
		"torch":
			_line(Vector2(0.42, 0.92), Vector2(0.52, 0.42), wood, 0.11)
			_poly([Vector2(0.56, 0.06), Vector2(0.74, 0.34), Vector2(0.62, 0.5), Vector2(0.44, 0.5), Vector2(0.4, 0.34)], Color(1, 0.55, 0.15))
		"trap":
			draw_arc(_p(0.5, 0.55), 0.32 * size.x, PI, TAU, 24, _c(steel), 0.08 * size.x, true)
			for i in 5:
				var x := 0.24 + float(i) * 0.13
				_poly([Vector2(x, 0.55), Vector2(x + 0.05, 0.36), Vector2(x + 0.1, 0.55)], steel)
			_line(Vector2(0.16, 0.72), Vector2(0.84, 0.72), dark, 0.08)
		"bear_tooth":
			_poly([Vector2(0.36, 0.14), Vector2(0.64, 0.14), Vector2(0.56, 0.6), Vector2(0.44, 0.88), Vector2(0.4, 0.55)], Color(0.95, 0.92, 0.82))
		"rabbits_foot":
			_ball(Vector2(0.5, 0.62), 0.2, Color(0.85, 0.8, 0.72))
			_ball(Vector2(0.38, 0.3), 0.11, Color(0.85, 0.8, 0.72))
			_ball(Vector2(0.62, 0.3), 0.11, Color(0.85, 0.8, 0.72))
		"blaster":
			_poly([Vector2(0.24, 0.36), Vector2(0.72, 0.3), Vector2(0.86, 0.4), Vector2(0.72, 0.52), Vector2(0.4, 0.56)], steel)
			_line(Vector2(0.4, 0.56), Vector2(0.34, 0.86), dark, 0.12)
			_ball(Vector2(0.84, 0.4), 0.07, Color(0.45, 0.9, 1.0))
		"claws":
			for i in 3:
				var x := 0.3 + float(i) * 0.2
				_poly([Vector2(x, 0.72), Vector2(x + 0.08, 0.2), Vector2(x + 0.16, 0.72)], steel)
		"fists":
			_ball(Vector2(0.42, 0.5), 0.26, Color(0.85, 0.65, 0.5))
			_ball(Vector2(0.66, 0.42), 0.2, Color(0.8, 0.6, 0.45))
		"mortar":
			_line(Vector2(0.3, 0.88), Vector2(0.62, 0.3), dark, 0.16)
			_ball(Vector2(0.68, 0.22), 0.13, Color(0.2, 0.2, 0.24))
			_line(Vector2(0.24, 0.88), Vector2(0.56, 0.88), steel, 0.08)
		"turret":
			_poly([Vector2(0.28, 0.86), Vector2(0.38, 0.5), Vector2(0.62, 0.5), Vector2(0.72, 0.86)], Color(0.4, 0.35, 0.7))
			_ball(Vector2(0.5, 0.42), 0.2, Color(0.5, 0.45, 0.8))
			_line(Vector2(0.5, 0.42), Vector2(0.86, 0.3), dark, 0.1)
			_ball(Vector2(0.5, 0.42), 0.07, Color(0.9, 0.2, 0.2))
		"premium_gem", "gem", "gems":
			# Flagship gem: faceted, glowing core, sparkles.
			_ball(Vector2(0.5, 0.5), 0.42, Color(0.35, 0.95, 1.0, 0.22))
			_poly([Vector2(0.28, 0.3), Vector2(0.72, 0.3), Vector2(0.86, 0.48), Vector2(0.5, 0.9), Vector2(0.14, 0.48)], Color(0.2, 0.85, 0.95))
			_poly([Vector2(0.28, 0.3), Vector2(0.5, 0.48), Vector2(0.14, 0.48)], Color(0.65, 0.98, 1.0))
			_poly([Vector2(0.72, 0.3), Vector2(0.86, 0.48), Vector2(0.5, 0.48)], Color(0.1, 0.6, 0.85))
			_poly([Vector2(0.38, 0.3), Vector2(0.62, 0.3), Vector2(0.5, 0.48)], Color(0.9, 1.0, 1.0))
			_ball(Vector2(0.5, 0.52), 0.09, Color(1, 1, 1, 0.95))
			_ball(Vector2(0.18, 0.18), 0.04, Color(1, 1, 1, 0.9))
			_ball(Vector2(0.84, 0.24), 0.03, Color(1, 1, 1, 0.8))
		"gold", "coin", "coins":
			_ball(Vector2(0.5, 0.5), 0.36, gold)
			_ball(Vector2(0.5, 0.5), 0.27, Color(1.0, 0.85, 0.35))
			_line(Vector2(0.5, 0.34), Vector2(0.5, 0.66), Color(0.8, 0.55, 0.1), 0.07)
		"greatsword":
			_poly([Vector2(0.6, 0.04), Vector2(0.82, 0.18), Vector2(0.44, 0.6), Vector2(0.28, 0.44)], steel)
			_line(Vector2(0.66, 0.12), Vector2(0.4, 0.52), Color(1, 1, 1, 0.8), 0.045)
			_line(Vector2(0.2, 0.5), Vector2(0.52, 0.82), gold, 0.12)
			_line(Vector2(0.36, 0.66), Vector2(0.14, 0.9), dark, 0.13)
			_ball(Vector2(0.12, 0.92), 0.07, Color(0.7, 0.2, 0.85))
		"chakram":
			draw_arc(_p(0.5, 0.5), 0.34 * size.x, 0, TAU, 40, _c(steel), 0.11 * size.x, true)
			draw_arc(_p(0.5, 0.5), 0.34 * size.x, -PI * 0.8, -PI * 0.25, 16, _c(Color(1, 1, 1, 0.75)), 0.035 * size.x, true)
			_ball(Vector2(0.5, 0.16), 0.06, gold)
			_ball(Vector2(0.5, 0.84), 0.06, gold)
		"arc_staff":
			_line(Vector2(0.42, 0.94), Vector2(0.55, 0.3), wood, 0.1)
			_ball(Vector2(0.58, 0.2), 0.25, Color(0.45, 0.9, 1.0, 0.25))
			_ball(Vector2(0.58, 0.2), 0.15, Color(0.45, 0.9, 1.0))
			_ball(Vector2(0.58, 0.2), 0.07, Color(1, 1, 1))
			_line(Vector2(0.38, 0.1), Vector2(0.5, 0.2), Color(0.8, 0.97, 1.0), 0.035)
			_line(Vector2(0.78, 0.08), Vector2(0.66, 0.2), Color(0.8, 0.97, 1.0), 0.035)
		"repeater_crossbow":
			_line(Vector2(0.5, 0.9), Vector2(0.5, 0.28), wood, 0.14)
			draw_arc(_p(0.5, 0.52), 0.38 * size.x, PI * 1.15, PI * 1.85, 24, _c(Color(0.85, 0.58, 0.2)), 0.09 * size.x, true)
			_line(Vector2(0.14, 0.34), Vector2(0.86, 0.34), Color(0.9, 0.9, 0.85), 0.035)
			_poly([Vector2(0.42, 0.46), Vector2(0.58, 0.46), Vector2(0.58, 0.68), Vector2(0.42, 0.68)], steel)
			_line(Vector2(0.46, 0.42), Vector2(0.46, 0.1), steel, 0.04)
			_line(Vector2(0.54, 0.42), Vector2(0.54, 0.1), steel, 0.04)
		"iron":
			_poly([Vector2(0.22, 0.66), Vector2(0.34, 0.42), Vector2(0.66, 0.42), Vector2(0.78, 0.66), Vector2(0.7, 0.74), Vector2(0.3, 0.74)], Color(0.78, 0.72, 0.68))
			_line(Vector2(0.34, 0.5), Vector2(0.66, 0.5), Color(1, 1, 1, 0.7), 0.04)
		"herb":
			_line(Vector2(0.5, 0.9), Vector2(0.5, 0.42), Color(0.25, 0.55, 0.25), 0.07)
			_poly([Vector2(0.5, 0.5), Vector2(0.2, 0.34), Vector2(0.22, 0.16), Vector2(0.5, 0.3)], Color(0.35, 0.75, 0.35))
			_poly([Vector2(0.5, 0.44), Vector2(0.8, 0.28), Vector2(0.78, 0.1), Vector2(0.5, 0.24)], Color(0.45, 0.85, 0.4))
			_poly([Vector2(0.5, 0.36), Vector2(0.4, 0.1), Vector2(0.58, 0.06), Vector2(0.58, 0.3)], Color(0.55, 0.9, 0.45))
		_:
			_ball(Vector2(0.5, 0.5), 0.3, _color)
