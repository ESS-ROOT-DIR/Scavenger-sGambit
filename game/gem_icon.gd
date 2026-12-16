extends Control
## Epic purple gem HUD icon: faceted diamond, drawn, pulsing.
## Sexy not a text glyph. Clear of minimap and pause by layout.
var _t := 0.0
func _ready() -> void:
	custom_minimum_size = Vector2(34, 40)
	mouse_filter = MOUSE_FILTER_IGNORE
func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
func _draw() -> void:
	var c := size * 0.5
	var pulse := 1.0 + 0.08 * sin(_t * 3.0)
	var w := 15.0 * pulse
	var h := 19.0 * pulse
	# Halo glow
	draw_circle(c, w * 1.25, Color(0.62, 0.3, 1.0, 0.22))
	var top := c + Vector2(0, -h)
	var left := c + Vector2(-w, -h * 0.25)
	var right := c + Vector2(w, -h * 0.25)
	var bottom := c + Vector2(0, h)
	var waist_l := c + Vector2(-w * 0.45, -h * 0.25)
	var waist_r := c + Vector2(w * 0.45, -h * 0.25)
	# Crown facets
	draw_colored_polygon(PackedVector2Array([top, waist_l, left]),
		Color(0.78, 0.5, 1.0))
	draw_colored_polygon(PackedVector2Array([top, waist_r, waist_l]),
		Color(0.92, 0.72, 1.0))
	draw_colored_polygon(PackedVector2Array([top, right, waist_r]),
		Color(0.62, 0.32, 0.98))
	# Pavilion facets
	draw_colored_polygon(PackedVector2Array([left, waist_l, bottom]),
		Color(0.48, 0.18, 0.88))
	draw_colored_polygon(PackedVector2Array([waist_l, waist_r, bottom]),
		Color(0.66, 0.3, 1.0))
	draw_colored_polygon(PackedVector2Array([waist_r, right, bottom]),
		Color(0.38, 0.12, 0.72))
	# White-hot core + sparkle
	draw_circle(c + Vector2(0, -h * 0.1), 3.2, Color(1, 0.97, 1, 0.95))
	var sp := c + Vector2(w * 0.55, -h * 0.72)
	var r := 4.0 + 1.5 * sin(_t * 5.0)
	draw_line(sp + Vector2(-r, 0), sp + Vector2(r, 0), Color.WHITE, 1.6)
	draw_line(sp + Vector2(0, -r), sp + Vector2(0, r), Color.WHITE, 1.6)
