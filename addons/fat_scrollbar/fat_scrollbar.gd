class_name FatScrollbarToolkit
extends RefCounted
## Fat-finger scrollbar toolkit: every settings scroll
## gets a thumb-sized bar. Engine default is a thin
## fingernail target a thumb cannot reliably grab.
## One helper so every screen matches: 48px wide,
## bright grabber, dark track, pressed state distinct.
## Width and colors are caller config (opts) with
## tuned defaults. No singleton. Install: one preload
## line, FatScrollbarToolkit.apply(scroll).
##
## Junk is inert, never a script error: junk width
## reads shipped and clamps, junk colors/corner/
## margin read shipped or clamp, gutter clamps,
## wrap refuses already-parented content unmoved.
## Round 142: entry points take Variant (typed
## args script-errored on junk and aborted the
## caller), bool is not width or gutter, opts
## keys normalize strip/lower/StringName.
## Round 181: string/container width, gutter, and
## opts numerics land, named/array/dict colors
## land, exact opts keys beat padded twins,
## wrapped scroll/content/opts land; bool is not
## a number and junk still reads shipped.

const WIDTH := 48.0
const GUTTER := 56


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
	return fb if is_nan(v) else clampf(v, 0.0, 1.0)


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
static func _clean_width(raw: Variant) -> float:
	var width := _numv(raw)
	if not is_finite(width) or width <= 0.0:
		return WIDTH
	return clampf(width, 8.0, 256.0)


static func _clean_color(raw: Variant,
		fallback: Color) -> Color:
	return _colorv(raw, fallback)


static func _clean_opt(raw: Variant, fallback: float,
		hi: float) -> float:
	var value := _numv(raw)
	return fallback if is_nan(value) \
		else clampf(value, 0.0, hi)
## Style a scroll container's vertical bar fat and
## return the bar. opts keys (all optional): track,
## grabber, grabber_highlight, grabber_pressed
## (Colors), corner (px), margin (px).
static func apply(scroll: Variant,
		width: Variant = WIDTH,
		opts: Variant = {}) -> VScrollBar:
	scroll = _unwrap(scroll,
		["scroll", "container", "node", "value"])
	if not is_instance_valid(scroll) \
			or not scroll is ScrollContainer:
		return null
	opts = _opts(opts)
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = _clean_width(width)
	bar.add_theme_stylebox_override("scroll", _style(
		opts.get("track", Color(0.10, 0.11, 0.15, 0.9)),
		Color(0.10, 0.11, 0.15, 0.9), opts))
	bar.add_theme_stylebox_override("grabber", _style(
		opts.get("grabber",
			Color(0.55, 0.62, 0.75, 0.95)),
		Color(0.55, 0.62, 0.75, 0.95), opts))
	bar.add_theme_stylebox_override(
		"grabber_highlight", _style(
		opts.get("grabber_highlight",
			Color(0.75, 0.82, 0.95, 1.0)),
		Color(0.75, 0.82, 0.95, 1.0), opts))
	bar.add_theme_stylebox_override(
		"grabber_pressed", _style(
		opts.get("grabber_pressed",
			Color(1.0, 0.8, 0.25, 1.0)),
		Color(1.0, 0.8, 0.25, 1.0), opts))
	return bar


## Fat bar + always shown + reserved gutter inside the
## scroll, so rows never run under the bar or reflow
## mid-tap when content grows. Content must not be
## parented yet; wrap owns adding it. Returns false
## on null input, true once wrapped.
static func wrap(scroll: Variant,
		content: Variant,
		gutter: Variant = GUTTER) -> bool:
	scroll = _unwrap(scroll,
		["scroll", "container", "node", "value"])
	content = _unwrap(content,
		["content", "rows", "node", "control", "value"])
	if not is_instance_valid(scroll) \
			or not scroll is ScrollContainer \
			or not is_instance_valid(content) \
			or not content is Control \
			or content.get_parent() != null \
			or content.is_ancestor_of(scroll):
		return false
	var gutter_raw := _numv(gutter)
	gutter = clampi(int(gutter_raw), 0, 256) \
		if is_finite(gutter_raw) else GUTTER
	scroll.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = \
		ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	apply(scroll)
	content.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_theme_constant_override(
		"margin_right", gutter)
	margin.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	margin.add_child(content)
	scroll.add_child(margin)
	return true


static func _style(color: Variant, fallback: Color,
		opts: Dictionary) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = _clean_color(color, fallback)
	style.set_corner_radius_all(
		int(_clean_opt(opts.get("corner", 12), 12.0, 64.0)))
	var m := _clean_opt(opts.get("margin", 6), 6.0, 64.0)
	style.content_margin_left = m
	style.content_margin_right = m
	style.content_margin_top = m
	style.content_margin_bottom = m
	return style
