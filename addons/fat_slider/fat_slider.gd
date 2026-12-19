extends RefCounted
## Fat-finger slider toolkit (Micheal 2026-12-19):
## every slider in the UI gets a thumb-sized grabber
## and a thick track, same law as the fat scrollbar.
## Engine default grabber is a fingernail target.
## One helper so settings, gamepad, pause, and the
## character creator all match. No autoload.
## Install: one preload line, FatSlider.apply(slider).

const HEIGHT := 56.0
const GRABBER := 44
static var _grabber_tex: ImageTexture
static var _grabber_hot_tex: ImageTexture

static func _disc(size: int, fill: Color,
		rim: Color) -> ImageTexture:
	var img := Image.create(size, size, false,
		Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c + 0.5,
				y - c + 0.5).length() / c
			if d <= 1.0:
				img.set_pixel(x, y,
					rim if d > 0.78 else fill)
	return ImageTexture.create_from_image(img)

static func apply(slider: HSlider,
		height: float = HEIGHT) -> HSlider:
	if _grabber_tex == null:
		_grabber_tex = _disc(GRABBER,
			Color(0.92, 0.85, 0.66, 1.0),
			Color(0.48, 0.35, 0.22, 1.0))
		_grabber_hot_tex = _disc(GRABBER + 8,
			Color(1.0, 0.8, 0.25, 1.0),
			Color(0.55, 0.38, 0.10, 1.0))
	slider.custom_minimum_size.y = maxf(
		slider.custom_minimum_size.y, height)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.10, 0.11, 0.15, 0.9)
	track.set_corner_radius_all(8)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	slider.add_theme_stylebox_override("slider", track)
	var area := StyleBoxFlat.new()
	area.bg_color = Color(0.55, 0.62, 0.45, 0.95)
	area.set_corner_radius_all(8)
	area.content_margin_top = 8
	area.content_margin_bottom = 8
	slider.add_theme_stylebox_override(
		"grabber_area", area)
	var hot := area.duplicate() as StyleBoxFlat
	hot.bg_color = Color(1.0, 0.8, 0.25, 1.0)
	slider.add_theme_stylebox_override(
		"grabber_area_highlight", hot)
	slider.add_theme_icon_override(
		"grabber", _grabber_tex)
	slider.add_theme_icon_override(
		"grabber_highlight", _grabber_hot_tex)
	slider.add_theme_icon_override(
		"grabber_disabled", _grabber_tex)
	return slider
