class_name FatSliderToolkit
extends RefCounted
## Fat-finger slider toolkit: every slider in the UI
## gets a thumb-sized grabber and a thick track.
## Engine default grabber is a fingernail target.
## One helper so every screen matches. Colors and
## sizes are caller config (opts) with tuned defaults.
## No singleton. Install: one preload line,
## FatSliderToolkit.apply(slider).
##
## Junk is inert, never a script error: junk opts
## values read shipped, grabber size clamps
## 8..256 (never a zero/huge image), height,
## corner and margin clamp, null sliders are
## refused untouched.
## Round 142: entry point takes Variant (typed
## args script-errored on junk and aborted the
## caller), bool is not a height, opts keys
## normalize strip/lower/StringName.
## Round 181: string/container height and opts
## numerics land, named/array/dict colors land,
## exact opts keys beat padded twins, wrapped
## slider/opts land; bool is not a number and
## junk still reads shipped.

const HEIGHT := 56.0
const GRABBER := 44
static var _grabber_tex: ImageTexture
static var _grabber_hot_tex: ImageTexture


static func _key_name(k: Variant) -> String:
	if typeof(k) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(k).strip_edges().to_lower()
	return ""


static func _has_key(d: Dictionary, key: String) -> bool:
	if d.has(key):
		return true
	for k in d:
		if _key_name(k) == key:
			return true
	return false


## Exact key first, then padded/cased twins: an exact
## key never loses to its padded twin.
static func _fetch(d: Dictionary, key: String,
		fallback: Variant = null) -> Variant:
	if d.has(key):
		return d[key]
	for k in d:
		if _key_name(k) == key:
			return d[k]
	return fallback


