extends RefCounted
## Fat-finger scrollbar for settings surfaces. The main HUD
## panel already ships a 48px bar (game/main.gd); Settings,
## keyboard bindings, and gamepad remap kept the engine's thin
## default, which a thumb cannot reliably grab. One helper so
## every settings scroll matches: 48px wide, bright grabber,
## dark track, pressed state distinct. Touch reaches it
## through emulate-mouse-from-touch, same as the main panel.

const WIDTH := 48.0

static func apply(scroll: ScrollContainer) -> VScrollBar:
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = WIDTH
	bar.add_theme_stylebox_override("scroll", _style(Color(0.10, 0.11, 0.15, 0.9)))
	bar.add_theme_stylebox_override("grabber", _style(Color(0.55, 0.62, 0.75, 0.95)))
	bar.add_theme_stylebox_override("grabber_highlight", _style(Color(0.75, 0.82, 0.95, 1.0)))
	bar.add_theme_stylebox_override("grabber_pressed", _style(Color(1.0, 0.8, 0.25, 1.0)))
	return bar

## Fat bar + always shown + reserved gutter inside the
## scroll, so rows never run under the bar or reflow
## mid-tap when content grows (round nineteen main
## panel, round twenty farm/hub).
static func wrap(scroll: ScrollContainer,
		content: Control) -> void:
	scroll.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = \
		ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	apply(scroll)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gutter := MarginContainer.new()
	gutter.add_theme_constant_override("margin_right", 56)
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gutter.add_child(content)
	scroll.add_child(gutter)

static func _style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
