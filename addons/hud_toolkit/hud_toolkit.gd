class_name HudToolkit
extends RefCounted
## HUD toolkit: modular HUD/hotbar, caller-applies.
## Read-only state view plus hooks out: this owns HUD
## construction (status label, two currency wallet
## panels, unit frame with HP/shield-overlay/XP/level
## badge, buff chips), the live visibility gate, and
## hotbar construction/wiring. The game owns match
## state and passes a plain state dict to update();
## consumable/slot outcomes leave as hook calls.
## Currency icons and minimap arrive as nodes so the
## addon never reaches into game code. One declared
## dependency: addons/ui/hotbar.gd for build_hotbar.
##
## Portrait path template (empty = no portrait load;
## caller sets a %s template), default title, unit
## scale, palette, currency colors and buff style
## are caller vars with shipped defaults. Null
## layer/icons/minimap and junk node/state values
## answer safe values instead of crashing.
## Round 147: entry points and caller vars take
## Variant (junk typed args aborted the caller,
## bool scale/font read 1), padded/StringName
## state and node keys land first-wins, junk
## colors/title/template read shipped, junk text
## paints blank, PackedStringArray buffs land,
## portrait template replaces literally, wrong-
## arity hotbar hooks never connect, freed nodes
## read missing. Buff junk still stringifies.
## Round 186: string/container scale, font, and
## state numerics land; padded/cased keys land
## exact-first; wrapped layer, icons, nodes,
## state, hotbar, and hooks, color shapes, and
## wrapped title/template/texts and buff entries
## land. Bool is not a number, explicit-bool live
## flags only, lone string buffs stay junk.
## Install: one preload line; delete to uninstall.

var portrait_path_template: Variant = ""
var default_title: Variant = ""
var unit_scale: Variant = 0.7
var plate_bg: Variant = Color(0.05, 0.04, 0.08, 0.88)
var plate_border: Variant = Color(0.85, 0.65, 0.25, 0.95)
var title_color: Variant = Color(1.0, 0.85, 0.45)
var hp_color: Variant = Color(0.82, 0.14, 0.18)
var shield_color: Variant = Color(0.30, 0.80, 1.0, 0.55)
var xp_color: Variant = Color(0.72, 0.38, 1.0)
var level_color: Variant = Color(0.72, 0.35, 1.0)
var currency_a_border: Variant = Color(0.85, 0.65, 0.25, 0.95)
var currency_a_color: Variant = Color(0.85, 0.6, 1.0)
var currency_b_border: Variant = Color(0.45, 0.85, 1.0, 0.95)
var currency_b_color: Variant = Color(0.65, 0.9, 1.0)
var buff_color: Variant = Color(1.0, 0.9, 0.6)
var buff_font_size: Variant = 20

## Player unit frame: level circle a
## touch smaller at 50px, XP bar centered on the circle.
## The shared center sits midway between the HP bar bottom
## (y98) and panel bottom border (y156).
const PLAYER_LEVEL_BADGE_SIZE := 50.0
const PLAYER_LEVEL_BADGE_CENTER := Vector2(296.0, 127.0)
const PLAYER_XP_SEGMENT_MAX := 143.0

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
		return v if is_finite(v) else NAN
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			var f := s.to_float()
			return f if is_finite(f) else NAN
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
				"qty"]:
			if _has_key(v, key):
				return _numv(_fetch(v, key))
	return NAN


## Text lands bare, single-wrapped, or keyed; junk,
## numbers, and bool read empty.
static func _textv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		return String(v).strip_edges()
	if v is PackedStringArray and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _textv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "name", "id", "title",
				"text", "label", "path", "bus", "key",
				"category", "currency", "mode"]:
			if _has_key(v, key):
				return _textv(_fetch(v, key),
					depth + 1)
	return ""


## Painted text keeps its spacing; numbers paint,
## bool and junk containers never do.
static func _paintv(v: Variant, depth: int = 0) -> String:
	if depth > 4:
		return ""
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var s := String(v)
		return s if s.strip_edges() != "" else ""
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		var n := _numv(v)
		return str(v) if not is_nan(n) else ""
	if v is PackedStringArray and v.size() == 1:
		return _paintv(v[0], depth + 1)
	if v is Array and v.size() == 1:
		return _paintv(v[0], depth + 1)
	if v is Dictionary:
		for key in ["value", "text", "name", "title",
				"description", "label", "reason"]:
			if _has_key(v, key):
				return _paintv(_fetch(v, key),
					depth + 1)
	return ""


## A value lands bare, single-wrapped, or keyed.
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
	return v


## A list lands bare, wrapped, keyed, or as one
## entry. A lone string is junk and reads empty.
static func _listv(v: Variant, depth: int = 0) -> Array:
	if depth > 4:
		return []
	if v is PackedStringArray:
		return Array(v)
	if v is Array:
		if v.size() == 1 and v[0] is Array:
			return _listv(v[0], depth + 1)
		return v
	if v is Dictionary:
		for key in ["items", "catalog", "rows",
				"list", "entries", "value"]:
			if _has_key(v, key):
				var inner: Variant = _fetch(v, key)
				if inner is Array \
						or inner is Dictionary \
						or inner is PackedStringArray:
					return _listv(inner, depth + 1)
		return [v]
	return []