## String/container numerics land; bool is not a
## number, junk reads NAN.
static func _numv(v: Variant) -> float:
	if typeof(v) == TYPE_BOOL:
		return NAN
	if typeof(v) == TYPE_INT:
		return float(v)
	if typeof(v) == TYPE_FLOAT:
		return v
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return s.to_float()
		return NAN
	if v is PackedFloat64Array \
			or v is PackedFloat32Array \
			or v is PackedInt64Array \
			or v is PackedInt32Array:
		return _numv(Array(v))
	if v is Array and v.size() == 1:
		return _numv(v[0])
	if v is Dictionary:
		for key in ["value", "count", "n", "amount",
				"size", "px", "width", "height",
				"inset", "gutter", "grabber",
				"corner", "margin", "track_margin"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


static func _chan(v: float, fb: float) -> float:
	return clampf(v, 0.0, 1.0) if is_finite(v) else fb


## Color passes (junk channel reads shipped, rest
## clamp); named/hex/comma strings, channel arrays,
## r/g/b/a dicts, and wrapped shapes land; junk
## reads shipped.
static func _colorv(raw: Variant,
		fallback: Color) -> Color:
	if raw is Color:
		var c: Color = raw
		return Color(_chan(c.r, fallback.r),
			_chan(c.g, fallback.g),
			_chan(c.b, fallback.b),
			_chan(c.a, fallback.a))
	if typeof(raw) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(raw).strip_edges()
		if "," in s:
			var parts := s.trim_prefix("(") \
				.trim_suffix(")").split(",")
			if parts.size() in [3, 4]:
				return _colorv(Array(parts), fallback)
			return fallback
		return Color.from_string(s, fallback)
	if raw is PackedFloat64Array \
			or raw is PackedFloat32Array \
			or raw is PackedInt64Array \
			or raw is PackedInt32Array:
		return _colorv(Array(raw), fallback)
	if raw is Array:
		if raw.size() == 1:
			return _colorv(raw[0], fallback)
		if raw.size() in [3, 4]:
			var r := _numv(raw[0])
			var g := _numv(raw[1])
			var b := _numv(raw[2])
			var a := _numv(raw[3]) \
				if raw.size() == 4 else fallback.a
			return _colorv(Color(
				fallback.r if is_nan(r) else r,
				fallback.g if is_nan(g) else g,
				fallback.b if is_nan(b) else b,
				fallback.a if is_nan(a) else a),
				fallback)
		return fallback
	if raw is Dictionary:
		if _has_key(raw, "r") or _has_key(raw, "g") \
				or _has_key(raw, "b"):
			return _colorv([
				_fetch(raw, "r", fallback.r),
				_fetch(raw, "g", fallback.g),
				_fetch(raw, "b", fallback.b),
				_fetch(raw, "a", fallback.a)], fallback)
		for key in ["color", "value", "fill",
				"track", "grabber"]:
			if _has_key(raw, key):
				return _colorv(_fetch(raw, key),
					fallback)
		if raw.size() == 1:
			return _colorv(raw.values()[0], fallback)
	return fallback
## Opts land as a dict, a wrapped dict, an array of
## entry dicts, or under an opts/options/config key;
## keys normalize strip/lower/StringName with exact
## keys first, padded twins only fill gaps.
static func _opts(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Array:
		for entry in raw:
			var sub_opts := _opts(entry)
			for key in sub_opts:
				if key not in out:
					out[key] = sub_opts[key]
		return out
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for exact_pass in [true, false]:
		for k in raw:
			if typeof(k) not in [TYPE_STRING,
					TYPE_STRING_NAME]:
				continue
			var key := String(k).strip_edges().to_lower()
			var is_exact := String(k) == key
			if key == "" or is_exact != exact_pass:
				continue
			if key not in out:
				out[key] = raw[k]
	for wrapper in ["opts", "options", "config"]:
		if wrapper in out:
			var inner := _opts(out[wrapper])
			out.erase(wrapper)
			for key in inner:
				if key not in out:
					out[key] = inner[key]
	return out


## A node lands bare, single-wrapped, or keyed.
static func _unwrap(v: Variant, keys: Array,
		depth: int = 0) -> Variant:
	if depth > 4:
		return null
	if v is Array and v.size() == 1:
		return _unwrap(v[0], keys, depth + 1)
	if v is Dictionary:
		for key in keys:
			if _has_key(v, key):
				return _unwrap(_fetch(v, key),
					keys, depth + 1)
		if v.size() == 1:
			return _unwrap(v.values()[0],
				keys, depth + 1)
	return v
static func _num(opts: Dictionary, key: String,
		fallback: float, lo: float, hi: float) -> float:
	var value := _numv(opts.get(key, fallback))
	return clampf(value, lo, hi) if is_finite(value) \
		else fallback


static func _color(opts: Dictionary, key: String,
		fallback: Color) -> Color:
	return _colorv(opts.get(key, fallback), fallback)
static func _disc(size: int, fill: Color,
		rim: Color) -> ImageTexture:
	size = clampi(size, 8, 256)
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


## Style a slider fat. opts keys (all optional):
## grabber (px), fill, rim, hot_fill, hot_rim,
## track, area, area_hot (Colors), corner (px),
## track_margin (px). Default colors reuse cached
## grabber textures; custom colors build fresh ones.
static func apply(slider: Variant,
		height: Variant = HEIGHT,
		opts: Variant = {}) -> HSlider:
	slider = _unwrap(slider,
		["slider", "node", "control", "value"])
	if not is_instance_valid(slider) \
			or not slider is HSlider:
		return null
	opts = _opts(opts)
	var grabber := int(_num(opts, "grabber",
		float(GRABBER), 8.0, 256.0))
	var fill := _color(opts, "fill",
		Color(0.92, 0.85, 0.66, 1.0))
	var rim := _color(opts, "rim",
		Color(0.48, 0.35, 0.22, 1.0))
	var hot_fill := _color(opts, "hot_fill",
		Color(1.0, 0.8, 0.25, 1.0))
	var hot_rim := _color(opts, "hot_rim",
		Color(0.55, 0.38, 0.10, 1.0))
	var tex: ImageTexture
	var hot_tex: ImageTexture
	if opts.is_empty():
		if _grabber_tex == null:
			_grabber_tex = _disc(GRABBER,
				Color(0.92, 0.85, 0.66, 1.0),
				Color(0.48, 0.35, 0.22, 1.0))
			_grabber_hot_tex = _disc(GRABBER + 8,
				Color(1.0, 0.8, 0.25, 1.0),
				Color(0.55, 0.38, 0.10, 1.0))
		tex = _grabber_tex
		hot_tex = _grabber_hot_tex
	else:
		tex = _disc(grabber, fill, rim)
		hot_tex = _disc(grabber + 8, hot_fill, hot_rim)
	var height_raw := _numv(height)
	var clean_height := clampf(height_raw, 0.0, 512.0) \
		if is_finite(height_raw) else HEIGHT
	slider.custom_minimum_size.y = maxf(
		slider.custom_minimum_size.y, clean_height)
	var corner := int(_num(opts, "corner", 8.0, 0.0, 128.0))
	var margin := _num(opts, "track_margin", 8.0, 0.0, 128.0)
	var track := StyleBoxFlat.new()
	track.bg_color = _color(opts, "track",
		Color(0.10, 0.11, 0.15, 0.9))
	track.set_corner_radius_all(corner)
	track.content_margin_top = margin
	track.content_margin_bottom = margin
	slider.add_theme_stylebox_override("slider", track)
	var area := StyleBoxFlat.new()
	area.bg_color = _color(opts, "area",
		Color(0.55, 0.62, 0.45, 0.95))
	area.set_corner_radius_all(corner)
	area.content_margin_top = margin
	area.content_margin_bottom = margin
	slider.add_theme_stylebox_override(
		"grabber_area", area)
	var hot := area.duplicate() as StyleBoxFlat
	hot.bg_color = _color(opts, "area_hot",
		Color(1.0, 0.8, 0.25, 1.0))
	slider.add_theme_stylebox_override(
		"grabber_area_highlight", hot)
	slider.add_theme_icon_override("grabber", tex)
	slider.add_theme_icon_override(
		"grabber_highlight", hot_tex)
	slider.add_theme_icon_override(
		"grabber_disabled", tex)
	return slider
