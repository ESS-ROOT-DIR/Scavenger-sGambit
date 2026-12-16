extends RefCounted
## Match icon pressed-feedback packet, pure color choice.
## Pressed reads distinct from idle AND from cooldown:
## pressed shrinks alpha and cools the tint, cooldown
## stays grey-blue dim, ready stays warm bright.
##
## WIRE PACKET for schema (touch_controls.gd read-only here):
## 1. Near top preloads (~line 49):
##      const PressedFeedback := preload("res://game/pressed_feedback.gd")
## 2. Replace lines 154-156:
##      var lit: bool = cooldown_style == "off" \
##          or float(cooldowns.get(name, 1.0)) >= 1.0
##      draw_texture_rect(icon2,
##          Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0),
##          false, PressedFeedback.icon_color(pressed, lit))
## pressed already computed line 132. main.gd needs no
## change: it feeds cooldowns/skill_class lines 1540-1549,
## pressed state lives in touch _fingers already.

static func icon_color(pressed: bool, lit: bool) -> Color:
	if pressed and lit:
		return Color(0.85, 0.9, 1.15, 0.75)
	if pressed:
		return Color(0.4, 0.45, 0.65, 0.6)
	if lit:
		return Color(1.25, 1.25, 1.0, 1.0)
	return Color(0.55, 0.55, 0.6, 0.85)