## Table keys normalize strip/case, exact key first:
## a padded or cased twin never beats the exact key.
## Wrapped, keyed, and array-entry tables land.
static func _row(v: Variant, depth: int = 0) -> Dictionary:
	if depth > 4:
		return {}
	if v is Array:
		if v.size() == 1 and (v[0] is Dictionary
				or v[0] is Array):
			return _row(v[0], depth + 1)
		var out := {}
		for entry in v:
			if entry is Array and entry.size() >= 2:
				var k := _key_name(entry[0])
				if k != "" and (not out.has(k)
						or entry[0] == k):
					out[k] = entry[1]
			elif entry is Dictionary:
				var part := _row(entry, depth + 1)
				for k in part:
					if not out.has(k):
						out[k] = part[k]
		return out
	if v is Dictionary:
		if v.size() == 1:
			for key in ["config", "state", "nodes",
					"palette", "item", "row",
					"value", "data"]:
				if _has_key(v, key):
					var inner: Variant = _fetch(v, key)
					if inner is Dictionary:
						return _row(inner, depth + 1)
		var out := {}
		for k in v:
			var norm := _key_name(k)
			if norm == "":
				continue
			if typeof(k) == TYPE_STRING and k == norm:
				out[norm] = v[k]
			elif not out.has(norm):
				out[norm] = v[k]
		return out
	return {}


static func _channel(v: Variant, fallback: float) -> float:
	var n := _numv(v)
	return fallback if is_nan(n) else clampf(n, 0.0, 1.0)


## Color shapes land: Color, array, dict channels,
## name, hex, comma, wrapped; junk reads fallback.
static func _colorv(v: Variant,
		fallback: Color) -> Color:
	if typeof(v) == TYPE_COLOR:
		return Color(_channel(v.r, fallback.r),
			_channel(v.g, fallback.g),
			_channel(v.b, fallback.b),
			_channel(v.a, fallback.a))
	if v is Array and v.size() == 1:
		return _colorv(v[0], fallback)
	if v is Array and v.size() >= 3:
		return Color(_channel(v[0], fallback.r),
			_channel(v[1], fallback.g),
			_channel(v[2], fallback.b),
			_channel(v[3], fallback.a)
				if v.size() > 3 else fallback.a)
	if v is Dictionary:
		for key in ["color", "value"]:
			if _has_key(v, key):
				return _colorv(_fetch(v, key), fallback)
		return Color(
			_channel(_fetch(v, "r", _fetch(v, "red")),
				fallback.r),
			_channel(_fetch(v, "g", _fetch(v, "green")),
				fallback.g),
			_channel(_fetch(v, "b", _fetch(v, "blue")),
				fallback.b),
			_channel(_fetch(v, "a", _fetch(v, "alpha")),
				fallback.a))
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).split(",", false)
		if parts.size() >= 3:
			return _colorv(Array(parts), fallback)
		return Color.from_string(
			String(v).strip_edges(), fallback)
	return fallback


static func _color_shape(v: Variant,
		depth: int = 0) -> bool:
	if depth > 4:
		return false
	if typeof(v) == TYPE_COLOR:
		return true
	if v is Array and v.size() == 1:
		return _color_shape(v[0], depth + 1)
	if v is Array and v.size() >= 3:
		for i in mini(v.size(), 4):
			if not is_nan(_numv(v[i])):
				return true
		return false
	if v is Dictionary:
		for key in ["color", "value"]:
			if _has_key(v, key):
				return _color_shape(_fetch(v, key),
					depth + 1)
		for key in ["r", "red", "g", "green",
				"b", "blue"]:
			if _has_key(v, key) \
					and not is_nan(_numv(_fetch(v, key))):
				return true
		return false
	if typeof(v) in [TYPE_STRING, TYPE_STRING_NAME]:
		var parts := String(v).split(",", false)
		if parts.size() >= 3:
			for part in parts:
				if not is_nan(_numv(part)):
					return true
			return false
		return Color.from_string(
			String(v).strip_edges(),
			Color(0, 0, 0, -1)).a >= 0.0
	return false


static func _color_or_null(v: Variant) -> Variant:
	if not _color_shape(v):
		return null
	return _colorv(v, Color(0, 0, 0, 1))
func _num(value: Variant, fallback: float = 0.0) -> float:
	var n := _numv(value)
	return fallback if is_nan(n) else n


func _int(value: Variant, fallback: int = 0) -> int:
	var n := _numv(value)
	if is_nan(n):
		return fallback
	return int(clampf(n, -1000000000.0, 1000000000.0))


func _flag(value: Variant) -> bool:
	return value is bool and value


## A name is text only: numbers and bool never name
## a class, a key, or a template.
static func _text(v: Variant) -> String:
	return _textv(v)


static func _paint(v: Variant) -> String:
	return _paintv(v)


static func _shipped_color(key: String) -> Color:
	match key:
		"plate_bg": return Color(0.05, 0.04, 0.08, 0.88)
		"plate_border": return Color(0.85, 0.65, 0.25, 0.95)
		"title_color": return Color(1.0, 0.85, 0.45)
		"hp_color": return Color(0.82, 0.14, 0.18)
		"shield_color": return Color(0.30, 0.80, 1.0, 0.55)
		"xp_color": return Color(0.72, 0.38, 1.0)
		"level_color": return Color(0.72, 0.35, 1.0)
		"currency_a_border":
			return Color(0.85, 0.65, 0.25, 0.95)
		"currency_a_color": return Color(0.85, 0.6, 1.0)
		"currency_b_border":
			return Color(0.45, 0.85, 1.0, 0.95)
		"currency_b_color": return Color(0.65, 0.9, 1.0)
		"buff_color": return Color(1.0, 0.9, 0.6)
	return Color.WHITE


static func _paint_color(v: Variant, key: String) -> Color:
	return _colorv(v, _shipped_color(key))
func _scale() -> float:
	return clampf(_num(unit_scale, 0.7), 0.1, 2.0)


func _buff_font() -> int:
	return clampi(_int(buff_font_size, 20), 1, 256)


## `as` on a junk non-object is a script error, so
## node lookups type-check with `is` instead. Freed
## nodes read missing; padded keys land.
func _node(nodes: Variant, key: Variant) -> Variant:
	var found: Variant = _row(nodes).get(
		_text(key).to_lower())
	return _unwrap(found, ["node", "value"])


func _label(nodes: Variant, key: Variant) -> Label:
	var v: Variant = _node(nodes, key)
	return v if typeof(v) == TYPE_OBJECT and is_instance_valid(v) and v is Label else null


func _box(nodes: Variant, key: Variant) -> HBoxContainer:
	var v: Variant = _node(nodes, key)
	return v if typeof(v) == TYPE_OBJECT \
		and is_instance_valid(v) and v is HBoxContainer else null


func _bar(nodes: Variant, key: Variant) -> ProgressBar:
	var v: Variant = _node(nodes, key)
	return v if typeof(v) == TYPE_OBJECT \
		and is_instance_valid(v) and v is ProgressBar else null


func _panel(nodes: Variant, key: Variant) -> Panel:
	var v: Variant = _node(nodes, key)
	return v if typeof(v) == TYPE_OBJECT and is_instance_valid(v) and v is Panel else null


func _rect(nodes: Variant, key: Variant) -> ColorRect:
	var v: Variant = _node(nodes, key)
	return v if typeof(v) == TYPE_OBJECT \
		and is_instance_valid(v) and v is ColorRect else null


func _texrect(nodes: Variant, key: Variant) -> TextureRect:
	var v: Variant = _node(nodes, key)
	return v if typeof(v) == TYPE_OBJECT \
		and is_instance_valid(v) and v is TextureRect else null
## One fancy wallet panel: same plate language as the
## hero portrait unit frame (dark, gold-rimmed, shadow).
func _wallet_panel(panel_name: Variant,
		border: Variant) -> PanelContainer:
	var panel := PanelContainer.new()
	var clean_name := _text(panel_name)
	panel.name = clean_name if clean_name != "" else "wallet"
	border = _paint_color(border, "plate_border")
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = _paint_color(plate_bg, "plate_bg")
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(6)
	style.shadow_color = Color(0, 0, 0, 0.65)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func build(layer: Variant, icon_a: Variant,
		minimap: Variant,
		icon_b: Variant = null) -> Dictionary:
	layer = _unwrap(layer, ["layer", "node", "value"])
	icon_a = _unwrap(icon_a, ["icon", "node", "value"])
	icon_b = _unwrap(icon_b, ["icon", "node", "value"])
	minimap = _unwrap(minimap,
		["minimap", "node", "value"])
	if typeof(layer) != TYPE_OBJECT \
			or not is_instance_valid(layer) or not (layer is CanvasLayer):
		return {}
	var use_icon_a: Variant = icon_a if typeof(icon_a) == TYPE_OBJECT \
		and is_instance_valid(icon_a) and icon_a is Node \
		and icon_a.get_parent() == null else null
	var use_icon_b: Variant = icon_b if typeof(icon_b) == TYPE_OBJECT \
		and is_instance_valid(icon_b) and icon_b is Node \
		and icon_b.get_parent() == null else null
	var use_minimap: Variant = minimap \
		if typeof(minimap) == TYPE_OBJECT \
		and is_instance_valid(minimap) and minimap is Control \
		and minimap.get_parent() == null else null
	var hud := Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(hud)
	# Two currencies, each its own fancy panel: separated,
	# unit-frame language, dark plate + rim + shadow, icon
	# medallion left, count right. Top right, left of
	# minimap, clear of pause. Never text glyphs.
	var wallet_box := HBoxContainer.new()
	wallet_box.name = "wallet_box"
	wallet_box.anchor_left = 1.0
	wallet_box.anchor_right = 1.0
	wallet_box.offset_left = -430
	wallet_box.offset_right = -178
	wallet_box.offset_top = 14
	wallet_box.offset_bottom = 64
	wallet_box.add_theme_constant_override("separation", 8)
	layer.add_child(wallet_box)
	var wallet_a_panel := _wallet_panel("wallet_a_panel",
		_paint_color(currency_a_border, "currency_a_border"))
	wallet_box.add_child(wallet_a_panel)
	var wallet_a_row := HBoxContainer.new()
	wallet_a_row.add_theme_constant_override("separation", 2)
	wallet_a_panel.add_child(wallet_a_row)
	if use_icon_a != null:
		wallet_a_row.add_child(use_icon_a)
	var currency_a_hud := Label.new()
	currency_a_hud.name = "currency_a_hud"
	currency_a_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	currency_a_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	currency_a_hud.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	currency_a_hud.add_theme_font_size_override("font_size", 26)
	currency_a_hud.add_theme_color_override("font_color", _paint_color(currency_a_color, "currency_a_color"))
	currency_a_hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	currency_a_hud.add_theme_constant_override("shadow_offset_x", 2)
	currency_a_hud.add_theme_constant_override("shadow_offset_y", 2)
	wallet_a_row.add_child(currency_a_hud)
	var wallet_b_panel := _wallet_panel("wallet_b_panel",
		_paint_color(currency_b_border, "currency_b_border"))
	wallet_box.add_child(wallet_b_panel)
	var wallet_b_row := HBoxContainer.new()
	wallet_b_row.add_theme_constant_override("separation", 2)
	wallet_b_panel.add_child(wallet_b_row)
	if use_icon_b != null:
		wallet_b_row.add_child(use_icon_b)
	var currency_b_hud := Label.new()
	currency_b_hud.name = "currency_b_hud"
	currency_b_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	currency_b_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	currency_b_hud.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	currency_b_hud.add_theme_font_size_override("font_size", 26)
	currency_b_hud.add_theme_color_override("font_color",
		_paint_color(currency_b_color, "currency_b_color"))
	currency_b_hud.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.9))
	currency_b_hud.add_theme_constant_override("shadow_offset_x", 2)
	currency_b_hud.add_theme_constant_override("shadow_offset_y", 2)
	wallet_b_row.add_child(currency_b_hud)
	var buff_box := HBoxContainer.new()
	buff_box.name = "buff_box"
	buff_box.anchor_left = 1.0
	buff_box.anchor_right = 1.0
	buff_box.offset_left = -430
	buff_box.offset_right = -178
	buff_box.offset_top = 68
	buff_box.offset_bottom = 104
	buff_box.alignment = BoxContainer.ALIGNMENT_END
	buff_box.add_theme_constant_override("separation", 6)
	layer.add_child(buff_box)
	if use_minimap != null:
		layer.add_child(use_minimap)
	# Unit frame: ornate backing plate, big ringed portrait,
	# HP extending right, XP sliver center-out, level badge centered.
	var unit_nodes: Array = []
	# Whole panel scaled by unit_scale (shipped 0.7).
	# Pivot at plate corner keeps top-left anchored; authored
	# coordinates/proportions unchanged inside.
	var unit_root := Control.new()
	unit_root.name = "unit_frame_root"
	unit_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.pivot_offset = Vector2(8, 38)
	var scale_factor := _scale()
	unit_root.scale = Vector2(scale_factor, scale_factor)
	layer.add_child(unit_root)
	var plate := Panel.new()
	plate.name = "unit_frame_plate"
	plate.position = Vector2(8, 38)
	plate.size = Vector2(472, 118)
	var plate_style := StyleBoxFlat.new()
	plate_style.bg_color = _paint_color(plate_bg, "plate_bg")
	plate_style.border_color = _paint_color(plate_border, "plate_border")
	plate_style.set_border_width_all(3)
	plate_style.set_corner_radius_all(18)
	plate_style.shadow_color = Color(0, 0, 0, 0.65)
	plate_style.shadow_size = 8
	plate_style.shadow_offset = Vector2(0, 3)
	plate.add_theme_stylebox_override("panel", plate_style)
	unit_root.add_child(plate)
	unit_nodes.append(plate)
	var portrait_frame := Panel.new()
	portrait_frame.name = "portrait_frame"
	portrait_frame.position = Vector2(16, 46)
	portrait_frame.size = Vector2(102, 102)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.08, 0.06, 0.03, 0.98)
	frame_style.border_color = Color(0.95, 0.75, 0.3)
	frame_style.set_border_width_all(6)
	frame_style.set_corner_radius_all(51)
	frame_style.shadow_color = Color(0, 0, 0, 0.7)
	frame_style.shadow_size = 6
	portrait_frame.add_theme_stylebox_override("panel", frame_style)
	unit_root.add_child(portrait_frame)
	unit_nodes.append(portrait_frame)
	var portrait := TextureRect.new()
	portrait.name = "ClassPortrait"
	portrait.position = Vector2(23, 53)
	portrait.size = Vector2(88, 88)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	unit_root.add_child(portrait)
	unit_nodes.append(portrait)
	var inner_ring := Panel.new()
	inner_ring.name = "portrait_inner_ring"
	inner_ring.position = Vector2(21, 51)
	inner_ring.size = Vector2(92, 92)
	inner_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0, 0, 0, 0)
	ring_style.border_color = Color(1.0, 0.85, 0.45, 0.9)
	ring_style.set_border_width_all(2)
	ring_style.set_corner_radius_all(46)
	inner_ring.add_theme_stylebox_override("panel", ring_style)
	unit_root.add_child(inner_ring)
	unit_nodes.append(inner_ring)
	for rivet_pos in [Vector2(61, 42), Vector2(61, 144), Vector2(12, 93), Vector2(110, 93)]:
		var rivet := Panel.new()
		rivet.position = rivet_pos
		rivet.size = Vector2(12, 12)
		rivet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rivet_style := StyleBoxFlat.new()
		rivet_style.bg_color = Color(0.95, 0.75, 0.3)
		rivet_style.border_color = Color(0.35, 0.22, 0.05)
		rivet_style.set_border_width_all(2)
		rivet_style.set_corner_radius_all(6)
		rivet.add_theme_stylebox_override("panel", rivet_style)
		unit_root.add_child(rivet)
		unit_nodes.append(rivet)
	var class_label := Label.new()
	class_label.name = "unit_frame_class"
	class_label.position = Vector2(130, 42)
	class_label.size = Vector2(330, 24)
	class_label.add_theme_font_size_override("font_size", 20)
	class_label.add_theme_color_override("font_color", _paint_color(title_color, "title_color"))
	class_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	class_label.add_theme_constant_override("shadow_offset_x", 2)
	class_label.add_theme_constant_override("shadow_offset_y", 2)
	class_label.text = _paint(default_title)
	unit_root.add_child(class_label)
	unit_nodes.append(class_label)
	var hp_bar := ProgressBar.new()
	hp_bar.position = Vector2(128, 66)
	hp_bar.size = Vector2(336, 32)
	hp_bar.min_value = 0
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = _paint_color(hp_color, "hp_color")
	hp_fill.border_color = Color(1.0, 0.45, 0.4, 0.55)
	hp_fill.set_border_width_all(1)
	hp_fill.set_corner_radius_all(7)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.07, 0.03, 0.05, 0.95)
	hp_bg.border_color = Color(0.85, 0.65, 0.25)
	hp_bg.set_border_width_all(2)
	hp_bg.set_corner_radius_all(7)
	hp_bar.add_theme_stylebox_override("background", hp_bg)
	unit_root.add_child(hp_bar)
	# Shield overlay: every shield on the player grows
	# from the
	# right edge of the HP bar toward the left, icy cyan
	# over the red, bright leading edge. Width is bubble /
	# max HP; the no-cap flash clamps full and brightens.
	var shield_overlay := Panel.new()
	shield_overlay.name = "shield_overlay"
	shield_overlay.position = Vector2(462, 68)
	shield_overlay.size = Vector2(0, 28)
	shield_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_overlay.visible = false
	var shield_style := StyleBoxFlat.new()
	shield_style.bg_color = _paint_color(shield_color, "shield_color")
	shield_style.border_color = Color(0.75, 0.97, 1.0, 0.95)
	shield_style.set_border_width_all(2)
	shield_style.set_corner_radius_all(6)
	shield_style.shadow_color = Color(0.30, 0.80, 1.0, 0.55)
	shield_style.shadow_size = 5
	shield_overlay.add_theme_stylebox_override("panel", shield_style)
	unit_root.add_child(shield_overlay)
	var shield_gloss := ColorRect.new()
	shield_gloss.name = "shield_overlay_gloss"
	shield_gloss.color = Color(1, 1, 1, 0.35)
	shield_gloss.position = Vector2(462, 70)
	shield_gloss.size = Vector2(0, 9)
	shield_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_gloss.visible = false
	unit_root.add_child(shield_gloss)
	var hp_gloss := ColorRect.new()
	hp_gloss.name = "hp_gloss"
	hp_gloss.color = Color(1, 1, 1, 0.16)
	hp_gloss.position = Vector2(131, 68)
	hp_gloss.size = Vector2(330, 11)
	hp_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(hp_gloss)
	unit_nodes.append(hp_gloss)
	var hp_label := Label.new()
	hp_label.name = "hp_label"
	hp_label.position = Vector2(128, 68)
	hp_label.size = Vector2(336, 28)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 19)
	hp_label.add_theme_color_override("font_color", Color.WHITE)
	hp_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	hp_label.add_theme_constant_override("shadow_offset_x", 2)
	hp_label.add_theme_constant_override("shadow_offset_y", 2)
	hp_label.text = "100 / 100"
	unit_root.add_child(hp_label)
	unit_nodes.append(hp_label)
	var xp_bar := ProgressBar.new()
	xp_bar.position = Vector2(128, PLAYER_LEVEL_BADGE_CENTER.y - 5.0)
	xp_bar.size = Vector2(336, 10)
	xp_bar.min_value = 0
	xp_bar.max_value = 20
	xp_bar.value = 0
	xp_bar.show_percentage = false
	# Theme font otherwise forces a 27px minimum height and
	# pulls this hidden bar off the badge center.
	xp_bar.add_theme_font_size_override("font_size", 1)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color(0, 0, 0, 0)
	xp_fill.set_corner_radius_all(5)
	xp_fill.set_content_margin_all(0)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.06, 0.04, 0.12, 0.95)
	xp_bg.border_color = Color(0.85, 0.65, 0.25, 0.9)
	xp_bg.set_border_width_all(1)
	xp_bg.set_corner_radius_all(5)
	xp_bg.set_content_margin_all(0)
	xp_bar.custom_minimum_size = Vector2(336, 10)
	xp_bar.size = Vector2(336, 10)
	xp_bar.add_theme_stylebox_override("background", xp_bg)
	xp_bar.modulate = Color(1, 1, 1, 0)
	unit_root.add_child(xp_bar)
	xp_bar.size = Vector2(336, 10)
	var xp_track := Panel.new()
	xp_track.name = "xp_track"
	xp_track.position = Vector2(128, PLAYER_LEVEL_BADGE_CENTER.y - 5.0)
	xp_track.size = Vector2(336, 10)
	xp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color(0.06, 0.04, 0.12, 0.95)
	track_style.border_color = Color(0.85, 0.65, 0.25, 0.9)
	track_style.set_border_width_all(1)
	track_style.set_corner_radius_all(5)
	track_style.set_content_margin_all(0)
	xp_track.add_theme_stylebox_override("panel", track_style)
	unit_root.add_child(xp_track)
	unit_nodes.append(xp_track)
	var xp_center_fill := ColorRect.new()
	xp_center_fill.name = "xp_center_fill"
	xp_center_fill.color = _paint_color(xp_color, "xp_color")
	xp_center_fill.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x - PLAYER_LEVEL_BADGE_SIZE * 0.5, PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
	xp_center_fill.size = Vector2(0, 8)
	xp_center_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Fill segments flank the level badge: a center segment
	# hid behind the badge and early XP read zero while
	# collecting.
	unit_root.add_child(xp_center_fill)
	unit_nodes.append(xp_center_fill)
	# Right twin: fill is two segments flanking the badge,
	# growing outward from it. One center segment hid behind
	# the badge; over the badge it buried the purple number.
	var xp_fill_r := ColorRect.new()
	xp_fill_r.name = "xp_center_fill_r"
	xp_fill_r.color = _paint_color(xp_color, "xp_color")
	xp_fill_r.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x + PLAYER_LEVEL_BADGE_SIZE * 0.5, PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
	xp_fill_r.size = Vector2(0, 8)
	xp_fill_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(xp_fill_r)
	unit_nodes.append(xp_fill_r)
	var xp_tick := ColorRect.new()
	xp_tick.name = "xp_center_tick"
	xp_tick.color = Color(1.0, 0.9, 0.55)
	xp_tick.position = Vector2(PLAYER_LEVEL_BADGE_CENTER.x - 1.0, PLAYER_LEVEL_BADGE_CENTER.y - 7.0)
	xp_tick.size = Vector2(2, 14)
	xp_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unit_root.add_child(xp_tick)
	unit_nodes.append(xp_tick)
	# Gold circle: 50px, centered on
	# the XP bar at (296, 127), with equal 4px clearance to
	# the HP bar bottom and the panel bottom border.
	var level_badge := Panel.new()
	level_badge.name = "level_badge"
	level_badge.position = PLAYER_LEVEL_BADGE_CENTER - Vector2.ONE * PLAYER_LEVEL_BADGE_SIZE * 0.5
	level_badge.size = Vector2.ONE * PLAYER_LEVEL_BADGE_SIZE
	level_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.07, 0.05, 0.12, 0.98)
	badge_style.border_color = Color(0.95, 0.75, 0.3)
	badge_style.set_border_width_all(4)
	badge_style.set_corner_radius_all(int(PLAYER_LEVEL_BADGE_SIZE * 0.5))
	badge_style.shadow_color = Color(0, 0, 0, 0.65)
	badge_style.shadow_size = 4
	level_badge.add_theme_stylebox_override("panel", badge_style)
	unit_root.add_child(level_badge)
	unit_nodes.append(level_badge)
	var xp_level_label := Label.new()
	xp_level_label.name = "xp_level_label"
	xp_level_label.position = level_badge.position
	xp_level_label.size = level_badge.size
	xp_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_level_label.add_theme_font_size_override("font_size", 26)
	xp_level_label.add_theme_color_override("font_color", _paint_color(level_color, "level_color"))
	xp_level_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	xp_level_label.text = "1"
	unit_root.add_child(xp_level_label)
	unit_nodes.append(xp_level_label)
	var dash_bar := ProgressBar.new()
	dash_bar.position = Vector2(16, 194)
	dash_bar.size = Vector2(160, 14)
	dash_bar.min_value = 0
	dash_bar.max_value = 1
	dash_bar.value = 1
	dash_bar.show_percentage = false
	# dash bar removed permanently
	return {"hud": hud, "wallet_box": wallet_box, "currency_a_hud": currency_a_hud,
		"wallet_a_panel": wallet_a_panel, "wallet_b_panel": wallet_b_panel,
		"currency_b_icon": use_icon_b, "currency_b_hud": currency_b_hud,
		"buff_box": buff_box,
		"unit_root": unit_root, "unit_nodes": unit_nodes,
		"portrait": portrait, "class_label": class_label,
		"hp_bar": hp_bar, "shield_overlay": shield_overlay,
		"shield_gloss": shield_gloss, "hp_label": hp_label,
		"xp_bar": xp_bar, "xp_fill": xp_center_fill,
		"xp_fill_r": xp_fill_r, "xp_level_label": xp_level_label,
		"dash_bar": dash_bar}

## Read-only state view: caller passes a plain state dict,
## this paints HP/bubble/XP/badge/currency/portrait/hud text.
## Returns the portrait class applied this call ("" if the
## portrait already showed it) so the caller can cache it.
func update(nodes: Variant, state: Variant) -> String:
	state = _row(state)
	var hud := _label(nodes, "hud")
	var wallet_box := _box(nodes, "wallet_box")
	var currency_a_hud := _label(nodes, "currency_a_hud")
	var hp_bar := _bar(nodes, "hp_bar")
	var xp_bar := _bar(nodes, "xp_bar")
	var dash_bar := _bar(nodes, "dash_bar")
	var max_health := maxf(_num(state.get("max_health", 1.0), 1.0), 1.0)
	var health := clampf(_num(state.get("health", 0.0)), 0.0, max_health)
	var bubble := maxf(_num(state.get("bubble", 0.0)), 0.0)
	var started := _flag(state.get("started", false))
	var revealed := _flag(state.get("revealed", false))
	var run_over := _flag(state.get("run_over", false))
	var hub_mode := _flag(state.get("hub_mode", false))
	var level := maxi(_int(state.get("level", 1), 1), 1)
	var xp := maxi(_int(state.get("xp", 0)), 0)
	var xp_per_level := maxi(_int(state.get("xp_per_level", 65), 65), 1)
	var class_id := _text(state.get("class_id"))
	var applied_portrait_class := ""
	if hp_bar:
		hp_bar.max_value = max_health
		hp_bar.value = health
	# Bubble overlay right to left over the HP bar: right
	# edge pinned at x462 (bar 128 + 336 - 2 inset), grows
	# left by bubble / max HP. Any bubble at all shows at
	# least 6px; over-max (no-cap flash stacks) clamps full
	# and the fill brightens so the excess still reads.
	var shield_node := _panel(nodes, "shield_overlay")
	if shield_node:
		var shield_w := 0.0
		if bubble > 0.0:
			shield_w = maxf(332.0 * clampf(
				bubble / maxf(max_health, 1.0), 0.0, 1.0), 6.0)
		shield_node.size = Vector2(shield_w, 28)
		shield_node.position = Vector2(462.0 - shield_w, 68)
		shield_node.visible = bubble > 0.0 and started \
			and revealed and not run_over
		var s_style := shield_node.get_theme_stylebox("panel") \
			as StyleBoxFlat
		if s_style:
			s_style.bg_color.a = 0.80 if bubble > max_health else 0.55
		var shield_gloss_node := _rect(nodes, "shield_gloss")
		if shield_gloss_node:
			shield_gloss_node.size = Vector2(
				maxf(shield_w - 4.0, 0.0), 9)
			shield_gloss_node.position = Vector2(
				462.0 - shield_w + 2.0, 70)
			shield_gloss_node.visible = bubble > 0.0 \
				and started and revealed and not run_over
	var hp_label_node := _label(nodes, "hp_label")
	if hp_label_node:
		hp_label_node.text = "%d / %d" % [int(ceil(health)), int(max_health)]
		if bubble > 0.0:
			hp_label_node.text += "  +%d" % int(ceil(bubble))
	var class_label_node := _label(nodes, "class_label")
	if class_label_node:
		class_label_node.text = _paint(state.get("class_title"))
	if xp_bar:
		xp_bar.max_value = xp_per_level * level
		xp_bar.value = 0
		var xp_fill_node := _rect(nodes, "xp_fill")
		if xp_fill_node:
			var xp_frac := clampf(float(xp) / maxf(1.0, float(xp_per_level * level)), 0.0, 1.0)
			# Any XP at all shows: 1 XP at level 4 is 1.3px
			# authored, invisible at 0.7 frame scale. Segments
			# flank the badge (271..321) and grow outward;
			# full track each side is 143px. Fill shares the
			# badge center y127.
			var seg_w := maxf(PLAYER_XP_SEGMENT_MAX * xp_frac, 6.0) if xp > 0 else 0.0
			xp_fill_node.size = Vector2(seg_w, 8)
			xp_fill_node.position = Vector2(
				PLAYER_LEVEL_BADGE_CENTER.x
					- PLAYER_LEVEL_BADGE_SIZE * 0.5 - seg_w,
				PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
			var xp_fill_r := _rect(nodes, "xp_fill_r")
			if xp_fill_r:
				xp_fill_r.size = Vector2(seg_w, 8)
				xp_fill_r.position = Vector2(
					PLAYER_LEVEL_BADGE_CENTER.x
						+ PLAYER_LEVEL_BADGE_SIZE * 0.5,
					PLAYER_LEVEL_BADGE_CENTER.y - 4.0)
		var xp_label := _label(nodes, "xp_level_label")
		if xp_label: xp_label.text = "%d" % level
	if dash_bar:
		dash_bar.value = clampf(_num(state.get("dash_frac", 1.0), 1.0), 0.0, 1.0)
	if wallet_box:
		wallet_box.visible = (started and revealed) or hub_mode
	if currency_a_hud:
		currency_a_hud.text = str(_int(state.get("currency_a", 0)))
	var currency_b_node := _label(nodes, "currency_b_hud")
	if currency_b_node:
		currency_b_node.text = str(_int(state.get("currency_b", 0)))
	var buff_node := _box(nodes, "buff_box")
	if buff_node:
		buff_node.visible = (started and revealed) or hub_mode
		var raw_buffs: Variant = state.get("buffs", [])
		var want: Array = []
		var buff_rows: Array = []
		if raw_buffs is Array:
			buff_rows = raw_buffs
			if buff_rows.size() == 1 \
					and buff_rows[0] is Array:
				buff_rows = buff_rows[0]
		elif raw_buffs is PackedStringArray:
			buff_rows = Array(raw_buffs)
		elif raw_buffs is Dictionary:
			var inner: Variant = _unwrap(raw_buffs,
				["buffs", "list", "value"])
			if inner is Array:
				buff_rows = inner
			elif inner is Dictionary:
				buff_rows = [inner]
		for entry in buff_rows:
			if entry is Array or entry is Dictionary \
					or entry is PackedStringArray:
				want.append(_paint(entry))
			else:
				want.append(str(entry))
		var have: Array = []
		for child in buff_node.get_children():
			have.append(str(child.get_meta("buff_text", "")))
		if have != want:
			for child in buff_node.get_children():
				child.queue_free()
			for text in want:
				var chip := Label.new()
				chip.text = str(text)
				chip.set_meta("buff_text", str(text))
				chip.add_theme_font_size_override("font_size", _buff_font())
				chip.add_theme_color_override("font_color",
					_paint_color(buff_color, "buff_color"))
				chip.add_theme_color_override(
					"font_shadow_color", Color(0, 0, 0, 0.9))
				chip.add_theme_constant_override(
					"shadow_offset_x", 2)
				chip.add_theme_constant_override(
					"shadow_offset_y", 2)
				buff_node.add_child(chip)
	var portrait_node := _texrect(nodes, "portrait")
	var template := _text(portrait_path_template)
	if portrait_node \
			and _text(state.get("portrait_class")) != class_id \
			and template.find("%s") != -1:
		applied_portrait_class = class_id
		var pp := template.replace("%s",
			_text(state.get("class_title")).to_lower())
		if ResourceLoader.exists(pp):
			portrait_node.texture = load(pp)
	if hud:
		hud.text = _paint(state.get("hud_text"))
	return applied_portrait_class

## Live gate: HUD/hotbar/unit frame show only in a live
## revealed match; hud/touch also in hub mode. Shield
## overlay rides the HP gate (update narrows it to
## bubble > 0). Caller owns world/player visibility.
func set_live(nodes: Variant, hotbar: Variant,
		touch: Variant, minimap: Variant,
		pause_btn: Variant, live: Variant,
		hub_mode: Variant, want_paused: Variant,
		settings_open: Variant,
		bindings_visible: Variant) -> void:
	hotbar = _unwrap(hotbar, ["hotbar", "node", "value"])
	touch = _unwrap(touch, ["touch", "node", "value"])
	minimap = _unwrap(minimap,
		["minimap", "node", "value"])
	pause_btn = _unwrap(pause_btn,
		["pause_btn", "button", "node", "value"])
	var is_live := _flag(live)
	var in_hub := _flag(hub_mode)
	var paused := _flag(want_paused)
	var settings := _flag(settings_open)
	var bindings := _flag(bindings_visible)
	if typeof(hotbar) == TYPE_OBJECT and is_instance_valid(hotbar) and hotbar is Control:
		hotbar.visible = not paused and is_live
	var hud := _label(nodes, "hud")
	if hud:
		hud.visible = is_live or in_hub
	if typeof(touch) == TYPE_OBJECT and is_instance_valid(touch) and touch is Control:
		touch.visible = (is_live or in_hub) \
			and not bindings and not settings
	if typeof(minimap) == TYPE_OBJECT and is_instance_valid(minimap) and minimap is Control:
		minimap.visible = is_live
	if typeof(pause_btn) == TYPE_OBJECT and is_instance_valid(pause_btn) and pause_btn is Button:
		pause_btn.visible = is_live \
			and not settings and not bindings
	var hp_bar := _bar(nodes, "hp_bar")
	if hp_bar:
		hp_bar.visible = is_live
	var shield_gate := _panel(nodes, "shield_overlay")
	if shield_gate and not is_live:
		shield_gate.visible = false
	var shield_gloss_gate := _rect(nodes, "shield_gloss")
	if shield_gloss_gate and not is_live:
		shield_gloss_gate.visible = false
	var xp_bar := _bar(nodes, "xp_bar")
	if xp_bar:
		xp_bar.visible = is_live
	var unit_raw: Variant = _row(nodes).get(
		"unit_nodes", [])
	var unit_list: Array = []
	if unit_raw is Array:
		unit_list = unit_raw
		if unit_list.size() == 1 \
				and unit_list[0] is Array:
			unit_list = unit_list[0]
	elif unit_raw is Dictionary:
		var inner: Variant = _unwrap(unit_raw,
			["unit_nodes", "nodes", "list", "value"])
		unit_list = inner if inner is Array else [inner]
	elif typeof(unit_raw) == TYPE_OBJECT:
		unit_list = [unit_raw]
	if true:
		for unit_entry in unit_list:
			var unit_node: Variant = _unwrap(unit_entry,
				["node", "value"])
			if typeof(unit_node) == TYPE_OBJECT \
					and is_instance_valid(unit_node) and unit_node is CanvasItem:
				unit_node.visible = is_live
## Weapon hotbar: tap to equip, Q cycles. Equipped weapon
## is what Attack swings and what the skin holds. The bar
## itself is addons/ui/hotbar.gd; this owns construction,
## layer order (touch stays on top), bind, and hook wiring.
## Consumable/slot outcomes arrive as hooks, caller applies.
func build_hotbar(layer: Variant, touch: Variant,
		bag: Variant, player: Variant,
		on_consumable: Variant,
		on_slot_used: Variant) -> Control:
	layer = _unwrap(layer, ["layer", "node", "value"])
	touch = _unwrap(touch, ["touch", "node", "value"])
	bag = _unwrap(bag, ["bag", "node", "value"])
	player = _unwrap(player, ["player", "node", "value"])
	on_consumable = _unwrap(on_consumable,
		["value", "fn", "hook", "callable"])
	on_slot_used = _unwrap(on_slot_used,
		["value", "fn", "hook", "callable"])
	if typeof(layer) != TYPE_OBJECT \
			or not is_instance_valid(layer) or not (layer is CanvasLayer):
		return null
	var hotbar: Control = preload(
		"res://addons/ui/hotbar.gd").new()
	hotbar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hotbar)
	if typeof(touch) == TYPE_OBJECT and is_instance_valid(touch) and touch is Control \
			and touch.get_parent() == layer:
		layer.move_child(touch, layer.get_child_count() - 1)
	var use_bag: Variant = bag if typeof(bag) == TYPE_OBJECT and is_instance_valid(bag) and bag is Node else null
	var use_player: Variant = player if typeof(player) == TYPE_OBJECT and is_instance_valid(player) and player is Node3D else null
	hotbar.bind(use_bag, use_player)
	# A hotbar build without the consumable signal must
	# not crash the wiring; slot_used is the core signal.
	# Wrong-arity hooks never connect: emitting into
	# one script-errors in the emitter's caller.
	if typeof(on_consumable) == TYPE_CALLABLE \
			and on_consumable.is_valid() \
			and hotbar.has_signal("consumable_requested"):
		for sig in hotbar.get_signal_list():
			if sig.get("name") == "consumable_requested" \
					and on_consumable.get_argument_count() \
					== (sig.get("args", []) as Array).size():
				hotbar.consumable_requested.connect(on_consumable)
	if typeof(on_slot_used) == TYPE_CALLABLE \
			and on_slot_used.is_valid() \
			and on_slot_used.get_argument_count() == 2 \
			and hotbar.has_signal("slot_used"):
		hotbar.slot_used.connect(on_slot_used)
	return hotbar


func refresh_hotbar(hotbar: Variant) -> void:
	hotbar = _unwrap(hotbar, ["hotbar", "node", "value"])
	if typeof(hotbar) != TYPE_OBJECT \
			or not is_instance_valid(hotbar) or not (hotbar is Control) \
			or not hotbar.has_method("_refresh"):
		return
	for method in hotbar.get_method_list():
		if method.get("name") == "_refresh":
			var args: Array = method.get("args", [])
			var defaults: Array = method.get("default_args", [])
			if args.size() - defaults.size() <= 0:
				hotbar._refresh()
